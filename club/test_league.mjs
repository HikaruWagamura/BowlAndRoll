import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import assert from "node:assert/strict";
import { WebSocket } from "ws";

import { createClub } from "./server.mjs";
import {
  CLUB_CEILING,
  CLUB_DAILY,
  PAIR_DAILY,
  claimPrize,
  leagueBoard,
  prizePlaces,
  rate,
  rateClub,
  rateLive,
  resetPairs,
  rollLeague,
  settle,
  weekKey,
  weekLeftSeconds,
} from "./league.mjs";

const WED = new Date("2026-12-30T12:00:00Z");
const NEXT = new Date("2027-01-04T00:00:01Z");

function people(...list) {
  return new Map(list.map((name) => [name.toLowerCase(), { name, rated: true, rating: 1000, games: 0 }]));
}

function listen(club) {
  return new Promise((resolve) => {
    club.server.listen(0, "127.0.0.1", () => resolve(club.server.address().port));
  });
}

async function stop(club) {
  await new Promise((resolve) => club.wss.close(resolve));
  await new Promise((resolve) => club.server.close(resolve));
}

function openSocket(port) {
  const ws = new WebSocket(`ws://127.0.0.1:${port}/ws`);
  const inbox = [];
  const ready = new Promise((resolve, reject) => {
    ws.once("open", resolve);
    ws.once("error", reject);
  });
  ws.on("message", (raw) => inbox.push(JSON.parse(String(raw))));
  async function next(type, timeoutMs = 1500) {
    const start = Date.now();
    while (Date.now() - start < timeoutMs) {
      const at = inbox.findIndex((msg) => msg.type === type);
      if (at >= 0) {
        return inbox.splice(at, 1)[0];
      }
      await new Promise((resolve) => setTimeout(resolve, 15));
    }
    throw new Error(`timed out waiting for ${type}`);
  }
  return { ws, ready, next, inbox, send: (msg) => ws.send(JSON.stringify(msg)) };
}

async function table(run) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-league-"));
  const file = path.join(dir, "club-names.json");
  const club = createClub({ namesFile: file });
  const port = await listen(club);
  const socks = [];
  try {
    for (const name of ["Ada", "Bea"]) {
      const s = openSocket(port);
      await s.ready;
      s.send({ type: "hello", name, device: `phone-${name}`, card: { games: 0, bowl: "teal" } });
      await s.next("hello_ok");
      socks.push(s);
    }
    socks[0].send({ type: "search", name: "Ada" });
    await socks[0].next("searching");
    socks[1].send({ type: "search", name: "Bea" });
    await socks[0].next("matched");
    await socks[1].next("matched");
    await run(socks[0], socks[1], file, port, socks);
  } finally {
    socks.forEach((s) => s.ws.close());
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

test("a week starts on Monday", () => {
  assert.equal(weekKey(WED), "2026-12-28");
  assert.equal(weekKey(new Date("2027-01-03T23:59:59Z")), "2026-12-28");
  assert.equal(weekKey(NEXT), "2027-01-04");
  assert.equal(weekLeftSeconds(WED), 4.5 * 24 * 3600);
});

test("the league orders by rating gained, and a win moves both players evenly", () => {
  resetPairs();
  const names = people("Ada", "Bea");
  const out = rateLive(names, names.get("ada"), names.get("bea"), true, WED);
  assert.equal(out.a.delta, 16);
  assert.equal(out.b.delta, -16);
  const board = leagueBoard(names, names.get("bea"), [], WED);
  assert.deepEqual(board.week.map((r) => [r.name, r.place, r.gain]), [["Ada", 1, 16], ["Bea", 2, -16]]);
  assert.equal(board.all[0].name, "Ada");
  assert.equal(board.you.all_place, 2);
});

test("prizes need company, go to the winners once, and wait to be claimed", () => {
  resetPairs();
  const names = people("Ada", "Bea");
  rateLive(names, names.get("ada"), names.get("bea"), true, WED);
  assert.equal(prizePlaces(1), 0);
  assert.equal(prizePlaces(2), 1);
  assert.equal(prizePlaces(20), 5);
  assert.equal(rollLeague(names, NEXT), true);
  assert.equal(rollLeague(names, NEXT), false);
  assert.deepEqual(names.get("ada").prize, { week: "2026-12-28", place: 1, gold: 50 });
  assert.equal(names.get("bea").prize, undefined);
  assert.equal(names.get("ada").week_gain, 0);
  assert.equal(names.get("ada").rating, 1016);
  assert.equal(claimPrize(names.get("ada"), "2026-12-28"), true);
  assert.equal(claimPrize(names.get("ada"), "2026-12-28"), false);
});

test("a player alone in the week wins nothing", () => {
  const names = people("Ada");
  rate(names, names.get("ada"), 1000, true, true, WED);
  rollLeague(names, NEXT);
  assert.equal(names.get("ada").prize, undefined);
});

test("tables hold twenty", () => {
  const list = Array.from({ length: 25 }, (_, i) => `P${i}`);
  const names = people(...list);
  for (const record of names.values()) {
    rate(names, record, 1000, true, true, WED);
  }
  const sizes = {};
  for (const r of names.values()) {
    sizes[r.group] = (sizes[r.group] || 0) + 1;
  }
  assert.deepEqual(Object.values(sizes).sort((a, b) => b - a), [20, 5]);
});

test("club games stop at a ceiling and a daily count", () => {
  const names = people("Ada");
  const ada = names.get("ada");
  ada.rating = CLUB_CEILING - 2;
  ada.games = 9;
  let t = WED.getTime();
  assert.ok(rateClub(names, ada, 2, true, new Date(t)));
  assert.equal(ada.rating, CLUB_CEILING);
  let counted = 1;
  for (let i = 0; i < 30; i += 1) {
    t += 120000;
    counted += rateClub(names, ada, 2, true, new Date(t)) ? 1 : 0;
  }
  assert.equal(counted, CLUB_DAILY);
  assert.equal(ada.rating, CLUB_CEILING);
  ada.rating = 1500;
  rateClub(names, ada, 0, true, new Date(t + 26 * 3600 * 1000));
  assert.equal(ada.rating, 1500);
});

test("the same two players cannot trade wins all day", () => {
  resetPairs();
  const names = people("Ada", "Bea");
  let counted = 0;
  for (let i = 0; i < 12; i += 1) {
    counted += rateLive(names, names.get("ada"), names.get("bea"), true, WED) ? 1 : 0;
  }
  assert.equal(counted, PAIR_DAILY);
});

test("a result needs both phones to tell the same story", () => {
  assert.equal(settle({ host: { you: 7, them: 3 } }), null);
  assert.equal(settle({ host: { you: 7, them: 3 }, guest: { you: 3, them: 7 } }), true);
  assert.equal(settle({ host: { you: 2, them: 7 }, guest: { you: 7, them: 2 } }), false);
  assert.equal(settle({ host: { you: 7, them: 3 }, guest: { you: 7, them: 3 } }), null);
});

test("an agreed live match rates both players and survives a restart", async () => {
  await table(async (ada, bea, file, port) => {
    ada.send({ type: "match_result", you: 7, them: 4 });
    bea.send({ type: "match_result", you: 4, them: 7 });
    const won = await ada.next("rated");
    const lost = await bea.next("rated");
    assert.equal(won.delta, 16);
    assert.equal(won.standing.rating, 1016);
    assert.equal(won.standing.week_place, 1);
    assert.equal(lost.standing.rating, 984);
    ada.send({ type: "board", friends: ["bea"] });
    const board = await ada.next("board");
    assert.equal(board.league.week[0].name, "Ada");
    assert.equal(board.league.week[0].bowl, "teal");
    assert.equal(board.league.friends.length, 2);
    const saved = JSON.parse(fs.readFileSync(file, "utf8")).players;
    assert.equal(saved.ada.week_gain, 16);
    assert.equal(saved.ada.rating, 1016);
    // Saying it again changes nothing.
    ada.send({ type: "match_result", you: 7, them: 4 });
    ada.send({ type: "post_card", card: { games: 500, rating: 3000, wins: 500 } });
    assert.equal((await ada.next("standing")).standing.rating, 1016);
  });
});

test("two different stories rate nobody", async () => {
  await table(async (ada, bea) => {
    ada.send({ type: "match_result", you: 7, them: 4 });
    bea.send({ type: "match_result", you: 7, them: 4 });
    ada.send({ type: "post_card", card: {} });
    assert.equal((await ada.next("standing")).standing.rating, 1000);
    assert.equal(ada.inbox.some((m) => m.type === "rated"), false);
  });
});

test("walking out of a real match loses it, leaving before it starts does not", async () => {
  await table(async (ada, bea) => {
    bea.send({ type: "leave" });
    await ada.next("peer_left");
    assert.equal(ada.inbox.some((m) => m.type === "rated"), false);
  });
  await table(async (ada, bea) => {
    for (let i = 0; i < 3; i += 1) {
      ada.send({ type: "relay", payload: { kind: "shot" } });
      bea.send({ type: "relay", payload: { kind: "shot" } });
    }
    await ada.next("relay");
    await new Promise((resolve) => setTimeout(resolve, 60));
    bea.ws.close();
    assert.equal((await ada.next("rated")).delta, 16);
  });
});

test("an older phone that never reports still lets the match count", async () => {
  await table(async (ada, bea) => {
    ada.send({ type: "match_result", you: 3, them: 7 });
    await new Promise((resolve) => setTimeout(resolve, 60));
    bea.send({ type: "leave" });
    assert.equal((await ada.next("rated")).delta, -16);
  });
});

test("a new name keeps the rating", async () => {
  await table(async (ada, bea) => {
    ada.send({ type: "match_result", you: 7, them: 4 });
    bea.send({ type: "match_result", you: 4, them: 7 });
    await ada.next("rated");
    ada.send({ type: "hello", name: "Adele", device: "phone-Ada", card: {} });
    const hello = await ada.next("hello_ok");
    assert.equal(hello.standing.rating, 1016);
    assert.equal(hello.standing.week_place, 1);
  });
});

test("a friend table keeps the host's rules and seats only two", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-seat-"));
  const club = createClub({ otaDir: dir });
  const port = await listen(club);
  const socks = [];
  try {
    for (const name of ["Ada", "Bram", "Cleo"]) {
      const sock = openSocket(port);
      socks.push(sock);
      await sock.ready;
      sock.send({ type: "hello", name, device: `dev-${name}` });
      await sock.next("hello_ok");
    }
    const [ada, bram, cleo] = socks;
    ada.send({ type: "host", code: "RINK7", name: "Ada", options: { ends: 4, points: 0, race: 1, ditch: false } });
    await ada.next("hosted");
    bram.send({ type: "join", code: "RINK7", name: "Bram" });
    const seated = await bram.next("matched");
    assert.equal(seated.options.ends, 4);
    assert.equal(seated.options.ditch, false);
    assert.equal((await ada.next("matched")).peer, "Bram");

    cleo.send({ type: "join", code: "RINK7", name: "Cleo" });
    assert.equal((await cleo.next("error")).error, "table_full");
    ada.send({ type: "relay", payload: { kind: "skip" } });
    assert.equal((await bram.next("relay")).payload.kind, "skip");

    bram.send({ type: "leave" });
    await ada.next("peer_left");
    cleo.send({ type: "join", code: "RINK7", name: "Cleo" });
    assert.equal((await cleo.next("matched")).options.ends, 4);
  } finally {
    for (const sock of socks) {
      sock.ws.close();
    }
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("a ranked match is first to 5 once both phones know it", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-race-"));
  const club = createClub({ otaDir: dir });
  const port = await listen(club);
  const socks = [];
  try {
    for (const name of ["Dot", "Eve", "Fay", "Gus"]) {
      const sock = openSocket(port);
      socks.push(sock);
      await sock.ready;
      sock.send({ type: "hello", name, device: `dev-${name}` });
      await sock.next("hello_ok");
    }
    const [dot, eve, fay, gus] = socks;
    dot.send({ type: "search", name: "Dot", points: 5 });
    await dot.next("searching");
    eve.send({ type: "search", name: "Eve", points: 5 });
    assert.equal((await eve.next("matched")).options.points, 5);
    assert.equal((await dot.next("matched")).options.points, 5);
    fay.send({ type: "search", name: "Fay" });
    await fay.next("searching");
    gus.send({ type: "search", name: "Gus", points: 5 });
    assert.equal((await gus.next("matched")).options.points, 7);
  } finally {
    for (const sock of socks) {
      sock.ws.close();
    }
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
