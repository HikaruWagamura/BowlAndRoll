import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test, { describe } from "node:test";
import assert from "node:assert/strict";
import WebSocket from "ws";

import { createClub } from "./server.mjs";
import {
  apnsInvalid,
  createPushService,
  decidePush,
  fcmInvalid,
  parseServiceAccount,
  signEs256,
  signRs256,
} from "./push.mjs";

function listen(club) {
  return new Promise((resolve) => {
    club.server.listen(0, "127.0.0.1", () => resolve(club.server.address().port));
  });
}

async function stop(club) {
  await new Promise((resolve) => club.wss.close(resolve));
  await new Promise((resolve) => club.server.close(resolve));
}

function connect(port) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(`ws://127.0.0.1:${port}/ws`);
    const inbox = [];
    const waiters = [];
    ws.on("message", (raw) => {
      const msg = JSON.parse(String(raw));
      const waiter = waiters.shift();
      if (waiter) {
        waiter(msg);
      } else {
        inbox.push(msg);
      }
    });
    ws.on("error", reject);
    ws.on("open", () => {
      resolve({
        ws,
        send(msg) {
          ws.send(JSON.stringify(msg));
        },
        next() {
          if (inbox.length) {
            return Promise.resolve(inbox.shift());
          }
          return new Promise((done) => waiters.push(done));
        },
      });
    });
  });
}

async function until(client, type) {
  for (;;) {
    const msg = await client.next();
    if (msg.type === type) {
      return msg;
    }
  }
}

test("service account parsing, FCM and APNs signatures, and invalid token replies", () => {
  const rsa = crypto.generateKeyPairSync("rsa", { modulusLength: 2048 });
  const account = {
    client_email: "push@bowl-roll.iam.gserviceaccount.com",
    private_key: rsa.privateKey.export({ type: "pkcs8", format: "pem" }),
    project_id: "bowl-roll",
  };
  const parsed = parseServiceAccount(Buffer.from(JSON.stringify(account)).toString("base64"));
  assert.equal(parsed.projectId, "bowl-roll");
  const token = signRs256({ alg: "RS256", typ: "JWT" }, { iss: account.client_email }, parsed.privateKey);
  const [head, body, sig] = token.split(".");
  assert.equal(JSON.parse(Buffer.from(head, "base64url").toString()).alg, "RS256");
  assert.equal(crypto.verify("RSA-SHA256", Buffer.from(`${head}.${body}`), rsa.publicKey, Buffer.from(sig, "base64url")), true);

  const ec = crypto.generateKeyPairSync("ec", { namedCurve: "prime256v1" });
  const pem = ec.privateKey.export({ type: "pkcs8", format: "pem" });
  const apns = signEs256({ alg: "ES256", kid: "KEYID12345" }, { iss: "TEAMID1234" }, pem);
  const [a, b, c] = apns.split(".");
  assert.equal(Buffer.from(c, "base64url").length, 64);
  assert.equal(
    crypto.verify("SHA256", Buffer.from(`${a}.${b}`), { key: ec.publicKey, dsaEncoding: "ieee-p1363" }, Buffer.from(c, "base64url")),
    true,
  );
  assert.equal(fcmInvalid(404, {}), true);
  assert.equal(fcmInvalid(400, { error: { status: "INVALID_ARGUMENT" } }), false);
  assert.equal(fcmInvalid(404, { error: { details: [{ errorCode: "UNREGISTERED" }] } }), true);
  assert.equal(apnsInvalid(410, {}), true);
  assert.equal(apnsInvalid(400, { reason: "BadDeviceToken" }), true);
  assert.equal(apnsInvalid(429, { reason: "TooManyRequests" }), false);
  assert.equal(parseServiceAccount(""), null);
});

test("foreground, same-match, disabled, and rate rules", () => {
  const record = {
    enabled: true,
    foreground: true,
    match: "LIVE1",
    tokens: [{ token: "a".repeat(20), platform: "android" }],
    hits: [],
    recent: {},
  };
  assert.equal(decidePush(record, "your_turn", "LIVE1", true, 1_000).reason, "in_match");
  assert.equal(decidePush(record, "your_turn", "LIVE1", true, 1_000).send, false);
  record.foreground = false;
  assert.equal(decidePush(record, "your_turn", "LIVE1", true, 1_000).send, true);
  record.recent.turn = undefined;
  record.recent["turn:LIVE1"] = 1_000;
  assert.equal(decidePush(record, "your_turn", "LIVE1", true, 5_000).reason, "rate");
  assert.equal(decidePush(record, "your_turn", "LIVE1", true, 20_000).send, true);
  record.foreground = true;
  record.match = "";
  assert.equal(decidePush(record, "invite", "IABCD", true, 30_000).reason, "foreground");
  record.foreground = false;
  assert.equal(decidePush(record, "invite", "IABCD", false, 30_000).send, true);
  record.enabled = false;
  assert.equal(decidePush(record, "invite", "IABCD", false, 40_000).reason, "disabled");
  record.enabled = true;
  record.tokens = [];
  assert.equal(decidePush(record, "match_finished", "LIVE1", false, 50_000).reason, "no_token");
  record.tokens = [{ token: "b".repeat(20), platform: "ios" }];
  record.hits = Array.from({ length: 8 }, () => 60_000);
  assert.equal(decidePush(record, "match_start", "LIVE2", false, 61_000).reason, "rate");
});

test("tokens survive a restart and a bad token is dropped", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-push-"));
  const file = path.join(dir, "push-tokens.json");
  const sent = [];
  let clock = 10_000;
  const first = createPushService({
    file,
    now: () => clock,
    sender: async (item) => {
      sent.push(item);
      if (item.token.startsWith("dead")) {
        return { ok: false, invalid: true };
      }
      return { ok: true };
    },
  });
  first.noteHello("ada", "Ada");
  assert.deepEqual(first.register("ada", "Ada", "short", "android", true), { ok: false, error: "bad_token" });
  assert.equal(first.register("ada", "Ada", `dead${"d".repeat(20)}`, "android", true).ok, true);
  first.noteHello("bea", "Bea");
  first.register("bea", "Bea", `ok${"e".repeat(20)}`, "ios", true);
  first.setPresence("ada", false);
  const gone = first.enqueue("ada", "invite", { code: "IAAAA", from: "Bea", online: false });
  assert.equal(gone.accepted, true);
  await gone.finished;
  assert.equal(first.canReach("ada"), false);
  const revived = createPushService({ file, now: () => clock, sender: async () => ({ ok: true }) });
  assert.equal(revived.canReach("bea"), true);
  assert.equal(revived.record("bea").tokens[0].platform, "ios");
  assert.equal(revived.canReach("ada"), false);
  fs.rmSync(dir, { recursive: true, force: true });
});

describe("club sockets", { concurrency: false }, () => {
test("club pushes invites, turns, and results, and stays quiet in the match", async () => {
  const sent = [];
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-push-club-"));
  const club = createClub({
    pushFile: path.join(dir, "push-tokens.json"),
    sender: async (item) => {
      sent.push(item);
      return { ok: true };
    },
  });
  const port = await listen(club);
  const ada = await connect(port);
  const bea = await connect(port);
  try {
    ada.send({ type: "hello", name: "Ada" });
    assert.equal((await until(ada, "hello_ok")).name, "Ada");
    bea.send({ type: "hello", name: "Bea" });
    assert.equal((await until(bea, "hello_ok")).name, "Bea");
    ada.send({ type: "push_register", token: "a".repeat(40), platform: "android", enabled: true });
    assert.equal((await until(ada, "push_ok")).type, "push_ok");
    bea.send({ type: "push_register", token: "b".repeat(64), platform: "ios", enabled: true });
    assert.equal((await until(bea, "push_ok")).type, "push_ok");

    ada.send({ type: "invite", to: "Bea", options: { points: 7 } });
    const quiet = await until(ada, "invite_sent");
    assert.equal(quiet.pushed, false);
    const liveInvite = await until(bea, "invite");
    assert.equal(liveInvite.from, "Ada");
    await club.push.idle();
    assert.equal(sent.length, 0);

    bea.send({ type: "presence", foreground: false });
    ada.send({ type: "invite", to: "Bea", options: { points: 7 } });
    const noisy = await until(ada, "invite_sent");
    assert.equal(noisy.pushed, true);
    await until(bea, "invite");
    await club.push.idle();
    assert.equal(sent.at(-1).event, "invite");
    assert.equal(sent.at(-1).platform, "ios");
    assert.equal(sent.at(-1).title, "Ada wants to bowl");
    const code = noisy.code;

    bea.send({ type: "presence", foreground: true });
    bea.send({ type: "join", code, name: "Bea" });
    await until(bea, "matched");
    await until(ada, "matched");
    await club.push.idle();
    assert.equal(sent.some((item) => item.event === "match_start"), false);

    ada.send({ type: "relay", payload: { kind: "shot" } });
    await until(bea, "relay");
    await club.push.idle();
    assert.equal(sent.some((item) => item.event === "your_turn"), false);

    bea.send({ type: "presence", foreground: false });
    ada.send({ type: "relay", payload: { kind: "shot" } });
    await until(bea, "relay");
    await club.push.idle();
    assert.equal(sent.filter((item) => item.event === "your_turn").length, 1);
    ada.send({ type: "relay", payload: { kind: "skip" } });
    await until(bea, "relay");
    await club.push.idle();
    assert.equal(sent.filter((item) => item.event === "your_turn").length, 1);

    ada.send({ type: "match_over", summary: "Ada won 8-3" });
    await until(ada, "match_noted");
    await club.push.idle();
    const finished = sent.filter((item) => item.event === "match_finished");
    assert.equal(finished.length, 1);
    assert.equal(finished[0].body, "Ada won 8-3");
    assert.equal(finished[0].route, "result");
    assert.equal(finished[0].token, "b".repeat(64));

    bea.send({ type: "push_prefs", enabled: false });
    await until(bea, "push_ok");
    ada.send({ type: "leave" });
    await club.push.idle();
    assert.equal(sent.filter((item) => item.event === "match_finished").length, 1);
  } finally {
    ada.ws.close();
    bea.ws.close();
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("an offline friend with a phone still gets the invite", async () => {
  const sent = [];
  const club = createClub({
    sender: async (item) => {
      sent.push(item);
      return { ok: true };
    },
  });
  const port = await listen(club);
  const ada = await connect(port);
  const bea = await connect(port);
  try {
    ada.send({ type: "hello", name: "Ada" });
    await until(ada, "hello_ok");
    bea.send({ type: "hello", name: "Bea" });
    await until(bea, "hello_ok");
    bea.send({ type: "push_register", token: "c".repeat(32), platform: "android", enabled: true });
    await until(bea, "push_ok");
    bea.ws.close();
    await new Promise((resolve) => bea.ws.once("close", resolve));
    await new Promise((resolve) => setTimeout(resolve, 40));
    ada.send({ type: "invite", to: "Bea", options: { points: 21 } });
    const invited = await until(ada, "invite_sent");
    assert.equal(invited.pushed, true);
    await club.push.idle();
    assert.equal(sent[0].event, "invite");
    assert.equal(sent[0].code, invited.code);
    const returned = await connect(port);
    returned.send({ type: "hello", name: "Bea" });
    await until(returned, "hello_ok");
    const waiting = await until(returned, "invite");
    assert.equal(waiting.code, invited.code);
    assert.equal(waiting.from, "Ada");
    returned.ws.close();
  } finally {
    ada.ws.close();
    await stop(club);
  }
});
});
