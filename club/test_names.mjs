import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import assert from "node:assert/strict";
import { WebSocket } from "ws";

import { createClub } from "./server.mjs";

const TINY_PNG = Buffer.from(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==",
  "base64",
);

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

test("a device can claim a unique name and keep it after reconnect", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-names-"));
  const club = createClub({
    namesFile: path.join(dir, "club-names.json"),
    facesDir: path.join(dir, "faces"),
    uploadToken: "test-token",
  });
  const port = await listen(club);
  try {
    const first = openSocket(port);
    await first.ready;
    first.send({ type: "hello", name: "Scott", device: "phone-a" });
    const ok = await first.next("hello_ok");
    assert.equal(ok.name, "Scott");
    first.ws.close();
    await new Promise((resolve) => first.ws.once("close", resolve));

    const rival = openSocket(port);
    await rival.ready;
    rival.send({ type: "check_name", name: "Scott", device: "phone-b" });
    const taken = await rival.next("name_taken");
    assert.equal(taken.name, "Scott");
    rival.send({ type: "hello", name: "Scott", device: "phone-b" });
    const blocked = await rival.next("name_taken");
    assert.equal(blocked.name, "Scott");
    rival.ws.close();

    const again = openSocket(port);
    await again.ready;
    again.send({ type: "hello", name: "Scott", device: "phone-a" });
    const reclaim = await again.next("hello_ok");
    assert.equal(reclaim.name, "Scott");
    again.send({ type: "find", name: "Sco" });
    const found = await again.next("found");
    assert.equal(found.name, "Scott");
    assert.equal(found.online, true);
    again.ws.close();
  } finally {
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("offline names stay searchable and photos can be hidden from admin", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-faces-"));
  const club = createClub({
    namesFile: path.join(dir, "club-names.json"),
    facesDir: path.join(dir, "faces"),
    uploadToken: "test-token",
  });
  const port = await listen(club);
  try {
    const host = openSocket(port);
    await host.ready;
    host.send({ type: "hello", name: "Marlow", device: "phone-a" });
    await host.next("hello_ok");
    host.send({ type: "face", png: TINY_PNG.toString("base64") });
    const face = await host.next("face_ok");
    assert.equal(face.name, "Marlow");
    host.ws.close();
    await new Promise((resolve) => host.ws.once("close", resolve));

    const guest = openSocket(port);
    await guest.ready;
    guest.send({ type: "find", name: "Marlow" });
    const found = await guest.next("found");
    assert.equal(found.name, "Marlow");
    assert.equal(found.online, false);
    assert.equal(found.photo, true);
    const png = await fetch(`http://127.0.0.1:${port}/faces/marlow.png`);
    assert.equal(png.status, 200);
    guest.ws.close();

    const hidden = await fetch(`http://127.0.0.1:${port}/admin/club/hide`, {
      method: "POST",
      headers: { authorization: "Bearer test-token", "content-type": "application/json" },
      body: JSON.stringify({ name: "Marlow" }),
    });
    assert.equal(hidden.status, 200, await hidden.text());
    const after = await fetch(`http://127.0.0.1:${port}/faces/marlow.png`);
    assert.equal(after.status, 404);
    const list = await fetch(`http://127.0.0.1:${port}/admin/club?format=json`, {
      headers: { authorization: "Bearer test-token", accept: "application/json" },
    });
    assert.equal(list.status, 200);
    const body = await list.json();
    assert.equal(body.players[0].flagged, true);
  } finally {
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("renaming frees the old nickname and an invite waits for the other player", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-invite-"));
  const club = createClub({
    namesFile: path.join(dir, "club-names.json"),
    facesDir: path.join(dir, "faces"),
    uploadToken: "test-token",
  });
  const port = await listen(club);
  try {
    const host = openSocket(port);
    await host.ready;
    host.send({ type: "hello", name: "Scott", device: "phone-a" });
    await host.next("hello_ok");
    host.send({ type: "hello", name: "Skip", device: "phone-a" });
    const renamed = await host.next("hello_ok");
    assert.equal(renamed.name, "Skip");
    host.send({ type: "check_name", name: "Scott", device: "phone-b" });
    const free = await host.next("name_free");
    assert.equal(free.name, "Scott");

    const guest = openSocket(port);
    await guest.ready;
    guest.send({ type: "hello", name: "Marlow", device: "phone-b" });
    await guest.next("hello_ok");
    guest.ws.close();
    await new Promise((resolve) => guest.ws.once("close", resolve));

    host.send({ type: "invite", to: "Marlow" });
    const sent = await host.next("invite_sent");
    assert.equal(sent.to, "Marlow");
    assert.ok(sent.code);

    const back = openSocket(port);
    await back.ready;
    back.send({ type: "hello", name: "Marlow", device: "phone-b" });
    await back.next("hello_ok");
    const invite = await back.next("invite");
    assert.equal(invite.from, "Skip");
    assert.equal(invite.code, sent.code);
    back.send({ type: "join", code: sent.code, name: "Marlow" });
    const guestMatch = await back.next("matched");
    const hostMatch = await host.next("matched");
    assert.equal(guestMatch.peer, "Skip");
    assert.equal(hostMatch.peer, "Marlow");
    host.ws.close();
    back.ws.close();
  } finally {
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
