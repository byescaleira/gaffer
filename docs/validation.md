# Validation

How to verify Gaffer before a version, from the automatic to what depends on real devices and data. The path to the store is in [app-store/README.md](app-store/README.md); sandbox purchases, in [subscription-sandbox.md](subscription-sandbox.md); the forced update, in [force-update.md](force-update.md).

## Automatic

Run before each commit; Xcode Cloud repeats the same steps.

```sh
scripts/format.sh
scripts/lint.sh
scripts/build.sh Debug
scripts/test.sh
scripts/audit.sh
```

- Zero warnings on iOS, macOS, visionOS and in the package tests.
- `scripts/test.sh` uses the simulator only through sim-monitor (`scripts/simulator.sh acquire`, `GAFFER_TEST_DESTINATION="platform=iOS Simulator,id=<udid>"`, `release`).
- `scripts/ui-test.sh` checks the layout on large screens (iPad).
- `scripts/store-test.sh` runs `GafferStoreTests` with the `StoreKit` test plan (see [subscription-sandbox.md](subscription-sandbox.md#local-storekit)).
- `scripts/audit.sh` only runs when the package has the `GafferAudit` target (migration, preview and volume).
- Tests that depend on the system language model fail in the simulator; run them on the device and do not count it as a regression.

## Before distributing

Manual script on each candidate build. Check each item on the build that goes to review and note the build number.

Build: `____` · Date: `__/__/____`

### Devices

- [ ] Physical iPhone with the TestFlight build (Release, CloudKit production environment).
- [ ] Second device signed in with the same iCloud account (iPad or another iPhone).
- [ ] Mac with the macOS app, if the version goes to the Mac.
- [ ] Apple Vision Pro or visionOS simulator, if the version goes to visionOS.
- [ ] Each platform in the submission has real captures of it (see [app-store/media/README.md](app-store/media/README.md)).

### CloudKit on two devices

- [ ] Schema published to Production by the user in the CloudKit Console.
- [ ] Create on device A and see it arrive on B; edit on B and see it come back on A.
- [ ] Delete on one device and check that it disappears on the other.
- [ ] Offline on one device: create and edit, reconnect and check that nothing is lost or duplicated.
- [ ] Conflict: edit the same item on both devices without network and reconnect; the result is predictable.
- [ ] Two windows on the iPad (and on the Mac) show the same change.
- [ ] iCloud account turned off or full: the app keeps working with the local database.

### Backup and export

- [ ] Export the data (JSON) and open the file: everything present and readable.
- [ ] Delete everything, import the backup and check counts and totals.
- [ ] Import on a second device with iCloud and see the records reach the first.
- [ ] Export stays free without a subscription and on the forced update screen.

### Interface by platform

- [ ] iPhone portrait and landscape: create, edit and delete in each editor.
- [ ] iPad: sidebar, inspector, Split View and Stage Manager; rotation with an editor open.
- [ ] Mac: resized window, Settings in its own window, keyboard shortcuts and menus.
- [ ] visionOS: ornaments, depth and touch targets.
- [ ] Light and dark theme, each accent color and the 10 languages (long texts in German and Russian, with no cut-off).
- [ ] Empty states with an example and a guide; errors with a message and a way out.

### Accessibility

- [ ] VoiceOver: each control has a label, value and hint; reading order makes sense; charts and bars have a summary.
- [ ] Dynamic Type up to the largest accessibility size, with no cut-off or overlapping text.
- [ ] Reduce Motion and Low Power Mode leave the Lottie animations on the poster; without them, the intro plays once and the cycle repeats without a jump.
- [ ] Increased contrast and Differentiate Without Color: the state does not depend on color alone.

### Integrations on the device

- [ ] App Intents and App Shortcuts: Siri phrases in pt-BR and in English, and in the Shortcuts app.
- [ ] Widgets in each size, with real data, and tapping to open the right screen.
- [ ] Control Center and Action button controls, if there are any.
- [ ] Notifications with an action, deep links (`gaffer://...`) and universal links.
- [ ] Face ID, camera and other permissions: request, refusal and the path to Settings.

### Sandbox purchases

Full script in [subscription-sandbox.md](subscription-sandbox.md).

- [ ] Subscribe with the free trial and see the "Free Trial" state with the end date.
- [ ] Accelerated renewal becomes a paid subscription with no action from the person.
- [ ] Turning off renewal keeps Gaffer Pro until the date and then the paywall returns.
- [ ] Restore purchases on a second device with the freshly installed app.
- [ ] Ask to Buy stays pending and unlocks when approved.

### Required update

Details in [force-update.md](force-update.md#how-to-test).

- [ ] `AppRelease` policy with the minimum above the installed build blocks the app on launch.
- [ ] Airplane mode and reopen: still blocked (the cache applies).
- [ ] **Export Data** works on the block screen; **Update** opens the app's page on the App Store.
- [ ] Lower the minimum in the admin and return to the foreground after 1 minute: the block leaves.
- [ ] Only the recommended above: the notice appears a single time for that version.
- [ ] The final policy in Production leaves the review build at `current`.

In the simulator the app uses the local database with CloudKit off; on devices, the `iCloud.gaffer` container needs the capabilities and the signing.
