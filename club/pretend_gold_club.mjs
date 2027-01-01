// A club on this computer with a made-up Google, for scripts/premium/gold_shots.gd.
// It is not in the Dockerfile and never runs on the real server.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createClub } from "./server.mjs";
import { Refused } from "./shop.mjs";

const spent = new Set();
const google = {
  idOf: (receipt) => `google:${receipt}`,
  async check(product, receipt) {
    if (!receipt.startsWith(`good-${product}-`) || spent.has(receipt)) {
      throw new Refused("not_a_purchase", true);
    }
    return { product, count: 1, order: receipt, test: true };
  },
  async finish(product, receipt) {
    spent.add(receipt);
    return true;
  },
};
const club = createClub({
  otaDir: fs.mkdtempSync(path.join(os.tmpdir(), "gold-club-")),
  goldStores: { google, apple: null },
});
club.server.listen(8099, "127.0.0.1", () => console.log("pretend club up"));
