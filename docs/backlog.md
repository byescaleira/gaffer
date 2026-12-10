# Backlog

What is missing, by priority. Finished items leave here; the reason for the decisions stays in [adr/](adr/README.md).

## Before distributing

- **[P1] Define the product.** Analyze the first real feature (`/byescaleira-workspace:spdd-analysis`, `GAF-001`), write the canvas and, with his ok, replace the `Item` example.
- **[P1] Own icon.** Replace `GafferIcon.icon` with the app's icon and run `scripts/icons.sh`.
- **[P1] About links.** Fill in `GafferAppStoreID`, `GafferSupportEmail`, `GafferHelpURL`, `GafferPrivacyURL`, `GafferTermsURL` and `GafferWebsiteURL` in `Info.plist`.
- **[P2] Container and App Group.** Create `iCloud.gaffer` and check `group.com.byescaleira` in the Apple portal before the first signed build.
