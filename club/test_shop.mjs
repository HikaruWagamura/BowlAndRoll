import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import assert from "node:assert/strict";
import crypto from "node:crypto";
import { PACKS, PACKAGE, createApple, createGoogle, createShop } from "./shop.mjs";

const rsa = crypto.generateKeyPairSync("rsa", { modulusLength: 2048, privateKeyEncoding: { type: "pkcs8", format: "pem" }, publicKeyEncoding: { type: "spki", format: "pem" } });
const ec = crypto.generateKeyPairSync("ec", { namedCurve: "P-256", privateKeyEncoding: { type: "pkcs8", format: "pem" }, publicKeyEncoding: { type: "spki", format: "pem" } });
const ACCOUNT = JSON.stringify({ client_email: "a@b.c", private_key: rsa.privateKey, project_id: "p" });
const APPLE = { APPLE_IAP_KEY_P8: ec.privateKey, APPLE_IAP_KEY_ID: "KEY1234567", APPLE_IAP_ISSUER_ID: "issuer" };
const json = (status, body) => new Response(JSON.stringify(body), { status });
const place = () => path.join(fs.mkdtempSync(path.join(os.tmpdir(), "gold-")), "gold-payments.json");

// A pretend Google that remembers what was consumed.
function google(rows) {
  const calls = { consumed: 0, checks: 0 };
  const fetcher = async (url, options = {}) => {
    if (url.includes("oauth2")) {
      return json(200, { access_token: "pass", expires_in: 3600 });
    }
    assert.equal(options.headers.authorization, "Bearer pass");
    assert.ok(url.includes(`/applications/${PACKAGE}/purchases/products/`));
    const [, product, token] = url.match(/products\/([^/]+)\/tokens\/([^/:]+)/);
    const row = rows[`${product}/${token}`];
    if (url.endsWith(":consume")) {
      calls.consumed += 1;
      row.consumptionState = 1;
      return new Response("", { status: 200 });
    }
    calls.checks += 1;
    await new Promise((r) => setTimeout(r, 5));
    return row ? json(200, row) : json(404, {});
  };
  return { fetcher, calls };
}

const shopWith = (rows, file = place()) => {
  const g = google(rows);
  return { shop: createShop({ env: {}, file, stores: { google: createGoogle(ACCOUNT, g.fetcher), apple: null } }), calls: g.calls, file };
};
const buy = (shop, product, receipt, device = "phone-a") => shop.redeem({ store: "google", product, receipt }, device, "Scott");

test("a paid pack is checked, consumed and paid once", async () => {
  const { shop, calls } = shopWith({ "gold_350/tok": { purchaseState: 0, consumptionState: 0, orderId: "GPA.1" } });
  const first = await buy(shop, "gold_350", "tok");
  assert.equal(first.ok, true);
  assert.equal(first.gold, 350);
  assert.equal(calls.consumed, 1);
  assert.equal(shop.waiting("phone-a").length, 1);
  assert.equal(shop.taken(first.id, "phone-b"), false);
  assert.equal(shop.taken(first.id, "phone-a"), true);
  assert.equal(shop.waiting("phone-a").length, 0);
  const again = await buy(shop, "gold_350", "tok");
  assert.equal(again.taken, true);
  assert.equal(again.id, first.id);
  assert.equal(calls.checks, 1);
});

test("the same receipt sent twice at once is one payment", async () => {
  const { shop, calls } = shopWith({ "gold_100/tok": { purchaseState: 0, consumptionState: 0 } });
  const [a, b] = await Promise.all([buy(shop, "gold_100", "tok"), buy(shop, "gold_100", "tok")]);
  assert.equal(a.id, b.id);
  assert.equal(calls.checks, 1);
  assert.equal(shop.waiting("phone-a").length, 1);
});

test("another phone cannot use a receipt that was paid out", async () => {
  const { shop } = shopWith({ "gold_100/tok": { purchaseState: 0, consumptionState: 0 } });
  const { id } = await buy(shop, "gold_100", "tok");
  shop.taken(id, "phone-a");
  assert.deepEqual(await buy(shop, "gold_100", "tok", "phone-b"), { ok: false, reason: "already_used", final: true });
});

test("a reinstall before the gold arrived moves it, and does not double it", async () => {
  const { shop } = shopWith({ "gold_100/tok": { purchaseState: 0, consumptionState: 0 } });
  await buy(shop, "gold_100", "tok");
  assert.equal((await buy(shop, "gold_100", "tok", "phone-b")).gold, 100);
  assert.equal(shop.waiting("phone-a").length, 0);
  assert.equal(shop.waiting("phone-b").length, 1);
});

test("made up, swapped, cancelled, pending and spent receipts pay nothing", async () => {
  const { shop } = shopWith({
    "gold_100/small": { purchaseState: 0, consumptionState: 0 },
    "gold_100/gone": { purchaseState: 1, consumptionState: 0 },
    "gold_100/slow": { purchaseState: 2, consumptionState: 0 },
    "gold_100/spent": { purchaseState: 0, consumptionState: 1 },
  });
  const want = [["gold_100", "fake", "not_a_purchase", true], ["gold_1500", "small", "not_a_purchase", true], ["gold_100", "gone", "cancelled", true], ["gold_100", "slow", "pending", false], ["gold_100", "spent", "already_used", true], ["gold_9999", "small", "not_a_purchase", true], ["constructor", "small", "not_a_purchase", true]];
  for (const [product, receipt, reason, final] of want) {
    assert.deepEqual(await buy(shop, product, receipt), { ok: false, reason, final }, `${product} ${receipt}`);
  }
  assert.equal(shop.waiting("phone-a").length, 0);
});

test("a payment survives a restart before the phone got it", async () => {
  const rows = { "gold_650/tok": { purchaseState: 0, consumptionState: 0 } };
  const { shop, file } = shopWith(rows);
  const first = await buy(shop, "gold_650", "tok");
  const later = shopWith(rows, file).shop;
  assert.deepEqual(later.waiting("phone-a"), [{ id: first.id, gold: 650, product: "gold_650" }]);
});

test("the shop stays shut with no ledger, no keys, or a damaged ledger", async () => {
  const g = google({});
  const stores = { google: createGoogle(ACCOUNT, g.fetcher), apple: null };
  assert.deepEqual(createShop({ env: {}, file: "", stores }).status(), { google: false, apple: false });
  assert.deepEqual(createShop({ env: {}, file: place() }).status(), { google: false, apple: false });
  const file = place();
  fs.writeFileSync(file, "{ half a fi");
  const shop = createShop({ env: {}, file, stores });
  assert.equal(shop.open("google"), false);
  assert.equal((await buy(shop, "gold_100", "tok")).reason, "closed");
  assert.equal(fs.readFileSync(file, "utf8"), "{ half a fi");
});

test("a store that cannot be reached is tried again, not thrown away", async () => {
  const shop = createShop({ env: {}, file: place(), stores: { google: createGoogle(ACCOUNT, async () => { throw new Error("down"); }), apple: null } });
  assert.deepEqual(await buy(shop, "gold_100", "tok"), { ok: false, reason: "store_unreachable", final: false });
});

test("apple is asked live first, then the sandbox, and every detail must match", async () => {
  const deals = {
    11111: { bundleId: PACKAGE, productId: "gold_1500", transactionId: "11111", quantity: 1 },
    22222: { bundleId: PACKAGE, productId: "gold_100", transactionId: "22222", sandbox: true },
    33333: { bundleId: "com.someone.else", productId: "gold_100", transactionId: "33333" },
    44444: { bundleId: PACKAGE, productId: "gold_100", transactionId: "44444", revocationDate: 1 },
  };
  const apple = createApple(APPLE, async (url, options) => {
    const [head, body, sig] = options.headers.authorization.slice(7).split(".");
    assert.ok(crypto.verify("SHA256", Buffer.from(`${head}.${body}`), { key: ec.publicKey, dsaEncoding: "ieee-p1363" }, Buffer.from(sig, "base64url")));
    const deal = deals[url.split("/").pop()];
    if (!deal || Boolean(deal.sandbox) !== url.includes("sandbox")) {
      return json(404, {});
    }
    return json(200, { signedTransactionInfo: `x.${Buffer.from(JSON.stringify(deal)).toString("base64url")}.y` });
  });
  const shop = createShop({ env: {}, file: place(), stores: { google: null, apple } });
  const ask = (product, receipt) => shop.redeem({ store: "apple", product, receipt }, "phone-a", "Scott");
  assert.equal((await ask("gold_1500", "11111")).gold, 1500);
  assert.equal((await ask("gold_100", "22222")).gold, 100);
  for (const [product, receipt] of [["gold_100", "33333"], ["gold_100", "44444"], ["gold_1500", "55555"], ["gold_100", "../x"]]) {
    const got = await ask(product, receipt);
    assert.equal(got.ok, false);
    assert.equal(got.final, true);
  }
});

test("the packs are the ones on sale", () => {
  assert.deepEqual(PACKS, { gold_100: 100, gold_350: 350, gold_650: 650, gold_1500: 1500 });
});
