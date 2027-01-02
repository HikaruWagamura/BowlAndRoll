import crypto from "node:crypto";
import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { WebSocketServer } from "ws";
import { createPushService, createTransport } from "./push.mjs";
import { START, adoptCard, monthKey, monthTitle, viewStanding } from "./rating.mjs";
import {
  FORFEIT_SHOTS,
  claimPrize,
  cleanBowl,
  cleanReport,
  leagueBoard,
  leagueFields,
  leagueStanding,
  rateClub,
  rateLive,
  resetPairs,
  rollLeague,
  settle,
} from "./league.mjs";

import {
  answerDare,
  blankEvents,
  claimGift,
  dareView,
  enterCup,
  eventsView,
  loadEvents,
  makeDare,
  postCup,
  postScore,
  renamePlayer,
  tick,
} from "./events.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const IMAGE_OTA_PATH = path.join(HERE, "ota.json");
const IMAGE_PACKS = path.join(HERE, "packs");
const MAX_PACK_BYTES = 180 * 1024 * 1024;

const PORT = Number(process.env.PORT || 8080);
const TABLE_MS = 12 * 60 * 1000;

const tables = new Map();
const openQueue = [];
const names = new Map();
const seats = new Map();
const MAX_FACE_BYTES = 220 * 1024;
let push = null;
let events = blankEvents();
let namesPath = "";
let facesPath = "";

function now() {
  return Date.now();
}

function cleanName(value) {
  return String(value || "")
    .trim()
    .replace(/\s+/g, " ")
    .slice(0, 16);
}

function nameKey(value) {
  return cleanName(value).toLowerCase();
}

function validName(value) {
  const ident = cleanName(value);
  return ident.length >= 2 && /^[A-Za-z0-9][A-Za-z0-9 .'\-]*$/.test(ident);
}

function makeCode(prefix) {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let out = prefix || "";
  while (out.length < 5) {
    out += alphabet[Math.floor(Math.random() * alphabet.length)];
  }
  return out.slice(0, 6);
}

function prune() {
  const t = now();
  for (const [code, table] of tables) {
    if (t - table.touched > TABLE_MS) {
      for (const seat of [table.host, table.guest]) {
        if (seat?.ws?.readyState === 1) {
          seat.ws.close(4000, "table expired");
        }
      }
      tables.delete(code);
    }
  }
  while (openQueue.length && now() - openQueue[0].since > TABLE_MS) {
    const stale = openQueue.shift();
    if (stale?.ws?.readyState === 1) {
      stale.ws.close(4000, "search expired");
    }
  }
}

function send(ws, msg) {
  if (ws?.readyState === 1) {
    ws.send(JSON.stringify(msg));
  }
}

function relay(from, table, msg) {
  const other = table.host?.ws === from ? table.guest : table.host;
  if (other?.ws) {
    send(other.ws, msg);
  }
}

function seatOf(ws) {
  for (const [code, table] of tables) {
    if (table.host?.ws === ws) {
      return { code, table, role: "host" };
    }
    if (table.guest?.ws === ws) {
      return { code, table, role: "guest" };
    }
  }
  const q = openQueue.findIndex((s) => s.ws === ws);
  if (q >= 0) {
    return { queue: q };
  }
  return null;
}

function playerOf(ws) {
  return seats.get(ws) || null;
}

function onlineOf(record) {
  return Boolean(record?.ws && record.ws.readyState === 1);
}

function cleanDevice(value) {
  return String(value || "")
    .trim()
    .replace(/[^A-Za-z0-9._:-]/g, "")
    .slice(0, 80);
}

function persistNames() {
  if (!namesPath) {
    return;
  }
  const stored = {};
  for (const [key, record] of names) {
    if (!record?.name) {
      continue;
    }
    const standing = viewStanding(record);
    stored[key] = {
      name: record.name,
      device: record.device || "",
      photo: Boolean(record.photo),
      flagged: Boolean(record.flagged),
      seen: record.seen || now(),
      rating: standing.rating,
      games: standing.games,
      wins: standing.wins,
      losses: standing.losses,
      month: standing.month,
      month_wins: standing.month_wins,
      month_losses: standing.month_losses,
      month_games: standing.month_games,
      rated: Boolean(record.rated),
      ...leagueFields(record),
    };
  }
  fs.mkdirSync(path.dirname(namesPath), { recursive: true });
  const tmp = `${namesPath}.tmp`;
  fs.writeFileSync(tmp, `${JSON.stringify({ version: 1, players: stored, events }, null, 2)}\n`);
  fs.renameSync(tmp, namesPath);
}

function loadNames() {
  if (!namesPath || !fs.existsSync(namesPath)) {
    return;
  }
  try {
    const parsed = JSON.parse(fs.readFileSync(namesPath, "utf8"));
    events = loadEvents(parsed?.events);
    const source = parsed && typeof parsed.players === "object" ? parsed.players : {};
    for (const [key, value] of Object.entries(source)) {
      if (!value || typeof value !== "object") {
        continue;
      }
      const display = cleanName(value.name) || key;
      const loaded = {
        name: display,
        ws: null,
        seen: Number(value.seen) || now(),
        device: cleanDevice(value.device),
        photo: Boolean(value.photo),
        flagged: Boolean(value.flagged),
        rating: Number(value.rating) || START,
        games: Number(value.games) || 0,
        wins: Number(value.wins) || 0,
        losses: Number(value.losses) || 0,
        month: String(value.month || ""),
        month_wins: Number(value.month_wins) || 0,
        month_losses: Number(value.month_losses) || 0,
        month_games: Number(value.month_games) || 0,
        rated: Boolean(value.rated) || Number(value.games) > 0 || Number(value.rating) > 0,
        ...leagueFields(value),
      };
      if (!value.rated && !(Number(value.games) > 0)) {
        loaded.rated = false;
        loaded.rating = START;
      }
      names.set(nameKey(display), loaded);
    }
  } catch (err) {
    console.error("club names ignored", err instanceof Error ? err.message : err);
  }
}

function nameOwnedBy(record, device) {
  const id = cleanDevice(device);
  return Boolean(id && record?.device && record.device === id);
}

function nameBusy(record, ws, device) {
  if (!record) {
    return false;
  }
  if (nameOwnedBy(record, device)) {
    return false;
  }
  if (record.ws && record.ws !== ws && record.ws.readyState === 1) {
    return true;
  }
  return Boolean(record.device);
}

function publicPlayer(record) {
  const standing = viewStanding(record);
  return {
    name: record.name,
    online: onlineOf(record),
    photo: Boolean(record.photo) && !record.flagged,
    rating: standing.rating,
    games: standing.games,
    wins: standing.wins,
    losses: standing.losses,
    month_wins: standing.month_wins,
    month_losses: standing.month_losses,
    month_games: standing.month_games,
  };
}

function peerCard(name) {
  const record = names.get(nameKey(name));
  if (!record) {
    return { peer_rating: START, peer_games: 0, peer_wins: 0, peer_losses: 0 };
  }
  const standing = viewStanding(record);
  return {
    peer_rating: standing.rating,
    peer_games: standing.games,
    peer_wins: standing.wins,
    peer_losses: standing.losses,
  };
}

function matchedBody(code, role, peer, options) {
  return {
    type: "matched",
    code,
    role,
    peer,
    options: options || {},
    ...peerCard(peer),
  };
}

function postCard(ws, card) {
  const seat = playerOf(ws);
  const record = seat ? names.get(seat.key) : null;
  if (!record) {
    send(ws, { type: "error", error: "no_hello" });
    return;
  }
  adoptCard(record, card);
  record.bowl = cleanBowl(card?.bowl) || record.bowl || "";
  record.seen = now();
  persistNames();
  send(ws, { type: "standing", standing: leagueStanding(names, record) });
}

function recordOf(ws) {
  const seat = playerOf(ws);
  return seat ? names.get(seat.key) || null : null;
}

function sendRated(ws, record, change) {
  if (ws && record && change) {
    send(ws, { type: "rated", ...change, standing: leagueStanding(names, record) });
  }
}

// Both phones report the final score. It counts when they agree, or when the
// other player walked out of a match that had really started.
function rateTable(table, hostWon) {
  if (table.rated || hostWon === null) {
    return;
  }
  const host = table.records?.host;
  const guest = table.records?.guest;
  if (!host || !guest || host === guest) {
    return;
  }
  table.rated = true;
  const change = rateLive(names, host, guest, hostWon);
  if (!change) {
    return;
  }
  persistNames();
  sendRated(host.ws, host, change.a);
  sendRated(guest.ws, guest, change.b);
}

function noteRecords(table) {
  table.records = { host: recordOf(table.host?.ws), guest: recordOf(table.guest?.ws) };
  table.reports = {};
  table.shots = 0;
  table.rated = false;
}

function reportMatch(ws, msg) {
  const found = seatOf(ws);
  const report = cleanReport(msg);
  if (!found?.table || !report) {
    return;
  }
  const { table, role } = found;
  table.reports = table.reports || {};
  if (table.reports[role]) {
    return;
  }
  table.reports[role] = report;
  const other = role === "host" ? "guest" : "host";
  if (table.gone === other && !table.reports[other]) {
    rateTable(table, (report.you > report.them) === (role === "host"));
    return;
  }
  rateTable(table, settle(table.reports));
}

function reportClub(ws, msg) {
  const record = recordOf(ws);
  if (!record) {
    send(ws, { type: "error", error: "no_hello" });
    return;
  }
  const change = rateClub(names, record, Number(msg.skill), msg.won === true);
  if (!change) {
    send(ws, { type: "standing", standing: leagueStanding(names, record) });
    return;
  }
  persistNames();
  sendRated(ws, record, change);
}

function sendBoard(ws, msg) {
  if (rollLeague(names)) {
    persistNames();
  }
  send(ws, { ...buildBoard(), league: leagueBoard(names, recordOf(ws), msg.friends) });
}

function buildBoard() {
  const rows = [...names.values()].filter((record) => record?.name).map((record) => viewStanding(record));
  const byName = (a, b) => String(a.name).localeCompare(String(b.name));
  const rating = [...rows].sort((a, b) => b.rating - a.rating || b.wins - a.wins || byName(a, b)).slice(0, 20);
  const monthWins = [...rows]
    .sort((a, b) => b.month_wins - a.month_wins || b.wins - a.wins || b.rating - a.rating || byName(a, b))
    .slice(0, 20);
  return {
    type: "board",
    month: monthKey(),
    month_title: monthTitle(),
    rating,
    month_wins: monthWins,
  };
}

// Every event message needs a signed-in player, and gets the whole picture back.
function onEvents(ws, type, msg) {
  const record = recordOf(ws);
  const seat = playerOf(ws);
  if (!record || !seat) {
    send(ws, { type: "error", error: "no_hello" });
    return;
  }
  const me = { key: seat.key, name: record.name, bowl: record.bowl || "" };
  let changed = tick(events, new Date(), (key) => names.get(key)?.rating || START);
  let error = "";
  if (type === "event_score") {
    error = postScore(events, me, msg);
  } else if (type === "cup_enter") {
    error = enterCup(events, me);
  } else if (type === "cup_score") {
    error = postCup(events, me, msg);
  } else if (type === "gift_claimed") {
    claimGift(events, me.key, String(msg.id || ""));
  } else if (type === "dare_make") {
    let code = makeCode("D");
    while (events.dares[code]) {
      code = makeCode("D");
    }
    const target = names.get(nameKey(msg.to));
    const dare = makeDare(events, me, { ...msg, to: target && target !== record ? nameKey(target.name) : "" }, code);
    if (dare) {
      send(ws, { type: "dare_made", dare: dareView(dare, me.key), to: dare.to ? target.name : "" });
      if (dare.to) {
        if (onlineOf(target)) {
          send(target.ws, { type: "dare_for_you", dare: dareView(dare, dare.to) });
        }
        push.enqueue(dare.to, "dare", { code, from: me.name, online: onlineOf(target) });
      }
    } else {
      error = "bad_score";
    }
  } else if (type === "dare_get") {
    const dare = events.dares[String(msg.code || "").trim().toUpperCase()];
    if (dare) {
      send(ws, { type: "dare", dare: dareView(dare, me.key) });
    } else {
      error = "no_dare";
    }
  } else if (type === "dare_score") {
    const done = answerDare(events, me, msg);
    error = done.error || "";
    if (done.dare) {
      const maker = names.get(done.dare.key);
      send(ws, { type: "dare_done", won: done.won, dare: dareView(done.dare, me.key) });
      if (onlineOf(maker)) {
        send(maker.ws, { type: "dare_answered", who: me.name, won: done.won, dare: dareView(done.dare, done.dare.key) });
      }
      if (done.won) {
        push.enqueue(done.dare.key, "dare_beaten", { code: done.dare.code, from: me.name, online: onlineOf(maker) });
      }
    }
  }
  if (error) {
    send(ws, { type: "event_refused", what: type, game: String(msg.game || ""), error });
  }
  if (changed || (type !== "events" && type !== "dare_get" && !error)) {
    persistNames();
  }
  send(ws, eventsView(events, me.key));
}

const EVENT_TYPES = new Set([
  "events", "event_score", "cup_enter", "cup_score", "gift_claimed", "dare_make", "dare_get", "dare_score",
]);

function checkName(ws, name, device) {
  if (!validName(name)) {
    send(ws, { type: "error", error: "bad_name" });
    return;
  }
  const display = cleanName(name);
  const taken = names.get(nameKey(display));
  if (nameBusy(taken, ws, device)) {
    send(ws, { type: "name_taken", name: taken.name });
    return;
  }
  send(ws, { type: "name_free", name: display });
}

function hello(ws, name, device, card) {
  if (!validName(name)) {
    send(ws, { type: "error", error: "bad_name" });
    return;
  }
  const display = cleanName(name);
  const key = nameKey(display);
  const taken = names.get(key);
  if (nameBusy(taken, ws, device)) {
    send(ws, { type: "name_taken", name: taken.name });
    return;
  }
  const previous = seats.get(ws);
  let previousRecord = null;
  if (previous && previous.key !== key) {
    const old = names.get(previous.key);
    if (old?.ws === ws) {
      old.ws = null;
      old.seen = now();
    }
    if (nameOwnedBy(old, device) || old?.ws === ws) {
      previousRecord = old || null;
      names.delete(previous.key);
    }
  }
  // A new name on the same connection keeps the rating and the week.
  const old = !taken && previous && previous.key !== key ? previousRecord : null;
  if (old) {
    renamePlayer(events, previous.key, key, display);
  }
  const record = taken || (old ? { ...old, photo: false, flagged: false } : { name: display });
  record.name = display;
  record.ws = ws;
  record.seen = now();
  record.device = cleanDevice(device) || record.device || "";
  record.photo = Boolean(record.photo);
  record.flagged = Boolean(record.flagged);
  adoptCard(record, card);
  record.bowl = cleanBowl(card?.bowl) || record.bowl || "";
  names.set(key, record);
  rollLeague(names);
  seats.set(ws, { name: display, key });
  persistNames();
  push.noteHello(key, display);
  send(ws, {
    type: "hello_ok",
    name: display,
    photo: Boolean(record.photo) && !record.flagged,
    standing: leagueStanding(names, record),
  });
  const pending = push.takePendingInvite(key);
  if (pending && tables.has(pending.code)) {
    send(ws, { type: "invite", from: pending.from, code: pending.code, options: pending.options || {} });
  }
}

function imageKind(buf) {
  if (!buf || buf.length < 12) {
    return "";
  }
  if (buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4e && buf[3] === 0x47) {
    return "png";
  }
  if (buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) {
    return "jpg";
  }
  if (buf.slice(0, 4).toString("ascii") === "RIFF" && buf.slice(8, 12).toString("ascii") === "WEBP") {
    return "webp";
  }
  return "";
}

function saveFace(ws, raw) {
  const seat = playerOf(ws);
  if (!seat) {
    send(ws, { type: "error", error: "no_hello" });
    return;
  }
  let buf;
  try {
    buf = Buffer.from(String(raw || ""), "base64");
  } catch {
    send(ws, { type: "error", error: "bad_face" });
    return;
  }
  if (buf.length < 32 || buf.length > MAX_FACE_BYTES) {
    send(ws, { type: "error", error: "bad_face" });
    return;
  }
  const kind = imageKind(buf);
  if (!kind) {
    send(ws, { type: "error", error: "bad_face" });
    return;
  }
  const record = names.get(seat.key);
  if (!record) {
    send(ws, { type: "error", error: "no_hello" });
    return;
  }
  if (facesPath) {
    fs.mkdirSync(facesPath, { recursive: true });
    fs.writeFileSync(path.join(facesPath, `${seat.key}.png`), buf);
  }
  record.photo = true;
  record.flagged = false;
  record.seen = now();
  persistNames();
  send(ws, { type: "face_ok", name: record.name });
}

function serveFace(req, res, key) {
  const ident = nameKey(key);
  const record = names.get(ident);
  if (!record || !record.photo || record.flagged || !facesPath) {
    res.writeHead(404);
    res.end("not found");
    return;
  }
  const file = path.join(facesPath, `${ident}.png`);
  if (!fs.existsSync(file)) {
    res.writeHead(404);
    res.end("not found");
    return;
  }
  const stat = fs.statSync(file);
  res.writeHead(200, {
    "content-type": "image/png",
    "content-length": stat.size,
    "cache-control": "no-store",
    "access-control-allow-origin": "*",
  });
  if (req.method === "HEAD") {
    res.end();
    return;
  }
  fs.createReadStream(file).pipe(res);
}

function adminAuth(req, settings) {
  if (!settings.uploadToken) {
    return false;
  }
  const offered = header(req, "authorization").replace(/^Bearer\s+/i, "");
  if (offered && safeEqual(offered, settings.uploadToken)) {
    return true;
  }
  const url = new URL(req.url || "/", "http://club.local");
  const query = url.searchParams.get("token") || "";
  return Boolean(query) && safeEqual(query, settings.uploadToken);
}

function adminList() {
  return [...names.values()]
    .map((record) => ({
      name: record.name,
      online: onlineOf(record),
      photo: Boolean(record.photo),
      flagged: Boolean(record.flagged),
      seen: record.seen || 0,
    }))
    .sort((a, b) => String(a.name).localeCompare(String(b.name)));
}

function hideFace(name) {
  const record = names.get(nameKey(name));
  if (!record) {
    return false;
  }
  record.flagged = true;
  persistNames();
  return true;
}

function adminPage() {
  const rows = adminList()
    .map((row) => {
      const photo = row.photo && !row.flagged
        ? `<img alt="" src="/faces/${encodeURIComponent(nameKey(row.name))}.png" width="48" height="48">`
        : "";
      const hide = row.photo
        ? `<form method="POST" action="/admin/club/hide"><input type="hidden" name="name" value="${row.name}"><button type="submit">Hide photo</button></form>`
        : "";
      return `<tr><td>${photo}</td><td>${row.name}</td><td>${row.online ? "online" : "offline"}</td><td>${row.flagged ? "hidden" : "ok"}</td><td>${hide}</td></tr>`;
    })
    .join("");
  return `<!doctype html><meta charset="utf-8"><title>Bowl & Roll club</title>
<style>body{font-family:sans-serif;background:#07101c;color:#f4f7ff;padding:24px}table{border-collapse:collapse}td,th{padding:8px 12px;border-bottom:1px solid #234}img{border-radius:24px;object-fit:cover}button{padding:6px 10px}</style>
<h1>Club names</h1>
<p>Only hide a photo for the worst stuff. Most pictures stay up.</p>
<table><tr><th></th><th>Name</th><th>Status</th><th>Photo</th><th></th></tr>${rows}</table>`;
}

function findPlayer(ws, name) {
  const query = nameKey(name);
  if (query.length < 2) {
    send(ws, { type: "error", error: "short_name" });
    return;
  }
  const exact = names.get(query);
  if (exact) {
    send(ws, { type: "found", ...publicPlayer(exact) });
    return;
  }
  const matches = [];
  for (const record of names.values()) {
    if (nameKey(record.name).startsWith(query)) {
      matches.push(publicPlayer(record));
    }
    if (matches.length >= 6) {
      break;
    }
  }
  if (matches.length === 1) {
    send(ws, { type: "found", ...matches[0] });
    return;
  }
  if (matches.length > 1) {
    send(ws, { type: "found_list", matches });
    return;
  }
  send(ws, { type: "not_found", name: cleanName(name) });
}

function cleanOptions(raw) {
  const src = raw && typeof raw === "object" ? raw : {};
  return {
    guide: Number(src.guide) || 0,
    ditch: Boolean(src.ditch),
    race: Number(src.race) || 2,
    points: Number(src.points) || 7,
    ends: Number(src.ends) || 0,
  };
}

function hostTable(ws, code, name, options) {
  const key = String(code || "").trim().toUpperCase();
  if (!/^[A-Z0-9]{4,8}$/.test(key)) {
    send(ws, { type: "error", error: "bad_code" });
    return null;
  }
  const who = cleanName(name) || playerOf(ws)?.name || "Flicker";
  let table = tables.get(key);
  if (!table) {
    table = { host: null, guest: null, touched: now(), options: {} };
    tables.set(key, table);
  }
  table.touched = now();
  table.host = { ws, name: who };
  if (options && typeof options === "object") {
    table.options = cleanOptions(options);
  }
  push.noteSeat(nameKey(who), key);
  send(ws, { type: "hosted", code: key, name: who });
  if (table.guest) {
    noteRecords(table);
    push.noteSeat(nameKey(table.guest.name), key);
    send(ws, matchedBody(key, "host", table.guest.name, table.options));
    send(table.guest.ws, matchedBody(key, "guest", who, table.options));
    announceStart(table, key);
  }
  return table;
}

function joinTable(ws, code, name) {
  const key = String(code || "").trim().toUpperCase();
  const who = cleanName(name) || playerOf(ws)?.name || "Friend";
  const table = tables.get(key);
  if (!table || !table.host) {
    send(ws, { type: "error", error: "no_table" });
    return;
  }
  // Two to a table. The same player may sit back down after a dropped line.
  const seated = table.guest;
  const back = seated && nameKey(seated.name) === nameKey(who) && playerOf(ws);
  if (seated && seated.ws !== ws && seated.ws?.readyState === 1 && !back) {
    send(ws, { type: "error", error: "table_full" });
    return;
  }
  table.touched = now();
  table.guest = { ws, name: who };
  noteRecords(table);
  push.noteSeat(nameKey(who), key);
  push.noteSeat(nameKey(table.host.name), key);
  push.takePendingInvite(nameKey(who));
  send(ws, matchedBody(key, "guest", table.host.name, table.options));
  send(table.host.ws, matchedBody(key, "host", who, table.options));
  announceStart(table, key);
}

function openSearch(ws, name, points) {
  const who = cleanName(name) || playerOf(ws)?.name || "Flicker";
  const waiting = openQueue.shift();
  if (waiting?.ws?.readyState === 1) {
    const code = `LIVE${Math.floor(Math.random() * 900 + 100)}`;
    const table = {
      host: { ws: waiting.ws, name: waiting.name },
      guest: { ws, name: who },
      touched: now(),
      // Older games only know the race to 7, so both have to ask for 5.
      options: cleanOptions({ ditch: true, points: waiting.race === 5 && Number(points) === 5 ? 5 : 7 }),
    };
    noteRecords(table);
    tables.set(code, table);
    push.noteSeat(nameKey(waiting.name), code);
    push.noteSeat(nameKey(who), code);
    send(waiting.ws, matchedBody(code, "host", who, table.options));
    send(ws, matchedBody(code, "guest", waiting.name, table.options));
    announceStart(table, code);
    return;
  }
  openQueue.push({ ws, name: who, since: now(), race: Number(points) || 7 });
  send(ws, { type: "searching" });
}

function announceStart(table, code) {
  for (const seat of [table.host, table.guest]) {
    if (!seat?.name) {
      continue;
    }
    const other = seat === table.host ? table.guest : table.host;
    push.enqueue(nameKey(seat.name), "match_start", {
      code,
      from: other?.name || "Club",
      online: Boolean(seat.ws && seat.ws.readyState === 1),
    });
  }
}

function invitePlayer(ws, to, options) {
  const from = playerOf(ws);
  if (!from) {
    send(ws, { type: "error", error: "no_hello" });
    return;
  }
  const key = nameKey(to);
  const target = names.get(key);
  const online = Boolean(target && onlineOf(target));
  if (!target && !push.canReach(key)) {
    send(ws, { type: "invite_failed", error: "offline", name: cleanName(to) });
    return;
  }
  if (target?.ws === ws || key === from.key) {
    send(ws, { type: "invite_failed", error: "self" });
    return;
  }
  const code = makeCode("I");
  const cleaned = cleanOptions(options);
  leaveTable(ws, true);
  const table = hostTable(ws, code, from.name);
  if (!table) {
    return;
  }
  table.options = cleaned;
  const targetName = target?.name || push.record(key)?.name || cleanName(to);
  if (online) {
    send(target.ws, {
      type: "invite",
      from: from.name,
      code,
      options: cleaned,
    });
  }
  push.setPendingInvite(key, { from: from.name, to: targetName, code, options: cleaned });
  const pushed = push.enqueue(key, "invite", { code, from: from.name, online });
  send(ws, { type: "invite_sent", to: targetName, code, options: cleaned, pushed: pushed.accepted });
}

function leaveTable(ws, tell = false) {
  const found = seatOf(ws);
  if (found?.queue >= 0) {
    openQueue.splice(found.queue, 1);
    return;
  }
  if (!found?.table) {
    return;
  }
  const { table, role, code } = found;
  const leaving = role === "host" ? table.host : table.guest;
  const other = role === "host" ? table.guest : table.host;
  table.touched = now();
  const stay = role === "host" ? "guest" : "host";
  if (table.records && !table.rated && other?.ws && !table.reports?.[role]) {
    table.gone = role;
    const told = table.reports?.[stay];
    if (told) {
      rateTable(table, (told.you > told.them) === (stay === "host"));
    } else if ((table.shots || 0) >= FORFEIT_SHOTS) {
      rateTable(table, stay === "host");
    }
  }
  if (other?.ws) {
    send(other.ws, { type: "peer_left" });
  }
  if (role === "host") {
    table.host = null;
  } else {
    table.guest = null;
  }
  if (leaving?.name) {
    push.noteSeat(nameKey(leaving.name), "");
  }
  if (tell && other?.name && leaving?.name) {
    push.enqueue(nameKey(other.name), "match_finished", {
      code,
      from: leaving.name,
      summary: `${leaving.name} left the match`,
      online: Boolean(other.ws && other.ws.readyState === 1),
    });
  }
  if (!table.host && !table.guest) {
    tables.delete(code);
  }
}

function drop(ws) {
  const seat = seats.get(ws);
  leaveTable(ws, true);
  if (seat) {
    push.noteDrop(seat.key);
    const rec = names.get(seat.key);
    if (rec?.ws === ws) {
      rec.ws = null;
      rec.seen = now();
    }
    seats.delete(ws);
  }
}

function sendJson(res, status, body, extra = {}) {
  res.writeHead(status, {
    "content-type": "application/json",
    "cache-control": "no-store",
    "access-control-allow-origin": "*",
    ...extra,
  });
  res.end(typeof body === "string" ? body : JSON.stringify(body));
}

function safeEqual(left, right) {
  const a = Buffer.from(String(left));
  const b = Buffer.from(String(right));
  if (a.length !== b.length) {
    return false;
  }
  return crypto.timingSafeEqual(a, b);
}

function otaSettings(options = {}) {
  return {
    otaDir: options.otaDir ?? process.env.OTA_DIR ?? "",
    uploadToken: options.uploadToken ?? process.env.OTA_UPLOAD_TOKEN ?? "",
    publicBase: (options.publicBase ?? process.env.OTA_PUBLIC_BASE ?? "https://bowl-roll-club.fly.dev").replace(/\/$/, ""),
  };
}

function manifestPath(settings) {
  if (settings.otaDir) {
    const live = path.join(settings.otaDir, "ota.json");
    if (fs.existsSync(live)) {
      return live;
    }
  }
  return IMAGE_OTA_PATH;
}

function safePackName(name) {
  return /^[A-Za-z0-9._-]+\.pck$/.test(name) && !name.includes("..");
}

function bakedPack(name) {
  if (!safePackName(name)) {
    return null;
  }
  const full = path.resolve(path.join(HERE, "ota"), name);
  const base = path.resolve(path.join(HERE, "ota")) + path.sep;
  if (!full.startsWith(base) || !fs.existsSync(full) || !fs.statSync(full).isFile()) {
    return null;
  }
  return full;
}

function findPack(settings, name) {
  if (!safePackName(name)) {
    return null;
  }
  const roots = [];
  if (settings.otaDir) {
    roots.push(path.join(settings.otaDir, "packs"));
  }
  roots.push(IMAGE_PACKS);
  for (const root of roots) {
    const full = path.resolve(root, name);
    const base = path.resolve(root) + path.sep;
    if (!full.startsWith(base) || !fs.existsSync(full) || !fs.statSync(full).isFile()) {
      continue;
    }
    return full;
  }
  return null;
}

function readBody(req, limit) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on("data", (chunk) => {
      size += chunk.length;
      if (size > limit) {
        reject(Object.assign(new Error("too_large"), { status: 413 }));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on("end", () => resolve(Buffer.concat(chunks)));
    req.on("error", reject);
  });
}

function header(req, name) {
  const value = req.headers[name.toLowerCase()];
  return Array.isArray(value) ? value[0] : value || "";
}

async function handlePublish(req, res, settings) {
  if (!settings.uploadToken) {
    sendJson(res, 403, { error: "upload_disabled" });
    return;
  }
  const offered = header(req, "authorization").replace(/^Bearer\s+/i, "");
  if (!offered || !safeEqual(offered, settings.uploadToken)) {
    sendJson(res, 401, { error: "bad_token" });
    return;
  }
  if (!settings.otaDir || !fs.existsSync(settings.otaDir)) {
    sendJson(res, 409, {
      error: "no_volume",
      hint: "Create the Fly volume ota_data and mount it at /data before publishing.",
    });
    return;
  }
  const version = header(req, "x-ota-version").trim();
  const versionCode = Number(header(req, "x-ota-version-code"));
  const minApk = Number(header(req, "x-ota-min-apk"));
  const filename = header(req, "x-ota-filename").trim();
  const sha = header(req, "x-ota-sha256").trim().toLowerCase();
  const fingerprint = header(req, "x-ota-fingerprint").trim().toLowerCase();
  let notes = "Game update";
  const notesB64 = header(req, "x-ota-notes-b64");
  if (notesB64) {
    try {
      notes = Buffer.from(notesB64, "base64").toString("utf8");
    } catch {
      sendJson(res, 400, { error: "bad_notes" });
      return;
    }
  }
  notes = notes.replace(/\s+/g, " ").trim().slice(0, 240) || "Game update";
  if (!/^\d+\.\d+\.\d+$/.test(version) || !safePackName(filename)) {
    sendJson(res, 400, { error: "bad_version" });
    return;
  }
  if (!Number.isInteger(versionCode) || !Number.isInteger(minApk) || versionCode <= minApk || minApk < 1) {
    sendJson(res, 400, { error: "bad_codes" });
    return;
  }
  if (!/^[0-9a-f]{64}$/.test(sha)) {
    sendJson(res, 400, { error: "bad_sha" });
    return;
  }
  let body;
  try {
    body = await readBody(req, MAX_PACK_BYTES);
  } catch (err) {
    if (!res.headersSent) {
      sendJson(res, err.status || 400, { error: err.message || "bad_body" });
    }
    return;
  }
  const got = crypto.createHash("sha256").update(body).digest("hex");
  if (got !== sha) {
    sendJson(res, 400, { error: "sha_mismatch" });
    return;
  }
  const packDir = path.join(settings.otaDir, "packs");
  fs.mkdirSync(packDir, { recursive: true });
  const part = path.join(packDir, `${filename}.part`);
  const finalPack = path.join(packDir, filename);
  fs.writeFileSync(part, body);
  fs.renameSync(part, finalPack);
  const manifest = {
    version,
    version_code: versionCode,
    min_apk: minApk,
    pck_url: `${settings.publicBase}/packs/${filename}`,
    pck_sha256: got,
    notes,
  };
  if (/^[0-9a-f]{64}$/.test(fingerprint)) {
    manifest.binary_fingerprint = fingerprint;
  }
  const manifestFile = path.join(settings.otaDir, "ota.json");
  const tmp = `${manifestFile}.tmp`;
  fs.writeFileSync(tmp, `${JSON.stringify(manifest, null, 2)}\n`);
  fs.renameSync(tmp, manifestFile);
  const packs = fs
    .readdirSync(packDir)
    .filter((name) => name.endsWith(".pck"))
    .map((name) => ({ name, mtime: fs.statSync(path.join(packDir, name)).mtimeMs }))
    .sort((a, b) => b.mtime - a.mtime);
  for (const old of packs.slice(3)) {
    if (old.name !== filename) {
      fs.rmSync(path.join(packDir, old.name), { force: true });
    }
  }
  sendJson(res, 200, { ok: true, ...manifest });
}

export function createClub(options = {}) {
  tables.clear();
  openQueue.splice(0, openQueue.length);
  names.clear();
  seats.clear();
  resetPairs();
  events = blankEvents();
  const settings = otaSettings(options);
  namesPath = options.namesFile ?? (settings.otaDir ? path.join(settings.otaDir, "club-names.json") : "");
  facesPath = options.facesDir ?? (settings.otaDir ? path.join(settings.otaDir, "faces") : "");
  loadNames();
  const transport = options.sender
    ? { sender: options.sender, configured: () => ({ fcm: false, apns: false }) }
    : createTransport(options.env);
  push = createPushService({
    file: options.pushFile ?? (settings.otaDir ? path.join(settings.otaDir, "push-tokens.json") : ""),
    sender: transport.sender,
    now: options.now,
    configured: () => transport.configured(),
  });
  const server = http.createServer((req, res) => {
    const url = String(req.url || "").split("?")[0];
    if (url === "/health" || url === "/") {
      sendJson(res, 200, {
        ok: true,
        club: "bowl-roll",
        tables: tables.size,
        searching: openQueue.length,
        names: names.size,
        names_file: Boolean(namesPath),
        ota_upload: Boolean(settings.uploadToken),
        ota_durable: Boolean(settings.otaDir && fs.existsSync(settings.otaDir)),
        push_fcm: push.configured().fcm,
        push_apns: push.configured().apns,
      });
      return;
    }
    if (url === "/ota.json" || url === "/ota") {
      try {
        sendJson(res, 200, fs.readFileSync(manifestPath(settings), "utf8"));
      } catch {
        sendJson(res, 404, { error: "no_ota" });
      }
      return;
    }
    if (url.startsWith("/ota/") && url.endsWith(".pck")) {
      const name = path.basename(url);
      const file = findPack(settings, name) || bakedPack(name);
      if (!file) {
        res.writeHead(404);
        res.end("not found");
        return;
      }
      const stat = fs.statSync(file);
      res.writeHead(200, {
        "content-type": "application/octet-stream",
        "content-length": stat.size,
        "cache-control": "public, max-age=3600",
        "access-control-allow-origin": "*",
      });
      if (req.method === "HEAD") {
        res.end();
        return;
      }
      fs.createReadStream(file).pipe(res);
      return;
    }
    if (url.startsWith("/packs/")) {
      const file = findPack(settings, path.basename(url));
      if (!file) {
        res.writeHead(404);
        res.end("not found");
        return;
      }
      res.writeHead(200, {
        "content-type": "application/octet-stream",
        "content-length": fs.statSync(file).size,
        "cache-control": "no-store",
      });
      fs.createReadStream(file).pipe(res);
      return;
    }
    if (req.method === "POST" && url === "/ota/publish") {
      handlePublish(req, res, settings);
      return;
    }
    if (url.startsWith("/faces/") && url.endsWith(".png")) {
      serveFace(req, res, path.basename(url, ".png"));
      return;
    }
    if ((req.method === "GET" || req.method === "HEAD") && url === "/admin/club") {
      if (!adminAuth(req, settings)) {
        sendJson(res, 401, { error: "bad_token" });
        return;
      }
      if ((header(req, "accept") || "").includes("application/json") || new URL(req.url || "/", "http://club.local").searchParams.get("format") === "json") {
        sendJson(res, 200, { players: adminList() });
        return;
      }
      res.writeHead(200, { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" });
      res.end(adminPage());
      return;
    }
    if (req.method === "POST" && url === "/admin/club/hide") {
      if (!adminAuth(req, settings)) {
        sendJson(res, 401, { error: "bad_token" });
        return;
      }
      readBody(req, 4096)
        .then((body) => {
          const text = body.toString("utf8");
          let ident = "";
          try {
            const parsed = JSON.parse(text);
            ident = parsed && parsed.name ? String(parsed.name) : "";
          } catch {
            ident = String(new URLSearchParams(text).get("name") || "");
          }
          if (!hideFace(ident)) {
            sendJson(res, 404, { error: "missing" });
            return;
          }
          sendJson(res, 200, { ok: true, name: cleanName(ident) });
        })
        .catch(() => sendJson(res, 400, { error: "bad_body" }));
      return;
    }
    res.writeHead(404);
    res.end("not found");
  });

  const wss = new WebSocketServer({ server, path: "/ws" });
  wss.on("connection", (ws) => {
    ws.on("message", (raw) => {
      let msg;
      try {
        msg = JSON.parse(String(raw));
      } catch {
        send(ws, { type: "error", error: "bad_json" });
        return;
      }
      const type = String(msg.type || "");
      prune();
      if (type === "hello") {
        hello(ws, msg.name, msg.device, msg.card);
      } else if (type === "check_name") {
        checkName(ws, msg.name, msg.device);
      } else if (type === "face") {
        saveFace(ws, msg.png || msg.image);
      } else if (type === "find") {
        findPlayer(ws, msg.name);
      } else if (type === "invite") {
        invitePlayer(ws, msg.to, msg.options);
      } else if (type === "leave") {
        leaveTable(ws, true);
      } else if (type === "push_register") {
        const seat = playerOf(ws);
        if (!seat) {
          send(ws, { type: "error", error: "no_hello" });
        } else {
          const result = push.register(seat.key, seat.name, msg.token, msg.platform, msg.enabled !== false);
          send(ws, result.ok ? { type: "push_ok" } : { type: "error", error: result.error || "bad_token" });
        }
      } else if (type === "push_prefs") {
        const seat = playerOf(ws);
        if (!seat) {
          send(ws, { type: "error", error: "no_hello" });
        } else {
          push.setPrefs(seat.key, msg.enabled === true);
          send(ws, { type: "push_ok" });
        }
      } else if (type === "presence") {
        const seat = playerOf(ws);
        if (seat) {
          push.setPresence(seat.key, msg.foreground !== false);
        }
      } else if (type === "match_over") {
        const found = seatOf(ws);
        const other = found?.role === "host" ? found.table?.guest : found?.table?.host;
        if (other?.name) {
          push.enqueue(nameKey(other.name), "match_finished", {
            code: found.code,
            from: playerOf(ws)?.name || "",
            summary: msg.summary,
            online: Boolean(other.ws && other.ws.readyState === 1),
          });
        }
        send(ws, { type: "match_noted" });
      } else if (type === "host") {
        hostTable(ws, msg.code, msg.name, msg.options);
      } else if (type === "join") {
        joinTable(ws, msg.code, msg.name);
      } else if (type === "search") {
        openSearch(ws, msg.name, msg.points);
      } else if (type === "post_card") {
        postCard(ws, msg.card);
      } else if (type === "board") {
        sendBoard(ws, msg);
      } else if (EVENT_TYPES.has(type)) {
        onEvents(ws, type, msg);
      } else if (type === "match_result") {
        reportMatch(ws, msg);
      } else if (type === "club_result") {
        reportClub(ws, msg);
      } else if (type === "prize_claimed") {
        const record = recordOf(ws);
        if (claimPrize(record, msg.week)) {
          persistNames();
        }
      } else if (type === "relay") {
        const found = seatOf(ws);
        if (found?.table) {
          found.table.touched = now();
          relay(ws, found.table, { type: "relay", from: found.role, payload: msg.payload });
          const other = found.role === "host" ? found.table.guest : found.table.host;
          const kind = String(msg.payload && typeof msg.payload === "object" ? msg.payload.kind : "");
          if (kind === "shot") {
            found.table.shots = (found.table.shots || 0) + 1;
          }
          if (other?.name && (kind === "shot" || kind === "skip")) {
            const me = found.role === "host" ? found.table.host : found.table.guest;
            push.enqueue(nameKey(other.name), "your_turn", {
              code: found.code,
              from: me?.name || "",
              online: Boolean(other.ws && other.ws.readyState === 1),
            });
          }
        }
      } else {
        send(ws, { type: "error", error: "unknown_type" });
      }
    });
    ws.on("close", () => drop(ws));
    ws.on("error", () => drop(ws));
  });
  return { server, wss, settings, push };
}

const invokedDirectly =
  process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);

if (invokedDirectly) {
  const club = createClub();
  setInterval(prune, 30_000).unref();
  club.server.listen(PORT, "0.0.0.0", () => {
    console.log(`bowl-roll club on 0.0.0.0:${PORT}`);
  });
}
