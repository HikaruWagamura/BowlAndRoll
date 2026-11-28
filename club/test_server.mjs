import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import assert from "node:assert/strict";
import crypto from "node:crypto";

import { createClub } from "./server.mjs";

function listen(club) {
  return new Promise((resolve) => {
    club.server.listen(0, "127.0.0.1", () => resolve(club.server.address().port));
  });
}

async function stop(club) {
  await new Promise((resolve) => club.wss.close(resolve));
  await new Promise((resolve) => club.server.close(resolve));
}

test("serves the baked manifest and a published pack", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-ota-"));
  const body = Buffer.from("not-a-real-pack-but-enough");
  const sha = crypto.createHash("sha256").update(body).digest("hex");
  const club = createClub({ otaDir: dir, uploadToken: "test-token", publicBase: "https://bowl-roll-club.fly.dev" });
  const port = await listen(club);
  try {
    const health = await fetch(`http://127.0.0.1:${port}/health`);
    const healthBody = await health.json();
    assert.equal(healthBody.ok, true);
    assert.equal(healthBody.ota_upload, true);
    assert.equal(healthBody.ota_durable, true);

    const denied = await fetch(`http://127.0.0.1:${port}/ota/publish`, { method: "POST" });
    assert.equal(denied.status, 401);

    const published = await fetch(`http://127.0.0.1:${port}/ota/publish`, {
      method: "POST",
      headers: {
        authorization: "Bearer test-token",
        "content-type": "application/octet-stream",
        "x-ota-version": "1.5.53",
        "x-ota-version-code": "62",
        "x-ota-min-apk": "61",
        "x-ota-filename": "BowlAndRoll-1.5.53.pck",
        "x-ota-sha256": sha,
        "x-ota-notes-b64": Buffer.from("A small rules tweak").toString("base64"),
        "x-ota-fingerprint": "ab".repeat(32),
      },
      body,
    });
    assert.equal(published.status, 200, await published.text());
    const manifest = await (await fetch(`http://127.0.0.1:${port}/ota.json`)).json();
    assert.equal(manifest.version_code, 62);
    assert.equal(manifest.min_apk, 61);
    assert.equal(manifest.pck_sha256, sha);
    assert.equal(manifest.pck_url, "https://bowl-roll-club.fly.dev/packs/BowlAndRoll-1.5.53.pck");
    const pack = await fetch(`http://127.0.0.1:${port}/packs/BowlAndRoll-1.5.53.pck`);
    assert.equal(pack.status, 200);
    assert.equal(Buffer.compare(Buffer.from(await pack.arrayBuffer()), body), 0);
  } finally {
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("rejects a mismatched hash, a path escape, and a pack that is not newer than min_apk", async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "bowl-ota-"));
  const club = createClub({ otaDir: dir, uploadToken: "test-token" });
  const port = await listen(club);
  try {
    const badHash = await fetch(`http://127.0.0.1:${port}/ota/publish`, {
      method: "POST",
      headers: {
        authorization: "Bearer test-token",
        "x-ota-version": "1.5.53",
        "x-ota-version-code": "62",
        "x-ota-min-apk": "61",
        "x-ota-filename": "BowlAndRoll-1.5.53.pck",
        "x-ota-sha256": "aa".repeat(32),
      },
      body: Buffer.from("bytes"),
    });
    assert.equal(badHash.status, 400);
    const sameCode = await fetch(`http://127.0.0.1:${port}/ota/publish`, {
      method: "POST",
      headers: {
        authorization: "Bearer test-token",
        "x-ota-version": "1.5.53",
        "x-ota-version-code": "61",
        "x-ota-min-apk": "61",
        "x-ota-filename": "BowlAndRoll-1.5.53.pck",
        "x-ota-sha256": "aa".repeat(32),
      },
      body: Buffer.from("bytes"),
    });
    assert.equal(sameCode.status, 400);
    const escaped = await fetch(`http://127.0.0.1:${port}/packs/..%2Fserver.mjs`);
    assert.equal(escaped.status, 404);
    const missing = await fetch(`http://127.0.0.1:${port}/packs/nope.pck`);
    assert.equal(missing.status, 404);
  } finally {
    await stop(club);
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("upload without a volume explains what is missing", async () => {
  const club = createClub({ otaDir: "", uploadToken: "test-token" });
  const port = await listen(club);
  try {
    const response = await fetch(`http://127.0.0.1:${port}/ota/publish`, {
      method: "POST",
      headers: { authorization: "Bearer test-token" },
    });
    assert.equal(response.status, 409);
    const body = await response.json();
    assert.equal(body.error, "no_volume");
  } finally {
    await stop(club);
  }
});
