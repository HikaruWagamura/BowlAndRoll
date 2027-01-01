# Gold packs

Players can buy gold with real money in Shop → Gold.

| Product id | Gold | UK price |
| --- | --- | --- |
| `gold_100` | 100 | £0.99 |
| `gold_350` | 350 | £2.99 |
| `gold_650` | 650 | £4.99 |
| `gold_1500` | 1,500 | £9.99 |

The price on the button always comes from Google or Apple. Change a price in their consoles, not in the code. Changing the gold in a pack means changing `PACKS` in both `scripts/gold_store.gd` and `club/shop.mjs`.

## How a payment works

1. The phone shows Google's or Apple's own payment sheet. The game never sees a card.
2. The phone sends the receipt to the club server.
3. The club asks Google or Apple whether it is real, writes it in `/data/gold-payments.json`, and only then sends the gold.
4. The phone adds the gold, saves, and says it arrived. Each payment has one id and counts once.

If the app closes halfway, the gold comes the next time it opens. A receipt the club turns down is never closed by the phone. On Android, Google refunds it by itself after three days.

The Gold tab stays hidden until the club has the keys below and the store has sent prices.

## Setting it up

Do not paste any of these keys into a chat, and do not commit them.

### Google

1. Play Console → Settings → Payments profile. This must be finished before anything can be sold.
2. Upload a build that contains `BowlStore` to internal testing. Google does not let you create products before that.
3. Play Console → Bowl & Roll → Monetise → Products → One-time products. Create the four ids above and activate them.
4. Google Cloud → the project linked to Play → enable **Google Play Android Developer API** → create a service account and a JSON key.
5. Play Console → Users and permissions → invite that service account. Give it "View financial data, orders and cancellation survey responses" and "Manage orders and subscriptions". It can take a day to start working.
6. `fly secrets set PLAY_BILLING_ACCOUNT_JSON="$(cat key.json)" --app bowl-roll-club`
7. Play Console → Settings → Licence testing. Add your own Google account so test purchases are free.

### Apple

1. App Store Connect → Business. Sign the Paid Apps agreement, and add bank and tax details.
2. Your app → In-App Purchases. Create the four ids above as **Consumable**.
3. Users and Access → Integrations → In-App Purchase. Create a key. Note the Key ID and the Issuer ID.
4. `fly secrets set APPLE_IAP_KEY_P8="$(cat SubscriptionKey_X.p8)" APPLE_IAP_KEY_ID=... APPLE_IAP_ISSUER_ID=... --app bowl-roll-club`
5. The first in-app purchases are reviewed together with an app version.

`https://bowl-roll-club.fly.dev/health` shows `gold_google` and `gold_apple` as true once each is ready.

## Before real sales

- Deploy the club server from the version that has `club/shop.mjs`.
- Say in both store listings that the app has in-app purchases, and fill in the age rating again.
- Buy each pack once with a test account on a real phone.

## Not built yet

- Refunds do not take the gold back. Watch for abuse in both consoles.
- Gold lives on the phone. Deleting the app loses it, bought or not. The ledger keeps the player's name and order number, so support can look a payment up.

## Checks

```bash
node --test club/test_shop.mjs
node club/pretend_gold_club.mjs   # then run the game with --goldshot against ws://127.0.0.1:8099/ws
```

Rebuild the Android add-on with `tools/build_android_store.py` after changing its Java.
