// Elo and the online month. Matches scripts/club_rating.gd.
// A new player with no rated games is always the base rating.
// The month is the online season: wins reset, the rating stays.

export const START = 1000;
export const FLOOR = 100;
export const LIVE_K = 32;
export const CLUB_K = 16;

const MONTHS = [
  "JANUARY",
  "FEBRUARY",
  "MARCH",
  "APRIL",
  "MAY",
  "JUNE",
  "JULY",
  "AUGUST",
  "SEPTEMBER",
  "OCTOBER",
  "NOVEMBER",
  "DECEMBER",
];

export function monthKey(date = new Date()) {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, "0");
  return `${y}-${m}`;
}

export function monthTitle(key = monthKey()) {
  const [year, month] = String(key || "").split("-");
  const index = Number(month) - 1;
  const name = MONTHS[index] || month || "MONTH";
  return `${name} ${year || ""}`.trim();
}

export function clampInt(value, min, max) {
  const n = Math.round(Number(value));
  if (!Number.isFinite(n)) {
    return min;
  }
  return Math.min(max, Math.max(min, n));
}

export function expected(you, them) {
  return 1 / (1 + 10 ** ((them - you) / 400));
}

export function delta(you, them, won, live) {
  const k = live ? LIVE_K : CLUB_K;
  const score = won ? 1 : 0;
  return Math.round(k * (score - expected(you, them)));
}

export function applyRating(you, them, won, live) {
  return Math.max(FLOOR, you + delta(you, them, won, live));
}

export function rollMonth(record, date = new Date()) {
  const key = monthKey(date);
  if (record.month !== key) {
    record.month = key;
    record.month_wins = 0;
    record.month_losses = 0;
    record.month_games = 0;
  }
  return record;
}

// A phone that has never been rated here may bring the rating it already
// earned before the club kept score. That happens once, and it cannot open
// above SEED_CEILING. After that the club works the rating out itself and
// nothing a phone says about its own rating, wins, or games is believed.
export const SEED_CEILING = 1299;

export function adoptCard(record, card, date = new Date()) {
  rollMonth(record, date);
  for (const key of ["games", "wins", "losses", "month_wins", "month_losses", "month_games"]) {
    record[key] = clampInt(record[key], 0, 100000);
  }
  if (record.games <= 0) {
    record.rating = START;
  }
  if (record.rated || !card || typeof card !== "object") {
    record.rated = true;
    return record;
  }
  const games = clampInt(card.games, 0, 100000);
  record.games = games;
  record.wins = games <= 0 ? 0 : clampInt(card.wins, 0, 100000);
  record.losses = games <= 0 ? 0 : clampInt(card.losses, 0, 100000);
  record.rating = games <= 0 ? START : clampInt(card.rating, FLOOR, SEED_CEILING);
  record.rated = true;
  return record;
}

export function viewStanding(record) {
  rollMonth(record);
  const games = clampInt(record.games, 0, 100000);
  return {
    name: record.name,
    rating: games <= 0 ? START : clampInt(record.rating, FLOOR, 4000),
    games,
    wins: clampInt(record.wins, 0, 100000),
    losses: clampInt(record.losses, 0, 100000),
    month: record.month || monthKey(),
    month_wins: clampInt(record.month_wins, 0, 100000),
    month_losses: clampInt(record.month_losses, 0, 100000),
    month_games: clampInt(record.month_games, 0, 100000),
  };
}
