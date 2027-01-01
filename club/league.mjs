// The weekly league, and ratings the club works out for itself.
// A phone reports a score. It never reports a rating.
// Matches the shapes scripts/premium/ranked_data.gd reads.

import { FLOOR, START, clampInt, delta, rollMonth, viewStanding } from "./rating.mjs";

export const GROUP_SIZE = 20;
export const PRIZES = [500, 300, 200, 100, 100];
export const TRAIL = 10;
// Club AI games are played on one phone, so nobody else can confirm them.
// They still count, but only this far and this often. A phone that was
// offline sends the games it owes together, so there is no pace limit.
export const CLUB_CEILING = 1299;
export const CLUB_DAILY = 10;
export const PAIR_DAILY = 5;
// A match has started for real once this many bowls have crossed the club.
export const FORFEIT_SHOTS = 6;
const AI_RATING = [880, 1000, 1280];
const DAY_MS = 24 * 60 * 60 * 1000;

export function dayKey(date = new Date()) {
  return date.toISOString().slice(0, 10);
}

export function weekKey(date = new Date()) {
  const day = (date.getUTCDay() + 6) % 7;
  return dayKey(new Date(date.getTime() - day * DAY_MS));
}

export function weekLeftSeconds(date = new Date()) {
  const start = Date.parse(`${weekKey(date)}T00:00:00Z`);
  return Math.max(0, Math.round((start + 7 * DAY_MS - date.getTime()) / 1000));
}

function numbers(value, count, min, max) {
  return (Array.isArray(value) ? value : []).slice(-count).map((n) => clampInt(n, min, max));
}

export function cleanBowl(value) {
  const ident = String(value || "").toLowerCase();
  return /^[a-z]{2,16}$/.test(ident) ? ident : "";
}

// Fields a record keeps for the league. Used when names are saved and loaded.
export function leagueFields(record) {
  return {
    week: String(record.week || ""),
    group: String(record.group || ""),
    week_gain: clampInt(record.week_gain || 0, -5000, 5000),
    week_games: clampInt(record.week_games || 0, 0, 100000),
    week_trail: numbers(record.week_trail, 24, -5000, 5000),
    trail: numbers(record.trail, TRAIL, FLOOR, 4000),
    recent: String(record.recent || "").replace(/[^WL]/g, "").slice(-TRAIL),
    bowl: cleanBowl(record.bowl),
    prize: record.prize && typeof record.prize === "object" ? record.prize : null,
    snap_day: String(record.snap_day || ""),
    snap_place: clampInt(record.snap_place || 0, 0, 1000),
    club_day: String(record.club_day || ""),
    club_today: clampInt(record.club_today || 0, 0, 100000),
  };
}

function byGain(a, b) {
  return (
    (b.week_gain || 0) - (a.week_gain || 0) ||
    (b.week_games || 0) - (a.week_games || 0) ||
    String(a.name).localeCompare(String(b.name))
  );
}

function groupOf(all, week, group) {
  return all.filter((r) => r.week === week && r.group === group).sort(byGain);
}

export function prizePlaces(size) {
  return Math.min(PRIZES.length, Math.floor(size / 2));
}

// Close every week that has ended, and put its prizes by for the winners.
export function rollLeague(names, date = new Date()) {
  const key = weekKey(date);
  const all = [...names.values()].filter((r) => r?.name);
  const ended = new Map();
  for (const record of all) {
    if (record.week && record.week !== key) {
      const ident = `${record.week}|${record.group}`;
      if (!ended.has(ident)) {
        ended.set(ident, []);
      }
      ended.get(ident).push(record);
    }
  }
  for (const rows of ended.values()) {
    rows.sort(byGain);
    const paid = prizePlaces(rows.length);
    rows.forEach((record, i) => {
      if (i < paid && record.week_gain > 0) {
        // An unclaimed prize is added to, not thrown away.
        const waiting = record.prize?.gold || 0;
        record.prize = { week: record.week, place: i + 1, gold: PRIZES[i] + waiting };
      }
      record.week = "";
      record.group = "";
      record.week_gain = 0;
      record.week_games = 0;
      record.week_trail = [];
      record.snap_day = "";
      record.snap_place = 0;
    });
  }
  return ended.size > 0;
}

function joinWeek(names, record, date) {
  const key = weekKey(date);
  if (record.week === key && record.group) {
    return;
  }
  const groups = new Map();
  for (const other of names.values()) {
    if (other !== record && other?.week === key && other.group) {
      const g = groups.get(other.group) || { size: 0, sum: 0 };
      g.size += 1;
      g.sum += other.rating || START;
      groups.set(other.group, g);
    }
  }
  let best = "";
  let gap = Infinity;
  for (const [ident, g] of groups) {
    const away = Math.abs(g.sum / g.size - (record.rating || START));
    if (g.size < GROUP_SIZE && away < gap) {
      best = ident;
      gap = away;
    }
  }
  // Keep a small club together. Only open a new table when the rest are full
  // or a long way off in rating and there is already a table worth joining.
  const roomy = best !== "" && (gap <= 350 || groups.get(best).size < GROUP_SIZE / 2);
  record.week = key;
  record.group = roomy ? best : `G${groups.size + 1}`;
  record.week_gain = 0;
  record.week_games = 0;
  record.week_trail = [];
}

function snapshot(names, record, date) {
  const today = dayKey(date);
  const rows = groupOf([...names.values()], record.week, record.group);
  if (rows.some((r) => r.snap_day === today)) {
    rows.forEach((r, i) => {
      if (r.snap_day !== today) {
        r.snap_day = today;
        r.snap_place = i + 1;
      }
    });
    return;
  }
  rows.forEach((r, i) => {
    r.snap_day = today;
    r.snap_place = i + 1;
  });
}

export function rate(names, record, them, won, live, date = new Date()) {
  rollLeague(names, date);
  joinWeek(names, record, date);
  snapshot(names, record, date);
  rollMonth(record, date);
  const before = clampInt(record.rating || START, FLOOR, 4000);
  let after = Math.max(FLOOR, before + delta(before, them, won, live));
  if (!live && won) {
    after = Math.max(before, Math.min(after, CLUB_CEILING));
  }
  if (!record.trail?.length) {
    record.trail = [before];
  }
  record.rating = after;
  record.rated = true;
  record.games = (record.games || 0) + 1;
  record.month_games = (record.month_games || 0) + 1;
  record.wins = (record.wins || 0) + (won ? 1 : 0);
  record.losses = (record.losses || 0) + (won ? 0 : 1);
  record.month_wins = (record.month_wins || 0) + (won ? 1 : 0);
  record.month_losses = (record.month_losses || 0) + (won ? 0 : 1);
  record.week_gain = (record.week_gain || 0) + (after - before);
  record.week_games = (record.week_games || 0) + 1;
  record.week_trail = [...(record.week_trail || []), record.week_gain].slice(-24);
  record.trail = [...record.trail, after].slice(-TRAIL);
  record.recent = `${record.recent || ""}${won ? "W" : "L"}`.slice(-TRAIL);
  return { before, after, delta: after - before, vs: them, won, live };
}

export function rateClub(names, record, skill, won, date = new Date()) {
  const today = dayKey(date);
  if (record.club_day !== today) {
    record.club_day = today;
    record.club_today = 0;
  }
  if (record.club_today >= CLUB_DAILY) {
    return null;
  }
  record.club_today += 1;
  return rate(names, record, AI_RATING[clampInt(skill, 0, 2)], Boolean(won), false, date);
}

const pairs = new Map();

export function resetPairs() {
  pairs.clear();
}

export function rateLive(names, a, b, aWon, date = new Date()) {
  const today = dayKey(date);
  const ident = [a.name, b.name].map((n) => String(n).toLowerCase()).sort().join("|");
  const seen = pairs.get(ident);
  const count = seen?.day === today ? seen.count : 0;
  if (count >= PAIR_DAILY) {
    return null;
  }
  pairs.set(ident, { day: today, count: count + 1 });
  // Read both first, so the second player is not rated against a moved number.
  const ra = a.rating || START;
  const rb = b.rating || START;
  return {
    a: rate(names, a, rb, aWon, true, date),
    b: rate(names, b, ra, !aWon, true, date),
  };
}

// Two phones, one match. Returns true for a host win, false for a guest win,
// and null while it is unsettled or the two stories do not match.
export function settle(reports) {
  const host = reports?.host;
  const guest = reports?.guest;
  if (!host || !guest) {
    return null;
  }
  if (host.you !== guest.them || host.them !== guest.you || host.you === host.them) {
    return null;
  }
  return host.you > host.them;
}

export function cleanReport(msg) {
  const you = Number(msg?.you);
  const them = Number(msg?.them);
  if (!Number.isInteger(you) || !Number.isInteger(them) || you < 0 || them < 0 || you > 200 || them > 200 || you === them) {
    return null;
  }
  return { you, them };
}

function rowOf(record, place, prize) {
  const moved = record.snap_place ? record.snap_place - place : 0;
  return {
    name: record.name,
    rating: record.games > 0 ? record.rating : START,
    games: record.games || 0,
    gain: record.week_gain || 0,
    trail: record.week_trail || [],
    bowl: record.bowl || "",
    place,
    moved,
    prize,
  };
}

export function weekTable(names, record, date = new Date()) {
  const key = weekKey(date);
  if (!record || record.week !== key || !record.group) {
    return [];
  }
  const rows = groupOf([...names.values()], key, record.group);
  const paid = prizePlaces(rows.length);
  return rows.map((r, i) => rowOf(r, i + 1, i < paid ? PRIZES[i] : 0));
}

export function leagueBoard(names, record, friends = [], date = new Date()) {
  rollLeague(names, date);
  const key = weekKey(date);
  const week = weekTable(names, record, date);
  const rated = [...names.values()]
    .filter((r) => r?.name && r.games > 0)
    .sort((a, b) => b.rating - a.rating || (b.wins || 0) - (a.wins || 0) || String(a.name).localeCompare(String(b.name)));
  const lifetime = (r, i) => ({ ...rowOf(r, i + 1, 0), trail: r.trail || [], moved: 0 });
  const all = rated.slice(0, 50).map(lifetime);
  const at = record ? rated.indexOf(record) : -1;
  const wanted = new Set(
    (Array.isArray(friends) ? friends : [])
      .slice(0, 16)
      .map((n) => String(n || "").trim().toLowerCase())
      .filter(Boolean),
  );
  const mates = [...names.values()]
    .filter((r) => r?.name && (r === record || wanted.has(r.name.toLowerCase())))
    .map((r) => (r.week === key ? r : { ...r, week_gain: 0, week_games: 0, week_trail: [], snap_place: 0 }))
    .sort(byGain)
    .map((r, i) => ({ ...rowOf(r, i + 1, 0), moved: 0 }));
  return {
    left: weekLeftSeconds(date),
    size: GROUP_SIZE,
    prizes: PRIZES,
    paid: prizePlaces(week.length),
    week,
    all,
    friends: mates,
    you: record ? { name: record.name, all_place: at + 1, all_size: rated.length } : null,
  };
}

export function leagueStanding(names, record, date = new Date()) {
  const table = weekTable(names, record, date);
  const mine = table.find((r) => r.name === record.name);
  return {
    ...viewStanding(record),
    trail: record.trail || [],
    recent: record.recent || "",
    week_gain: mine ? record.week_gain : 0,
    week_place: mine ? mine.place : 0,
    week_size: table.length,
    week_left: weekLeftSeconds(date),
    prize: record.prize || null,
  };
}

export function claimPrize(record, week) {
  if (!record?.prize || record.prize.week !== String(week || "")) {
    return false;
  }
  record.prize = null;
  return true;
}
