import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import assert from "node:assert/strict";
import { WebSocket } from "ws";

import { createClub } from "./server.mjs";
import { START, adoptCard, applyRating, delta, monthKey, rollMonth } from "./rating.mjs";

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
  let wake = () => {};
  ws.on("message", (raw) => {
    inbox.push(JSON.parse(String(raw)));
    wake();
  });
  const ready = new Promise((resolve, reject) => {
    ws.once("open", resolve);
    ws.once("error", reject);
  });
  async function next(type, timeoutMs = 1500) {
    const start = Date.now();
    while (Date.now() - start < timeoutMs) {
      const hit = inbox.find((msg) => !type || msg.type === type);
      if (hit) {
        inbox.splice(inbox.indexOf(hit), 1);
        return hit;
      }
      await new Promise((resolve) => {
        wake = resolve;
        setTimeout(resolve, 40);
      });
    }
    throw new Error(`timed out waiting for ${type || "message"}`);
  }
  return { ws, ready, next, send: (msg) => ws.send(JSON.stringify(msg)) };
}

test("an even live game moves 16 points from the base", () => {
  assert.equal(delta(START, START, true, true), 16);
  assert.equal(delta(START, START, false, true), -16);
  assert.equal(applyRating(START, START, true, false), 1008);
});

test("a new player stays on the base until they have a rated game", () => {
  const record = { name: "Ada" };
  adoptCard(record, { games: 0, rating: 1400, wins: 0, losses: 0, month: monthKey() });
  assert.equal(record.rating, START);
  assert.equal(record.rated, true);
});

test("a rating earned before the club kept score comes across once, up to a ceiling", () => {
  const fair = { name: "Ada" };
  adoptCard(fair, { games: 5, rating: 1048, wins: 4, losses: 1 });
  assert.equal(fair.rating, 1048);
  adoptCard(fair, { games: 90, rating: 2900, wins: 90, losses: 0 });
  assert.equal(fair.rating, 1048);
  assert.equal(fair.games, 5);
  const cheat = { name: "Mal" };
  adoptCard(cheat, { games: 50, rating: 3900, wins: 50, losses: 0 });
  assert.equal(cheat.rating, 1299);
});

test("a new month clears wins and keeps the rating", () => {
  const record = {
    name: "Ada",
    rated: true,
    rating: 1100,
    games: 4,
    wins: 3,
    losses: 1,
    month: "2026-11",
    month_wins: 3,
    month_losses: 1,
    month_games: 4,
  };
  rollMonth(record, new Date("2026-12-16T12:00:00Z"));
  assert.equal(record.rating, 1100);
  assert.equal(record.wins, 3);
  assert.equal(record.month, "2026-12");
  assert.equal(record.month_wins, 0);
  assert.equal(record.month_games, 0);
});

test("the board lists a new player at 1000 and ranks the month by wins", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-rating-"));
  const club = createClub({ namesFile: path.join(dir, "club-names.json") });
  const port = await listen(club);
  let fresh;
  let played;
  try {
    fresh = openSocket(port);
    await fresh.ready;
    fresh.send({ type: "hello", name: "Ada", device: "phone-a", card: { games: 0, rating: 1500, wins: 0, losses: 0 } });
    const hello = await fresh.next("hello_ok");
    assert.equal(hello.standing.rating, START);
    assert.equal(hello.standing.games, 0);

    played = openSocket(port);
    await played.ready;
    played.send({
      type: "hello",
      name: "Bea",
      device: "phone-b",
      card: {
        games: 2,
        rating: 1040,
        wins: 2,
        losses: 0,
        month: monthKey(),
        month_wins: 2,
        month_losses: 0,
        month_games: 2,
      },
    });
    await played.next("hello_ok");

    fresh.send({ type: "board" });
    const board = await fresh.next("board");
    const ada = board.rating.find((row) => row.name === "Ada");
    const bea = board.rating.find((row) => row.name === "Bea");
    assert.ok(ada);
    assert.equal(ada.rating, START);
    assert.equal(board.rating[0].name, "Bea");
    assert.equal(bea.wins, 2);

    fresh.send({
      type: "post_card",
      card: {
        games: 0,
        rating: 900,
        wins: 9,
        losses: 0,
        month: monthKey(),
        month_wins: 9,
        month_games: 9,
        month_losses: 0,
      },
    });
    const kept = await fresh.next("standing");
    assert.equal(kept.standing.rating, START);
    assert.equal(kept.standing.wins, 0);

    played.send({ type: "search", name: "Bea" });
    await played.next("searching");
    fresh.send({ type: "search", name: "Ada" });
    const matched = await fresh.next("matched");
    assert.equal(matched.peer, "Bea");
    assert.equal(matched.peer_rating, 1040);
    assert.equal(matched.peer_games, 2);
  } finally {
    fresh?.ws?.close();
    played?.ws?.close();
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
