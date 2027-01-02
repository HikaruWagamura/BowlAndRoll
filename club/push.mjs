import crypto from "node:crypto";
import fs from "node:fs";
import http2 from "node:http2";
import path from "node:path";

const TOKEN_RE = /^[A-Za-z0-9:_\-.]+$/;
const EVENTS = new Set(["invite", "your_turn", "match_start", "match_finished", "dare", "dare_beaten"]);

export const LIMITS = {
  yourTurnMs: 12_000,
  inviteMs: 30_000,
  onceMs: 12 * 60_000,
  windowMs: 10 * 60_000,
  windowMax: 8,
};

function cleanLine(value, max) {
  return String(value || "").replace(/\s+/g, " ").trim().slice(0, max);
}

export function parseServiceAccount(raw) {
  if (!raw) {
    return null;
  }
  if (typeof raw === "object") {
    return accountFrom(raw);
  }
  const text = String(raw).trim();
  if (!text) {
    return null;
  }
  const candidates = [text];
  if (!text.startsWith("{")) {
    try {
      candidates.push(Buffer.from(text, "base64").toString("utf8"));
    } catch {
      return null;
    }
  }
  for (const candidate of candidates) {
    try {
      const parsed = JSON.parse(candidate);
      const account = accountFrom(parsed);
      if (account) {
        return account;
      }
    } catch {
      // Try the next shape. A Fly secret may be raw JSON or base64.
    }
  }
  return null;
}

function accountFrom(parsed) {
  if (!parsed || typeof parsed !== "object") {
    return null;
  }
  const clientEmail = String(parsed.client_email || "");
  const privateKey = String(parsed.private_key || "");
  const projectId = String(parsed.project_id || "");
  if (!clientEmail || !privateKey.includes("BEGIN") || !projectId) {
    return null;
  }
  return { clientEmail, privateKey, projectId };
}

function b64url(value) {
  const buffer = Buffer.isBuffer(value) ? value : Buffer.from(value);
  return buffer.toString("base64url");
}

export function signRs256(header, payload, privateKey) {
  const data = `${b64url(JSON.stringify(header))}.${b64url(JSON.stringify(payload))}`;
  const signature = crypto.sign("RSA-SHA256", Buffer.from(data), privateKey);
  return `${data}.${b64url(signature)}`;
}

export function signEs256(header, payload, privateKey) {
  const data = `${b64url(JSON.stringify(header))}.${b64url(JSON.stringify(payload))}`;
  const signature = crypto.sign("SHA256", Buffer.from(data), {
    key: privateKey,
    dsaEncoding: "ieee-p1363",
  });
  return `${data}.${b64url(signature)}`;
}

export function fcmInvalid(status, body) {
  if (status === 404) {
    return true;
  }
  const error = body && typeof body === "object" ? body.error : null;
  if (!error) {
    return false;
  }
  if (error.status === "NOT_FOUND" || error.status === "UNREGISTERED") {
    return true;
  }
  const details = Array.isArray(error.details) ? error.details : [];
  return details.some((item) => item && (item.errorCode === "UNREGISTERED" || item.errorCode === "NOT_FOUND"));
}

export function apnsInvalid(status, body) {
  if (status === 410) {
    return true;
  }
  const reason = body && typeof body === "object" ? body.reason : "";
  return reason === "BadDeviceToken" || reason === "Unregistered" || reason === "DeviceTokenNotForTopic";
}

function bucketFor(event, code, limits) {
  if (event === "your_turn") {
    return { key: `turn:${code}`, wait: limits.yourTurnMs };
  }
  if (event === "invite") {
    return { key: "invite", wait: limits.inviteMs };
  }
  if (event === "match_start") {
    return { key: `start:${code}`, wait: limits.onceMs };
  }
  return { key: `done:${code}`, wait: limits.onceMs };
}

export function decidePush(record, event, code, online, at, limits = LIMITS) {
  if (!EVENTS.has(event)) {
    return { send: false, reason: "bad_event" };
  }
  if (!record || record.enabled === false) {
    return { send: false, reason: "disabled" };
  }
  if (!Array.isArray(record.tokens) || record.tokens.length === 0) {
    return { send: false, reason: "no_token" };
  }
  if ((event === "invite" || event === "match_start" || event === "dare" || event === "dare_beaten") && online && record.foreground) {
    return { send: false, reason: "foreground" };
  }
  if ((event === "your_turn" || event === "match_finished") && online && record.foreground && record.match === code) {
    return { send: false, reason: "in_match" };
  }
  const recent = record.recent && typeof record.recent === "object" ? record.recent : {};
  const bucket = bucketFor(event, code, limits);
  const previous = Number(recent[bucket.key] || 0);
  if (previous && at - previous < bucket.wait) {
    return { send: false, reason: "rate", bucket: bucket.key };
  }
  const hits = Array.isArray(record.hits) ? record.hits : [];
  const inWindow = hits.filter((stamp) => at - stamp < limits.windowMs);
  if (inWindow.length >= limits.windowMax) {
    return { send: false, reason: "rate", bucket: "window" };
  }
  return { send: true, reason: "ok", bucket: bucket.key };
}

function copyFor(event, from, summary) {
  const who = cleanLine(from, 16) || "A player";
  if (event === "invite") {
    return { title: `${who} wants to bowl`, body: "Tap to join the club.", route: "lobby" };
  }
  if (event === "your_turn") {
    return { title: "Your bowl", body: `${who} is waiting on the rink.`, route: "lobby" };
  }
  if (event === "match_start") {
    return { title: "Match starting", body: `${who} is at the rink.`, route: "lobby" };
  }
  if (event === "dare") {
    return { title: `${who} says beat my shot`, body: "One go each. Think you can?", route: "events" };
  }
  if (event === "dare_beaten") {
    return { title: `${who} beat your shot`, body: "Send another one back.", route: "events" };
  }
  return {
    title: "Match finished",
    body: cleanLine(summary, 140) || `${who} left the match.`,
    route: "result",
  };
}

function blankRecord(name) {
  return {
    name,
    enabled: true,
    foreground: false,
    match: "",
    tokens: [],
    hits: [],
    recent: {},
    pendingInvite: null,
  };
}

export function createPushService(options = {}) {
  const limits = { ...LIMITS, ...(options.limits || {}) };
  const now = options.now || (() => Date.now());
  const file = options.file || "";
  const sender = options.sender || null;
  const players = new Map();
  let chain = Promise.resolve();
  let active = 0;

  function persist() {
    if (!file) {
      return;
    }
    const stored = {};
    for (const [key, record] of players) {
      if (!record.tokens.length && !record.pendingInvite) {
        continue;
      }
      stored[key] = {
        name: record.name,
        enabled: record.enabled !== false,
        tokens: record.tokens,
        recent: record.recent,
        pendingInvite: record.pendingInvite,
      };
    }
    const directory = path.dirname(file);
    fs.mkdirSync(directory, { recursive: true });
    const tmp = `${file}.tmp`;
    fs.writeFileSync(tmp, `${JSON.stringify({ version: 1, players: stored }, null, 2)}\n`);
    fs.renameSync(tmp, file);
  }

  function load() {
    if (!file || !fs.existsSync(file)) {
      return;
    }
    try {
      const parsed = JSON.parse(fs.readFileSync(file, "utf8"));
      const source = parsed && typeof parsed.players === "object" ? parsed.players : {};
      for (const [key, value] of Object.entries(source)) {
        if (!value || typeof value !== "object") {
          continue;
        }
        const record = blankRecord(cleanLine(value.name, 16) || key);
        record.enabled = value.enabled !== false;
        record.tokens = Array.isArray(value.tokens)
          ? value.tokens.filter((item) => item && TOKEN_RE.test(String(item.token || ""))).slice(-6)
          : [];
        record.recent = value.recent && typeof value.recent === "object" ? value.recent : {};
        record.pendingInvite = value.pendingInvite && typeof value.pendingInvite === "object" ? value.pendingInvite : null;
        players.set(key, record);
      }
    } catch (err) {
      console.error("push store ignored", err instanceof Error ? err.message : err);
    }
  }

  function ensure(key, name) {
    let record = players.get(key);
    if (!record) {
      record = blankRecord(name || key);
      players.set(key, record);
    }
    if (name) {
      record.name = name;
    }
    return record;
  }

  function track(task) {
    active += 1;
    chain = chain.then(() => task).then(
      (value) => {
        active -= 1;
        return value;
      },
      (err) => {
        active -= 1;
        console.error("push send failed", err instanceof Error ? err.message : err);
        return { sent: false, reason: "send_failed" };
      },
    );
    return chain;
  }

  load();

  function noteHello(key, name) {
    const record = ensure(key, name);
    record.foreground = true;
    return record;
  }

  function noteDrop(key) {
    const record = players.get(key);
    if (record) {
      record.foreground = false;
    }
  }

  function noteSeat(key, code) {
    const record = players.get(key);
    if (record) {
      record.match = cleanLine(code, 8).toUpperCase();
    }
  }

  function register(key, name, token, platform, enabled) {
    const cleaned = String(token || "");
    const kind = platform === "ios" ? "ios" : platform === "android" ? "android" : "";
    if (!TOKEN_RE.test(cleaned) || cleaned.length < 16 || cleaned.length > 4096 || !kind) {
      return { ok: false, error: "bad_token" };
    }
    for (const [otherKey, other] of players) {
      if (otherKey === key) {
        continue;
      }
      other.tokens = other.tokens.filter((item) => item.token !== cleaned);
    }
    const record = ensure(key, name);
    record.enabled = enabled !== false;
    record.tokens = record.tokens.filter((item) => item.token !== cleaned);
    record.tokens.push({ token: cleaned, platform: kind, updated: now() });
    record.tokens = record.tokens.slice(-6);
    persist();
    return { ok: true, count: record.tokens.length };
  }

  function setPrefs(key, enabled) {
    const record = players.get(key);
    if (!record) {
      return { ok: false, error: "unknown" };
    }
    record.enabled = Boolean(enabled);
    persist();
    return { ok: true };
  }

  function setPresence(key, foreground) {
    const record = players.get(key);
    if (!record) {
      return;
    }
    record.foreground = Boolean(foreground);
  }

  function setPendingInvite(key, invite) {
    const record = ensure(key, invite.to || key);
    record.pendingInvite = {
      from: cleanLine(invite.from, 16),
      code: cleanLine(invite.code, 8).toUpperCase(),
      options: invite.options || {},
    };
    persist();
  }

  function takePendingInvite(key) {
    const record = players.get(key);
    if (!record?.pendingInvite) {
      return null;
    }
    const pending = record.pendingInvite;
    record.pendingInvite = null;
    persist();
    return pending;
  }

  function canReach(key) {
    const record = players.get(key);
    return Boolean(record && record.enabled !== false && record.tokens.length);
  }

  async function deliverOne(record, item, event, fields) {
    const words = copyFor(event, fields.from, fields.summary);
    const code = cleanLine(fields.code, 8).toUpperCase();
    const delivery = {
      platform: item.platform,
      token: item.token,
      title: words.title,
      body: words.body,
      event,
      code,
      from: cleanLine(fields.from, 16),
      route: words.route,
      collapse: `bowl-${event}-${code}`.slice(0, 64),
    };
    let result = { ok: false };
    try {
      result = sender ? await sender(delivery) : { ok: false, skipped: "no_sender" };
    } catch (err) {
      console.error("push transport", item.platform, String(item.token).slice(-6), err instanceof Error ? err.message : err);
      result = { ok: false };
    }
    if (result?.invalid) {
      record.tokens = record.tokens.filter((token) => token.token !== item.token);
      persist();
    }
    return result || { ok: false };
  }

  function enqueue(key, event, fields = {}) {
    const record = players.get(key);
    const at = now();
    if (record) {
      record.hits = (record.hits || []).filter((stamp) => at - stamp < limits.windowMs);
    }
    const code = cleanLine(fields.code, 8).toUpperCase();
    const decision = decidePush(record, event, code, Boolean(fields.online), at, limits);
    if (!decision.send) {
      return { accepted: false, reason: decision.reason, finished: Promise.resolve({ sent: false, reason: decision.reason }) };
    }
    record.hits.push(at);
    record.recent[decision.bucket] = at;
    persist();
    const task = Promise.all(record.tokens.map((item) => deliverOne(record, item, event, fields))).then((results) => ({
      sent: results.some((item) => item && item.ok),
      reason: results.some((item) => item && item.ok) ? "ok" : "send_failed",
    }));
    return { accepted: true, reason: "ok", finished: track(task) };
  }

  function idle() {
    return chain.then(() => {
      if (active > 0) {
        return idle();
      }
      return null;
    });
  }

  return {
    noteHello,
    noteDrop,
    noteSeat,
    register,
    setPrefs,
    setPresence,
    setPendingInvite,
    takePendingInvite,
    canReach,
    enqueue,
    idle,
    record: (key) => players.get(key) || null,
    configured: () => (options.configured ? options.configured() : { fcm: false, apns: false }),
  };
}

function googleToken(account, fetchImpl, cache) {
  const at = Date.now();
  if (cache.token && cache.until > at + 60_000) {
    return Promise.resolve(cache.token);
  }
  const nowSec = Math.floor(at / 1000);
  const assertion = signRs256(
    { alg: "RS256", typ: "JWT" },
    {
      iss: account.clientEmail,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: nowSec,
      exp: nowSec + 3600,
    },
    account.privateKey,
  );
  const body = new URLSearchParams({
    grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
    assertion,
  });
  return fetchImpl("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body,
  }).then(async (response) => {
    const parsed = await response.json();
    if (!response.ok || !parsed.access_token) {
      throw new Error(`fcm_auth_${response.status}`);
    }
    cache.token = parsed.access_token;
    cache.until = at + Number(parsed.expires_in || 3600) * 1000;
    return cache.token;
  });
}

function apnsJwt(apns) {
  const nowSec = Math.floor(Date.now() / 1000);
  if (apns.cached && nowSec - apns.cachedAt < 2400) {
    return apns.cached;
  }
  apns.cached = signEs256({ alg: "ES256", kid: apns.keyId }, { iss: apns.teamId, iat: nowSec }, apns.key);
  apns.cachedAt = nowSec;
  return apns.cached;
}

function apnsSend(apns, delivery) {
  const host = apns.env === "sandbox" ? "https://api.sandbox.push.apple.com" : "https://api.push.apple.com";
  const client = http2.connect(host);
  const payload = JSON.stringify({
    aps: { alert: { title: delivery.title, body: delivery.body }, sound: "default" },
    event: delivery.event,
    code: delivery.code,
    from: delivery.from,
    route: delivery.route,
    title: delivery.title,
    body: delivery.body,
  });
  return new Promise((resolve) => {
    const done = (result) => {
      client.close();
      resolve(result);
    };
    client.on("error", (err) => done({ ok: false, error: err.message }));
    const req = client.request({
      ":method": "POST",
      ":path": `/3/device/${delivery.token}`,
      authorization: `bearer ${apnsJwt(apns)}`,
      "apns-topic": apns.bundleId,
      "apns-push-type": "alert",
      "apns-priority": "10",
      "apns-collapse-id": delivery.collapse,
    });
    const chunks = [];
    req.on("response", (headers) => {
      req.on("data", (chunk) => chunks.push(chunk));
      req.on("end", () => {
        const status = Number(headers[":status"] || 0);
        let body = {};
        const text = Buffer.concat(chunks).toString("utf8");
        if (text) {
          try {
            body = JSON.parse(text);
          } catch {
            body = { raw: text.slice(0, 180) };
          }
        }
        done({ ok: status === 200, status, invalid: apnsInvalid(status, body) });
      });
    });
    req.on("error", (err) => done({ ok: false, error: err.message }));
    req.end(payload);
  });
}

export function createTransport(env = process.env, fetchImpl = globalThis.fetch) {
  const account = parseServiceAccount(env.FCM_SERVICE_ACCOUNT_JSON || "");
  const projectId = account?.projectId || String(env.FCM_PROJECT_ID || env.FIREBASE_PROJECT_ID || "");
  const apnsKey = String(env.APNS_KEY_P8 || "").trim();
  const apns = apnsKey
    ? {
        key: apnsKey.includes("BEGIN") ? apnsKey : Buffer.from(apnsKey, "base64").toString("utf8"),
        keyId: String(env.APNS_KEY_ID || "").trim(),
        teamId: String(env.APNS_TEAM_ID || "").trim(),
        bundleId: String(env.APNS_BUNDLE_ID || "com.hikarutech.bowlandroll").trim(),
        env: String(env.APNS_ENV || "production").trim() === "sandbox" ? "sandbox" : "production",
        cached: "",
        cachedAt: 0,
      }
    : null;
  const apnsReady = Boolean(apns && apns.key.includes("BEGIN") && apns.keyId && apns.teamId);
  const fcmReady = Boolean(account && projectId);
  const cache = { token: "", until: 0 };

  async function sender(delivery) {
    if (delivery.platform === "ios") {
      if (!apnsReady) {
        return { ok: false, skipped: "no_apns" };
      }
      return apnsSend(apns, delivery);
    }
    if (!fcmReady) {
      return { ok: false, skipped: "no_fcm" };
    }
    const access = await googleToken(account, fetchImpl, cache);
    const response = await fetchImpl(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
      method: "POST",
      headers: {
        authorization: `Bearer ${access}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token: delivery.token,
          data: {
            event: delivery.event,
            code: delivery.code,
            from: delivery.from,
            route: delivery.route,
            title: delivery.title,
            body: delivery.body,
          },
          android: {
            priority: "HIGH",
            collapse_key: delivery.collapse,
          },
        },
      }),
    });
    let body = {};
    try {
      body = await response.json();
    } catch {
      body = {};
    }
    return { ok: response.ok, status: response.status, invalid: fcmInvalid(response.status, body) };
  }

  return {
    sender,
    configured: () => ({ fcm: fcmReady, apns: apnsReady }),
  };
}
