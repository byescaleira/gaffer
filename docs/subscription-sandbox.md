# Gaffer Pro purchases: local StoreKit and sandbox

Two layers of purchase validation. The first runs without network, with the `Gaffer.storekit` file, in the simulator and in Xcode Cloud. The second uses Apple's sandbox server, the tester account and the device, and catches what the local file does not show: App Store Connect products and prices, Apple's sheets, real renewal and restore across devices. The general script for a version is in [validation.md](validation.md).

## Local StoreKit

The **Production** scheme uses `Gaffer/Gaffer/Gaffer.storekit` (base currency BRL, storefront `BRA`, "Gaffer Pro" group with `gaffer.pro.monthly` and `gaffer.pro.yearly`, 7 days free as the introductory offer). Running from Xcode in the simulator, purchases are local and Xcode's Transaction Manager (Debug › StoreKit › Manage Transactions) lets you approve, decline, refund and expire.

Purchase tests live in the `GafferStoreTests` target, hosted in the app, because `SKTestSession` does not work in the package tests (the `xctest` process is not an installed app and StoreKit refuses the configuration). The shared `GafferStoreTests` scheme runs the `StoreKit` test plan, which points to `Gaffer.storekit` and runs serially.

```sh
scripts/store-test.sh
scripts/store-test.sh -only-testing:GafferStoreTests/<Suíte>/<teste>
GAFFER_TEST_DESTINATION="platform=iOS Simulator,id=<udid>" scripts/store-test.sh
```

- Default: iPhone 17 with iOS 27; another destination with `GAFFER_TEST_DESTINATION` (simulator only through sim-monitor). Results in `~/Library/Developer/GafferBuild/StoreTests/<data>.xcresult` (or `GAFFER_BUILD_ROOT`).
- `GAFFER_STORE_ACTION=build-for-testing` only compiles.
- The template is born with `StoreKitFixture` (opens a new `SKTestSession` with `resetToDefaultState`, `disableDialogs` and `clearTransactions`) and `CatalogTests` (the two plans in the same group, annual at the level above and 7 days free). When `FeatureStore` comes in, each test uses the real StoreKit client and store model, with an in-memory database.
- Cover at least: catalog loaded with price, period and free trial; free trial once per group; forced renewal (`forceRenewalOfSubscription`); turning off renewal; refund; Ask to Buy pending, approved and declined; purchase failure; billing retry and grace period; restore in a second model; plan switch with `PurchaseOption.purchaseDate(_:)`, never with accelerated time.
- Local StoreKit does not touch the sandbox or App Store Connect: a divergence between the `.storekit` and the real products only shows up in the sandbox. Changed a price or name? Edit both in the same step.

## Sandbox

The **Sandbox** scheme is the same as Production, without the `.storekit`: purchases go to Apple's sandbox server. TestFlight builds also always use the sandbox. Run the script on every candidate build that touches the store, the catalog or the App Store Connect products.

### Before you start

1. Products created in App Store Connect with the same IDs as `Gaffer.storekit` ("Gaffer Pro" group, `gaffer.pro.monthly`, `gaffer.pro.yearly`, 7 days free), even in "Prepare for Submission".
2. Tester account created in App Store Connect › Users and Access › Sandbox, territory Brazil, with an e-mail that is not a real Apple ID. The API does not create testers; `scripts/sandbox-tester.py` manages the ones that already exist (below).
3. On the iPhone: Settings › Developer › Sandbox Apple Account › sign in with the tester. The production account stays signed in for everything else.
4. Install through Xcode with the **Sandbox** scheme (signed device) or through TestFlight.
5. To start from zero: `scripts/sandbox-tester.py clear <email>`, delete the app and reinstall.

### Durations in the sandbox

Time is accelerated. With the default rate:

| Real duration | In the sandbox |
| --- | --- |
| 3 days | 2 minutes |
| 1 week (free trial) | 3 minutes |
| 1 month | 5 minutes |
| 2 months | 10 minutes |
| 3 months | 15 minutes |
| 6 months | 30 minutes |
| 1 year | 1 hour |

- The rate can be changed per tester (the month lasts the chosen time and the year proportionally more): 1 hour, 30, 15, 5 or 3 minutes, in Settings › Developer › Sandbox Apple Account › Manage or with `scripts/sandbox-tester.py renewal`.
- A subscription renews at most 12 times in the sandbox and then stops on its own.
- Without the sandbox account, TestFlight renews once a day, up to 6 times, and does not simulate billing failure.

### Script

Note in each scenario the state in the paywall and in the Gaffer Pro card in Settings.

| # | Scenario | How | Expected |
| --- | --- | --- | --- |
| 1 | Subscribe with free trial | Paywall › Annual › Subscribe | Apple's sheet shows 1 week free; Settings shows "Free Trial" with the end date |
| 2 | Free trial only once | With the history from scenario 1, open the paywall | Both plans without the free trial badge (same group) |
| 3 | Renew | Rate 5 min; wait for the end of the trial and two renewals | "Active" with the new date at each renewal, with no action from the person |
| 4 | Turn off renewal | Settings › Gaffer Pro › Manage › Cancel | Pro continues until the date; then "Expired" and the paywall returns |
| 5 | Upgrade Monthly → Annual | Subscribe to Monthly, wait for it to become paid, subscribe to Annual | Immediate switch, no double charge, access without interruption |
| 6 | Downgrade Annual → Monthly | Subscribe to Annual, then Monthly | Annual continues to the end of the period; Monthly starts at renewal |
| 7 | Billing failure | Manage › turn off "Allow purchases and renewals" and wait for the renewal | With no grace period, Pro drops; with grace turned on only for the sandbox in App Store Connect, it continues during the grace period. Turn back on: it returns |
| 8 | Interrupted purchase | `scripts/sandbox-tester.py interrupt <email> on`; subscribe | Sheet asks for an extra action; after completing, the purchase arrives through `Transaction.updates` and unlocks without tapping again. Go back with `off` |
| 9 | Restore | Second device with the same tester, freshly installed app, Settings › Restore Purchases | Pro and non-consumables return; consumables do not |
| 10 | Ask to Buy | Child tester in a sandbox family group | Purchase stays pending and unlocks when approved |

When done: `renewal <email> 1h`, `interrupt <email> off` and `clear <email>`, to leave the account clean for the next round.

## `scripts/sandbox-tester.py`

Manages the sandbox testers through the App Store Connect API, with an API key (Admin or App Manager role). The key never goes into the repository: only environment variables. The JWT token (ES256, 15 minutes) is signed with the system's `openssl`; there are no dependencies.

```sh
export ASC_KEY_ID=XXXXXXXXXX
export ASC_ISSUER_ID=00000000-0000-0000-0000-000000000000
export ASC_KEY_PATH=~/.appstoreconnect/AuthKey_XXXXXXXXXX.p8

scripts/sandbox-tester.py list
scripts/sandbox-tester.py clear tester@example.com
scripts/sandbox-tester.py renewal tester@example.com 5m
scripts/sandbox-tester.py interrupt tester@example.com on
scripts/sandbox-tester.py --dry-run clear tester@example.com
```

The tester can be the account's ID or e-mail; `clear` accepts several. `--dry-run` only prints the requests, without key and without network.

| Command | Request |
| --- | --- |
| `list` | `GET /v2/sandboxTesters` (up to 200 per page, follows `links.next`); prints id, e-mail, territory, rate and interrupted purchases |
| `clear <testador>...` | `POST /v2/sandboxTestersClearPurchaseHistoryRequest` with `relationships.sandboxTesters` |
| `renewal <testador> <taxa>` | `PATCH /v2/sandboxTesters/{id}` with `subscriptionRenewalRate`: `1h`, `30m`, `15m`, `5m`, `3m` (or the API's `MONTHLY_RENEWAL_EVERY_...` value) |
| `interrupt <testador> on\|off` | `PATCH /v2/sandboxTesters/{id}` with `interruptPurchases` |
