import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { WebSocket } from "ws";

import {
  CUP_PRIZES, answerDare, blankEvents, claimGift, cupSeed, cupStage, dayNumber, enterCup, eventsView,
  loadEvents, makeDare, postCup, postScore, renamePlayer, tick,
} from "./events.mjs";
import { createClub } from "./server.mjs";

const who = (name) => ({ key: name.toLowerCase(), name, bowl: "" });
const at = (text) => new Date(`${text}Z`);

test("a daily score counts once, on its own day, and inside what the game can score", () => {
  const store = blankEvents();
  const now = at("2027-01-04T10:00:00");
  const day = dayNumber(now);
  assert.equal(postScore(store, who("Sable"), { game: "range", day, score: 900 }, now), "");
  assert.equal(postScore(store, who("Sable"), { game: "range", day, score: 9000 }, now), "already");
  assert.equal(postScore(store, who("Quinn"), { game: "range", day: day - 1, score: 900 }, now), "day_over");
  assert.equal(postScore(store, who("Quinn"), { game: "range", day, score: 9e9 }, now), "bad_score");
  assert.equal(postScore(store, who("Quinn"), { game: "chess", day, score: 1 }, now), "bad_game");
  assert.equal(postScore(store, who("constructor"), { game: "range", day, score: 10 }, now), "");
  assert.equal(eventsView(store, "sable", now).range.you.score, 900);
});

test("fewest strokes leads Crazy Bowls, and the weekly Pins keeps your best", () => {
  const store = blankEvents();
  const now = at("2027-01-04T10:00:00");
  const day = dayNumber(now);
  postScore(store, who("Sable"), { game: "crazy", day, score: 9 }, now);
  postScore(store, who("Quinn"), { game: "crazy", day, score: 7 }, now);
  assert.equal(eventsView(store, "quinn", now).crazy.you.place, 1);
  for (const score of [120, 300, 200]) {
    postScore(store, who("Sable"), { game: "pins", score }, now);
  }
  assert.equal(eventsView(store, "sable", now).pins.you.score, 300);
});

test("a finished board pays the top, once, and survives a restart", () => {
  let store = blankEvents();
  const now = at("2027-01-04T10:00:00");
  ["A1", "B2", "C3", "D4"].forEach((n, i) => postScore(store, who(n), { game: "range", day: dayNumber(now), score: 1000 - i }, now));
  store = loadEvents(JSON.parse(JSON.stringify(store)));
  const next = at("2027-01-05T00:00:01");
  assert.equal(tick(store, next), true);
  tick(store, next);
  assert.deepEqual(store.gifts.a1.map((g) => g.gold), [10]);
  assert.deepEqual(store.gifts.b2.map((g) => g.gold), [6]);
  assert.equal(store.gifts.c3, undefined);
  assert.equal(claimGift(store, "a1", store.gifts.a1[0].id), true);
  assert.equal(store.gifts.a1, undefined);
  assert.equal(eventsView(store, "a1", next).range.count, 0);
});

test("a dare: one answer each, not your own, and it runs out", () => {
  const store = blankEvents();
  const now = at("2027-01-04T10:00:00");
  makeDare(store, who("Sable"), { game: "range", seed: 77, score: 500, to: "quinn" }, "DAAAA", now);
  assert.equal(answerDare(store, who("Sable"), { code: "DAAAA", score: 1 }, now).error, "own_dare");
  assert.equal(answerDare(store, who("Quinn"), { code: "daaaa", score: 500 }, now).won, false);
  assert.equal(answerDare(store, who("Quinn"), { code: "DAAAA", score: 900 }, now).error, "already");
  assert.equal(answerDare(store, who("Owen"), { code: "DAAAA", score: 501 }, now).won, true);
  assert.equal(eventsView(store, "quinn", now).dares[0].mine, 500);
  assert.equal(makeDare(store, who("Sable"), { game: "crazy", score: 5 }, "DBBBB", now), null);
  tick(store, at("2027-01-12T10:00:01"));
  assert.equal(Object.keys(store.dares).length, 0);
});

test("a whole weekend cup", () => {
  const store = blankEvents();
  const monday = at("2027-01-04T10:00:00");
  const sat = at("2027-01-09T09:00:00");
  const sunday = at("2027-01-10T09:00:00");
  const late = at("2027-01-10T20:00:00");
  const after = at("2027-01-11T00:01:00");
  assert.deepEqual([monday, sat, sunday, late].map(cupStage), [-1, 0, 1, 2]);
  tick(store, monday);
  for (const n of ["Sable", "Quinn", "Owen"]) {
    assert.equal(enterCup(store, who(n), monday), "");
  }
  tick(store, sat);
  assert.equal(enterCup(store, who("Late"), sat), "closed");
  assert.equal(store.cup.draws.length, 1);
  let view = eventsView(store, "sable", sat).cup;
  assert.equal(view.pairs.length, 4);
  assert.equal(view.pairs.flatMap((p) => [p.a, p.b]).filter((s) => s.house).length, 5);
  const seed = (r) => cupSeed(store.cup.week, 0, r);
  assert.equal(view.seed, seed(0));
  assert.equal(postCup(store, who("Sable"), { seed: 5, score: 9000 }, sat), "round_over");
  for (const [n, score] of [["Sable", 9000], ["Quinn", 8000]]) {
    assert.equal(postCup(store, who(n), { seed: seed(0), score }, sat), "");
  }
  assert.equal(postCup(store, who("Sable"), { seed: seed(0), score: 9999 }, sat), "already");
  // Nobody sees a score until the round shuts.
  assert.equal(JSON.stringify(eventsView(store, "owen", sat).cup.pairs).includes("9000"), false);
  tick(store, sunday);
  assert.equal(eventsView(store, "owen", sunday).cup.alive, false);
  assert.equal(postCup(store, who("Owen"), { seed: seed(1), score: 9000 }, sunday), "not_in");
  // These two drew each other in the semi final.
  for (const [n, score] of [["Sable", 9000], ["Quinn", 8500]]) {
    assert.equal(postCup(store, who(n), { seed: seed(1), score }, sunday), "");
  }
  // A restart in the middle changes nothing.
  Object.assign(store, loadEvents(JSON.parse(JSON.stringify(store))));
  tick(store, late);
  const final = store.cup.draws[0].rounds[2];
  assert.ok(final.includes("sable") && !final.includes("quinn"));
  postCup(store, who("Sable"), { seed: seed(2), score: 9000 }, late);
  tick(store, after);
  assert.deepEqual(store.cup.last, ["Sable"]);
  assert.equal(store.gifts.sable.at(-1).gold, CUP_PRIZES.champion);
  assert.equal(store.gifts.quinn.at(-1).gold, CUP_PRIZES.semi);
  assert.equal(store.cup.week, "2027-01-11");
});

test("nine people make two draws, and nobody is ever a house bowler", () => {
  const store = blankEvents();
  tick(store, at("2027-01-04T10:00:00"));
  for (let i = 0; i < 9; i += 1) {
    enterCup(store, who(`P${i}`), at("2027-01-04T10:00:00"));
  }
  tick(store, at("2027-01-11T10:00:00"));
  assert.deepEqual(store.cup.last, []);
  assert.equal(Object.keys(store.gifts).length, 0);
});

test("a new name keeps the scores, the dares and the prizes", () => {
  const store = blankEvents();
  const now = at("2027-01-04T10:00:00");
  tick(store, now);
  enterCup(store, who("Sable"), now);
  postScore(store, who("Sable"), { game: "pins", score: 300 }, now);
  makeDare(store, who("Sable"), { game: "pins", score: 300 }, "DAAAA", now);
  renamePlayer(store, "sable", "raven", "Raven");
  const view = eventsView(store, "raven", now);
  assert.equal(view.pins.you.name, "Raven");
  assert.equal(view.dares[0].yours, true);
  assert.equal(view.cup.entered, true);
});

test("over the wire: post, dare a friend, and be told when it is beaten", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-events-"));
  const club = createClub({ otaDir: dir, uploadToken: "x" });
  const port = await new Promise((ok) => club.server.listen(0, "127.0.0.1", () => ok(club.server.address().port)));
  const join = async (name) => {
    const ws = new WebSocket(`ws://127.0.0.1:${port}/ws`);
    const seen = [];
    ws.on("message", (raw) => seen.push(JSON.parse(String(raw))));
    await new Promise((ok) => ws.on("open", ok));
    const wait = async (type, pass = () => true) => {
      for (let i = 0; i < 200; i += 1) {
        const n = seen.findIndex((m) => m.type === type && pass(m));
        if (n >= 0) {
          return seen.splice(n, 1)[0];
        }
        await new Promise((ok) => setTimeout(ok, 10));
      }
      throw new Error(`no ${type} for ${name}`);
    };
    const tell = (msg) => ws.send(JSON.stringify(msg));
    return { ws, wait, tell };
  };
  try {
    const nobody = await join("Nobody");
    nobody.tell({ type: "events" });
    assert.equal((await nobody.wait("error")).error, "no_hello");
    nobody.ws.close();
    const a = await join("Sable");
    const b = await join("Quinn");
    a.tell({ type: "hello", name: "Sable", device: "d1" });
    b.tell({ type: "hello", name: "Quinn", device: "d2" });
    await a.wait("hello_ok");
    await b.wait("hello_ok");
    a.tell({ type: "event_score", game: "range", day: dayNumber(), score: 1200 });
    assert.equal((await a.wait("events")).range.you.score, 1200);
    a.tell({ type: "event_score", game: "range", day: dayNumber(), score: 1300 });
    assert.equal((await a.wait("event_refused")).error, "already");
    a.tell({ type: "dare_make", game: "range", seed: 99, score: 450, to: "quinn" });
    const made = await a.wait("dare_made");
    assert.equal(made.to, "Quinn");
    assert.equal((await b.wait("dare_for_you")).dare.seed, 99);
    b.tell({ type: "dare_score", code: made.dare.code, score: 600 });
    assert.equal((await b.wait("dare_done")).won, true);
    const told = await a.wait("dare_answered");
    assert.equal(told.who, "Quinn");
    assert.equal(told.won, true);
    const saved = JSON.parse(fs.readFileSync(path.join(dir, "club-names.json"), "utf8"));
    assert.equal(saved.events.dares[made.dare.code].score, 450);
    a.ws.close();
    b.ws.close();
  } finally {
    await new Promise((ok) => club.wss.close(ok));
    await new Promise((ok) => club.server.close(ok));
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
