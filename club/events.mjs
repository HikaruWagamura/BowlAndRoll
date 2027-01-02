// Daily and weekly challenges, dares between friends, and the weekend cup.
// Nothing here touches a rating. Every function takes the time, so the tests
// can move the clock.

import { dayKey, prizePlaces, weekKey } from "./league.mjs";

const DAY_MS = 24 * 60 * 60 * 1000;
export const CUP_SIZE = 8;
export const DARE_DAYS = 7;
const MOST_DARES = 400;
const KEPT = 20;

// best: which way is better. once: only the first score counts.
export const GAMES = {
  range: { best: "high", once: true, span: "day", low: 0, high: 60000, prizes: [10, 6, 3] },
  crazy: { best: "low", once: true, span: "day", low: 3, high: 40, prizes: [10, 6, 3] },
  pins: { best: "high", once: false, span: "week", low: 0, high: 770, prizes: [25, 15, 10] },
};
export const DARES = { range: { low: -200, high: 13000 }, pins: { low: 0, high: 770 } };
export const CUP_PRIZES = { champion: 60, final: 30, semi: 10 };

export function dayNumber(date = new Date()) {
  return Math.floor(date.getTime() / DAY_MS);
}

function whole(value, low, high) {
  const n = Number(value);
  return Number.isFinite(n) && Math.round(n) >= low && Math.round(n) <= high ? Math.round(n) : null;
}

// Players pick their own names, and "constructor" is a good enough name. A box
// with no prototype only ever holds what was put in it.
const box = () => Object.create(null);

function bare(value) {
  if (Array.isArray(value)) {
    return value.map(bare);
  }
  if (!value || typeof value !== "object") {
    return value;
  }
  const out = box();
  for (const key of Object.keys(value)) {
    out[key] = bare(value[key]);
  }
  return out;
}

export function blankEvents() {
  return { boards: box(), dares: box(), cup: null, gifts: box() };
}

export function loadEvents(raw) {
  const out = blankEvents();
  if (!raw || typeof raw !== "object") {
    return out;
  }
  for (const key of ["boards", "dares", "gifts"]) {
    if (raw[key] && typeof raw[key] === "object" && !Array.isArray(raw[key])) {
      out[key] = bare(raw[key]);
    }
  }
  out.cup = raw.cup && typeof raw.cup === "object" ? bare(raw.cup) : null;
  return out;
}

function spanOf(game, date) {
  return GAMES[game].span === "day" ? String(dayNumber(date)) : weekKey(date);
}

function rowsOf(board, game) {
  const way = GAMES[game].best === "high" ? -1 : 1;
  return Object.values(board?.rows || {}).sort((a, b) => way * (a.score - b.score) || a.at - b.at);
}

export function gift(store, key, ident, gold, why) {
  const list = (store.gifts[key] = store.gifts[key] || []);
  if (gold > 0 && !list.some((row) => row.id === ident)) {
    list.push({ id: ident, gold, why });
    while (list.length > KEPT) {
      list.shift();
    }
  }
}

export function claimGift(store, key, ident) {
  const list = store.gifts[key];
  if (!list || !list.some((row) => row.id === ident)) {
    return false;
  }
  store.gifts[key] = list.filter((row) => row.id !== ident);
  if (!store.gifts[key].length) {
    delete store.gifts[key];
  }
  return true;
}

const WHY = { range: "Daily Range", crazy: "Daily Crazy Bowls", pins: "Weekly Pins" };

// Pays out every board whose day or week has gone, and tidies old dares.
export function tick(store, date = new Date(), ratings = () => 1000) {
  let changed = false;
  for (const game of Object.keys(GAMES)) {
    const board = store.boards[game];
    if (board && board.span !== spanOf(game, date)) {
      const rows = rowsOf(board, game);
      const places = Math.min(GAMES[game].prizes.length, prizePlaces(rows.length));
      for (let i = 0; i < places; i += 1) {
        gift(store, rows[i].key, `${game}:${board.span}`, GAMES[game].prizes[i], `${WHY[game]}, place ${i + 1}`);
      }
      delete store.boards[game];
      changed = true;
    }
  }
  for (const [code, dare] of Object.entries(store.dares)) {
    if (date.getTime() - dare.at > DARE_DAYS * DAY_MS) {
      delete store.dares[code];
      changed = true;
    }
  }
  return tickCup(store, date, ratings) || changed;
}

// Gives back "", or why the score was not taken.
export function postScore(store, player, msg, date = new Date()) {
  const game = String(msg.game || "");
  const rule = GAMES[game];
  if (!rule) {
    return "bad_game";
  }
  const score = whole(msg.score, rule.low, rule.high);
  if (score === null) {
    return "bad_score";
  }
  if (rule.span === "day" && Number(msg.day) !== dayNumber(date)) {
    return "day_over";
  }
  const span = spanOf(game, date);
  const board = (store.boards[game] = store.boards[game] || { span, rows: box() });
  const had = board.rows[player.key];
  if (had && rule.once) {
    return "already";
  }
  if (had && (rule.best === "high" ? had.score >= score : had.score <= score)) {
    return "";
  }
  board.rows[player.key] = { key: player.key, name: player.name, bowl: player.bowl || "", score, at: date.getTime() };
  return "";
}

function boardView(store, game, key) {
  const rows = rowsOf(store.boards[game], game).map((row, i) => ({
    place: i + 1, name: row.name, bowl: row.bowl, score: row.score, you: row.key === key,
  }));
  return { rows: rows.slice(0, 25), you: rows.find((row) => row.you) || null, count: rows.length, prizes: GAMES[game].prizes };
}

// ---- Beat my shot ------------------------------------------------------------

export function makeDare(store, player, msg, code, date = new Date()) {
  const game = String(msg.game || "");
  const rule = DARES[game];
  const score = rule ? whole(msg.score, rule.low, rule.high) : null;
  const seed = whole(msg.seed || 0, 0, 2 ** 31);
  if (score === null || seed === null) {
    return null;
  }
  const mine = Object.entries(store.dares).filter(([, d]) => d.key === player.key);
  if (mine.length >= 10) {
    mine.sort((a, b) => a[1].at - b[1].at);
    delete store.dares[mine[0][0]];
  }
  if (Object.keys(store.dares).length >= MOST_DARES) {
    const oldest = Object.entries(store.dares).sort((a, b) => a[1].at - b[1].at)[0];
    delete store.dares[oldest[0]];
  }
  const dare = {
    code, game, seed, score, key: player.key, name: player.name, to: String(msg.to || ""),
    at: date.getTime(), answers: box(),
  };
  store.dares[code] = dare;
  return dare;
}

export function dareView(dare, key) {
  const answers = Object.values(dare.answers).sort((a, b) => b.score - a.score);
  return {
    code: dare.code, game: dare.game, seed: dare.seed, score: dare.score, name: dare.name,
    yours: dare.key === key, mine: dare.answers[key]?.score ?? null,
    answers: answers.slice(0, 8).map((a) => ({ name: a.name, score: a.score, won: a.score > dare.score })),
  };
}

export function answerDare(store, player, msg, date = new Date()) {
  const dare = store.dares[String(msg.code || "").toUpperCase()];
  if (!dare) {
    return { error: "no_dare" };
  }
  if (dare.key === player.key) {
    return { error: "own_dare" };
  }
  if (dare.answers[player.key]) {
    return { error: "already" };
  }
  const score = whole(msg.score, DARES[dare.game].low, DARES[dare.game].high);
  if (score === null) {
    return { error: "bad_score" };
  }
  if (Object.keys(dare.answers).length >= 50) {
    return { error: "full" };
  }
  dare.answers[player.key] = { name: player.name, score, at: date.getTime() };
  return { dare, won: score > dare.score };
}

// ---- The weekend cup ---------------------------------------------------------
// Enter Monday to Friday. Quarter finals all day Saturday, semi finals Sunday
// until 3pm, the final until midnight. Times are UTC. Everybody in a round bowls
// the same Range, whenever it suits them. Empty places go to house bowlers,
// who are always called House, so nobody mistakes one for a person.

export function cupStage(date = new Date()) {
  const day = (date.getUTCDay() + 6) % 7;
  if (day < 5) {
    return -1;
  }
  return day === 5 ? 0 : date.getUTCHours() < 15 ? 1 : 2;
}

export function cupEnds(date = new Date()) {
  const start = Date.parse(`${weekKey(date)}T00:00:00Z`);
  const stage = cupStage(date);
  const at = start + [5, 6, 6 + 15 / 24, 7][stage + 1] * DAY_MS;
  return Math.max(0, Math.round((at - date.getTime()) / 1000));
}

function hash(text) {
  let h = 2166136261;
  for (const c of String(text)) {
    h = Math.imul(h ^ c.charCodeAt(0), 16777619);
  }
  return h >>> 0;
}

export function cupSeed(week, draw, round) {
  return (hash(`cup|${week}|${draw}|${round}`) % 2000000000) + 1;
}

const isHouse = (key) => String(key).startsWith("#");

function houseScore(week, draw, round, key) {
  return 400 + (hash(`${week}|${draw}|${round}|${key}`) % 25) * 50;
}

// 1 v 8, 4 v 5, 2 v 7, 3 v 6.
const SEEDS = [0, 7, 3, 4, 1, 6, 2, 5];

function makeDraws(cup, ratings) {
  const keys = Object.keys(cup.entries).sort((a, b) => ratings(b) - ratings(a) || a.localeCompare(b));
  cup.draws = [];
  for (let n = 0; n < keys.length; n += CUP_SIZE) {
    const in_it = keys.slice(n, n + CUP_SIZE);
    for (let h = 1; in_it.length < CUP_SIZE; h += 1) {
      in_it.push(`#${h}`);
    }
    cup.draws.push({ rounds: [SEEDS.map((i) => in_it[i])], scores: [box(), box(), box()], champion: "" });
  }
}

function scoreIn(cup, n, round, key) {
  return isHouse(key) ? houseScore(cup.week, n, round, key) : cup.draws[n].scores[round][key];
}

// A missed round loses to a played one. If both miss, the higher seed goes on.
function winnerOf(cup, n, round, a, b) {
  const x = scoreIn(cup, n, round, a) ?? -1e9;
  const y = scoreIn(cup, n, round, b) ?? -1e9;
  if (x === y) {
    // A person beats the house on a tie.
    return isHouse(a) && !isHouse(b) ? b : a;
  }
  return x > y ? a : b;
}

function closeRound(store, cup, round) {
  cup.draws.forEach((draw, n) => {
    const now = draw.rounds[round];
    const next = [];
    for (let i = 0; i < now.length; i += 2) {
      const won = winnerOf(cup, n, round, now[i], now[i + 1]);
      const lost = won === now[i] ? now[i + 1] : now[i];
      next.push(won);
      const pay = [0, CUP_PRIZES.semi, CUP_PRIZES.final][round];
      if (pay && !isHouse(lost) && draw.scores[round][lost] !== undefined) {
        gift(store, lost, `cup:${cup.week}`, pay, round === 2 ? "Weekend Cup runner-up" : "Weekend Cup semi final");
      }
    }
    draw.rounds.push(next);
    if (round === 2) {
      // Nobody wins a cup without bowling the final.
      draw.champion = scoreIn(cup, n, round, next[0]) === undefined ? "" : next[0];
      if (draw.champion && !isHouse(draw.champion)) {
        gift(store, next[0], `cup:${cup.week}`, CUP_PRIZES.champion, "Weekend Cup champion");
      }
    }
  });
}

export function tickCup(store, date = new Date(), ratings = () => 1000) {
  const week = weekKey(date);
  let changed = false;
  let cup = store.cup;
  const settleTo = (last) => {
    if (!cup.draws) {
      makeDraws(cup, ratings);
      changed = true;
    }
    for (let round = cup.closed || 0; round < last; round += 1) {
      closeRound(store, cup, round);
      cup.closed = round + 1;
      changed = true;
    }
  };
  if (cup && cup.week !== week) {
    settleTo(3);
    const winners = cup.draws.map((d) => d.champion).filter((k) => k && !isHouse(k)).map((k) => cup.entries[k].name);
    store.cup = cup = { week, entries: box(), draws: null, closed: 0, last: winners.slice(0, 5) };
    return true;
  }
  if (!cup) {
    store.cup = cup = { week, entries: box(), draws: null, closed: 0, last: [] };
    changed = true;
  }
  const stage = cupStage(date);
  if (stage >= 0) {
    settleTo(stage);
  }
  return changed;
}

export function enterCup(store, player, date = new Date()) {
  if (cupStage(date) >= 0) {
    return "closed";
  }
  store.cup.entries[player.key] = { name: player.name, bowl: player.bowl || "" };
  return "";
}

function findDraw(cup, key) {
  return (cup?.draws || []).findIndex((d) => d.rounds[0].includes(key));
}

export function postCup(store, player, msg, date = new Date()) {
  const cup = store.cup;
  const round = cupStage(date);
  const n = findDraw(cup, player.key);
  if (round < 0 || n < 0 || !cup.draws[n].rounds[round]?.includes(player.key)) {
    return "not_in";
  }
  // A round that closed while they were bowling cannot be scored late.
  if (Number(msg.seed) !== cupSeed(cup.week, n, round)) {
    return "round_over";
  }
  if (cup.draws[n].scores[round][player.key] !== undefined) {
    return "already";
  }
  const score = whole(msg.score, 0, GAMES.range.high);
  if (score === null) {
    return "bad_score";
  }
  cup.draws[n].scores[round][player.key] = score;
  return "";
}

function cupView(store, key, date) {
  const cup = store.cup;
  const stage = cupStage(date);
  const view = {
    stage, ends: cupEnds(date), entered: Boolean(cup.entries[key]), count: Object.keys(cup.entries).length,
    last: cup.last || [], prizes: CUP_PRIZES, pairs: [], alive: false, played: false, seed: 0, round: stage,
  };
  const n = findDraw(cup, key);
  if (n < 0 || stage < 0) {
    return view;
  }
  const draw = cup.draws[n];
  const nameOf = (k) => (isHouse(k) ? `House ${k.slice(1)}` : cup.entries[k]?.name || "Bowler");
  view.seed = cupSeed(cup.week, n, stage);
  view.alive = draw.rounds[stage].includes(key);
  view.played = draw.scores[stage][key] !== undefined;
  draw.rounds.slice(0, 3).forEach((keys, round) => {
    for (let i = 0; i < keys.length; i += 2) {
      const over = round < stage;
      // While a round is open you see who has bowled, not what they scored.
      const side = (k) => ({
        name: nameOf(k), you: k === key, house: isHouse(k),
        score: over || k === key ? (scoreIn(cup, n, round, k) ?? null) : null,
        done: isHouse(k) || draw.scores[round][k] !== undefined,
        won: over && draw.rounds[round + 1]?.includes(k),
      });
      view.pairs.push({ round, a: side(keys[i]), b: side(keys[i + 1]) });
    }
  });
  return view;
}

// ---- Everything one phone needs ----------------------------------------------

export function eventsView(store, key, date = new Date()) {
  if (!store.cup) {
    tickCup(store, date);
  }
  const next = (dayNumber(date) + 1) * DAY_MS;
  const week = Date.parse(`${weekKey(date)}T00:00:00Z`) + 7 * DAY_MS;
  const dares = Object.values(store.dares).filter((d) => d.key === key || d.to === key || d.answers[key]);
  return {
    type: "events",
    day: dayNumber(date),
    day_left: Math.max(0, Math.round((next - date.getTime()) / 1000)),
    week_left: Math.max(0, Math.round((week - date.getTime()) / 1000)),
    range: boardView(store, "range", key),
    crazy: boardView(store, "crazy", key),
    pins: boardView(store, "pins", key),
    cup: cupView(store, key, date),
    dares: dares.sort((a, b) => b.at - a.at).slice(0, 12).map((d) => dareView(d, key)),
    gifts: store.gifts[key] || [],
  };
}

// Somebody changed their name. Everything they own goes with them.
export function renamePlayer(store, from, to, name) {
  if (from === to) {
    return;
  }
  const move = (held) => {
    if (held && held[from] !== undefined) {
      held[to] = held[from];
      delete held[from];
    }
  };
  for (const board of Object.values(store.boards)) {
    move(board.rows);
    if (board.rows[to]) {
      board.rows[to].key = to;
      board.rows[to].name = name;
    }
  }
  for (const dare of Object.values(store.dares)) {
    if (dare.key === from) {
      dare.key = to;
      dare.name = name;
    }
    if (dare.to === from) {
      dare.to = to;
    }
    move(dare.answers);
  }
  move(store.gifts);
  if (store.cup) {
    move(store.cup.entries);
    if (store.cup.entries[to]) {
      store.cup.entries[to].name = name;
    }
    for (const draw of store.cup.draws || []) {
      draw.rounds = draw.rounds.map((keys) => keys.map((k) => (k === from ? to : k)));
      draw.scores.forEach(move);
      draw.champion = draw.champion === from ? to : draw.champion;
    }
  }
}
