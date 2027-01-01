// Gold packs bought with real money. A phone never says how much gold it is
// owed. It hands over the store's receipt, the club asks Google or Apple, the
// payment is written down, and only then is the gold sent, once.

import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { parseServiceAccount, signEs256, signRs256 } from "./push.mjs";

// The same ids as the products in Play Console and App Store Connect.
export const PACKS = { gold_100: 100, gold_350: 350, gold_650: 650, gold_1500: 1500 };
export const PACKAGE = "com.hikarutech.bowlandroll";
const GOOGLE_API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications";
const APPLE_LIVE = "https://api.storekit.itunes.apple.com";
const APPLE_SANDBOX = "https://api.storekit-sandbox.itunes.apple.com";
const WAIT_MS = 15_000;

// final: asking again will never help, so the phone can let the receipt go.
export class Refused extends Error {
  constructor(reason, final) {
    super(reason);
    this.reason = reason;
    this.final = Boolean(final);
  }
}

function text(value, max) {
  return String(value || "").trim().slice(0, max);
}

function pem(raw) {
  const value = String(raw || "").trim();
  if (!value || value.includes("BEGIN")) {
    return value.replace(/\\n/g, "\n");
  }
  const decoded = Buffer.from(value, "base64").toString("utf8");
  return decoded.includes("BEGIN") ? decoded : "";
}

async function ask(fetcher, url, options) {
  try {
    return await fetcher(url, { ...options, signal: AbortSignal.timeout(WAIT_MS) });
  } catch {
    throw new Refused("store_unreachable", false);
  }
}

export function createGoogle(raw, fetcher = fetch, now = Date.now) {
  const account = parseServiceAccount(raw);
  if (!account) {
    return null;
  }
  let pass = { value: "", until: 0 };

  async function token() {
    if (pass.value && now() < pass.until) {
      return pass.value;
    }
    const at = Math.floor(now() / 1000);
    const assertion = signRs256(
      { alg: "RS256", typ: "JWT" },
      {
        iss: account.clientEmail,
        scope: "https://www.googleapis.com/auth/androidpublisher",
        aud: "https://oauth2.googleapis.com/token",
        iat: at,
        exp: at + 3600,
      },
      account.privateKey,
    );
    const res = await ask(fetcher, "https://oauth2.googleapis.com/token", {
      method: "POST",
      headers: { "content-type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion }).toString(),
    });
    const body = await res.json().catch(() => ({}));
    if (!res.ok || !body.access_token) {
      throw new Refused("store_refused_club", false);
    }
    pass = { value: body.access_token, until: now() + Math.max(60, (body.expires_in || 3600) - 120) * 1000 };
    return pass.value;
  }

  const urlOf = (product, receipt) =>
    `${GOOGLE_API}/${PACKAGE}/purchases/products/${encodeURIComponent(product)}/tokens/${encodeURIComponent(receipt)}`;

  return {
    idOf: (receipt) => `google:${crypto.createHash("sha256").update(receipt).digest("hex").slice(0, 40)}`,
    async check(product, receipt) {
      const res = await ask(fetcher, urlOf(product, receipt), { headers: { authorization: `Bearer ${await token()}` } });
      if (res.status === 400 || res.status === 404 || res.status === 410) {
        throw new Refused("not_a_purchase", true);
      }
      if (!res.ok) {
        throw new Refused("store_refused_club", false);
      }
      const body = await res.json().catch(() => null);
      if (!body || body.purchaseState === undefined) {
        throw new Refused("store_unreachable", false);
      }
      if (body.purchaseState === 2) {
        throw new Refused("pending", false);
      }
      if (body.purchaseState !== 0) {
        throw new Refused("cancelled", true);
      }
      if (body.consumptionState === 1) {
        throw new Refused("already_used", true);
      }
      return {
        product,
        count: Math.min(10, Math.max(1, Number(body.quantity) || 1)),
        order: text(body.orderId, 80),
        test: body.purchaseType === 0,
      };
    },
    // Tells Google it was delivered. Left undone, Google refunds it in three days.
    async finish(product, receipt) {
      const res = await ask(fetcher, `${urlOf(product, receipt)}:consume`, {
        method: "POST",
        headers: { authorization: `Bearer ${await token()}` },
      });
      return res.ok;
    },
  };
}

export function createApple(env = {}, fetcher = fetch, now = Date.now) {
  const key = pem(env.APPLE_IAP_KEY_P8);
  const keyId = text(env.APPLE_IAP_KEY_ID, 20);
  const issuer = text(env.APPLE_IAP_ISSUER_ID, 60);
  if (!key || !keyId || !issuer) {
    return null;
  }

  function token() {
    const at = Math.floor(now() / 1000);
    return signEs256(
      { alg: "ES256", kid: keyId, typ: "JWT" },
      { iss: issuer, iat: at, exp: at + 600, aud: "appstoreconnect-v1", bid: PACKAGE },
      key,
    );
  }

  return {
    idOf: (receipt) => `apple:${receipt}`,
    async check(product, receipt) {
      if (!/^\d{5,30}$/.test(receipt)) {
        throw new Refused("not_a_purchase", true);
      }
      // Testers and Apple's own reviewers buy in the sandbox.
      for (const base of [APPLE_LIVE, APPLE_SANDBOX]) {
        const res = await ask(fetcher, `${base}/inApps/v1/transactions/${receipt}`, {
          headers: { authorization: `Bearer ${token()}` },
        });
        if (res.status === 404 || res.status === 400) {
          continue;
        }
        if (!res.ok) {
          throw new Refused("store_refused_club", false);
        }
        // This came straight from Apple over TLS, never from the phone.
        const body = await res.json().catch(() => ({}));
        let deal = null;
        try {
          deal = JSON.parse(Buffer.from(String(body.signedTransactionInfo).split(".")[1], "base64url").toString("utf8"));
        } catch {
          throw new Refused("store_unreachable", false);
        }
        if (deal.bundleId !== PACKAGE || String(deal.transactionId) !== receipt || deal.productId !== product) {
          throw new Refused("not_a_purchase", true);
        }
        if (deal.revocationDate) {
          throw new Refused("cancelled", true);
        }
        return {
          product,
          count: Math.min(10, Math.max(1, Number(deal.quantity) || 1)),
          order: receipt,
          test: base === APPLE_SANDBOX,
        };
      }
      throw new Refused("not_a_purchase", true);
    },
    async finish() {
      return true;
    },
  };
}

export function createShop(options = {}) {
  const env = options.env || process.env;
  const fetcher = options.fetch || fetch;
  const now = options.now || Date.now;
  const file = options.file || "";
  const stores = options.stores || {
    google: createGoogle(env.PLAY_BILLING_ACCOUNT_JSON, fetcher, now),
    apple: createApple(env, fetcher, now),
  };
  const ledger = new Map();
  const busy = new Map();
  let broken = false;

  if (file && fs.existsSync(file)) {
    try {
      for (const [id, row] of Object.entries(JSON.parse(fs.readFileSync(file, "utf8")).payments || {})) {
        ledger.set(id, row);
      }
    } catch (err) {
      // Never sell over a ledger that cannot be read: it is the only proof of
      // what has been paid out.
      broken = true;
      console.error("gold shop is closed, the ledger cannot be read", err instanceof Error ? err.message : err);
    }
  }

  function save() {
    fs.mkdirSync(path.dirname(file), { recursive: true });
    const tmp = `${file}.tmp`;
    const handle = fs.openSync(tmp, "w");
    try {
      fs.writeSync(handle, `${JSON.stringify({ version: 1, payments: Object.fromEntries(ledger) }, null, 1)}\n`);
      fs.fsyncSync(handle);
    } finally {
      fs.closeSync(handle);
    }
    fs.renameSync(tmp, file);
  }

  function open(store) {
    return Boolean(file && !broken && stores[store]);
  }

  async function settle(store, product, receipt, device, name) {
    const shop = stores[store];
    const id = shop.idOf(receipt);
    let row = ledger.get(id);
    if (!row) {
      const deal = await shop.check(product, receipt);
      row = {
        store,
        product,
        gold: PACKS[product] * deal.count,
        device,
        name,
        order: deal.order,
        test: deal.test,
        at: new Date(now()).toISOString(),
        taken: false,
        finished: false,
      };
      ledger.set(id, row);
      try {
        save();
      } catch (err) {
        ledger.delete(id);
        console.error("gold payment not written", err instanceof Error ? err.message : err);
        throw new Refused("try_later", false);
      }
    }
    if (row.device !== device) {
      if (row.taken) {
        throw new Refused("already_used", true);
      }
      // Paid, never delivered, and now held by a fresh install.
      row.device = device;
      row.name = name;
      save();
    }
    if (!row.finished) {
      try {
        row.finished = await shop.finish(product, receipt);
        if (row.finished) {
          save();
        }
      } catch {
        // The gold is safe in the ledger. The phone asks again next time.
      }
    }
    return { id, gold: row.gold, product: row.product, taken: row.taken };
  }

  return {
    open,
    status: () => ({ google: open("google"), apple: open("apple") }),
    async redeem(msg, device, name) {
      const store = text(msg?.store, 12);
      const product = text(msg?.product, 40);
      const receipt = text(msg?.receipt, 2000);
      if (!device) {
        return { ok: false, reason: "no_device", final: false };
      }
      if (!(store === "google" || store === "apple") || !open(store)) {
        return { ok: false, reason: "closed", final: false };
      }
      if (!Object.hasOwn(PACKS, product) || !receipt) {
        return { ok: false, reason: "not_a_purchase", final: true };
      }
      // One at a time for each receipt, so two copies cannot both be paid.
      const id = stores[store].idOf(receipt);
      const turn = (busy.get(id) || Promise.resolve()).then(() => settle(store, product, receipt, device, name));
      const quiet = turn.catch(() => {});
      busy.set(id, quiet);
      try {
        return { ok: true, ...(await turn) };
      } catch (err) {
        if (err instanceof Refused) {
          return { ok: false, reason: err.reason, final: err.final };
        }
        console.error("gold payment check failed", err instanceof Error ? err.message : err);
        return { ok: false, reason: "try_later", final: false };
      } finally {
        if (busy.get(id) === quiet) {
          busy.delete(id);
        }
      }
    },
    // Paid for, but the phone has not said the gold arrived.
    waiting(device) {
      const out = [];
      for (const [id, row] of ledger) {
        if (device && row.device === device && !row.taken) {
          out.push({ id, gold: row.gold, product: row.product });
        }
      }
      return out;
    },
    taken(id, device) {
      const row = ledger.get(String(id || ""));
      if (!row || row.taken || row.device !== device) {
        return false;
      }
      row.taken = true;
      save();
      return true;
    },
  };
}
