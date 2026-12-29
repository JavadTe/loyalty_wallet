# Valuable Wallet Features Project

## Objective

Turn Loyalty Wallet into a useful offline wallet for loyalty cards, gift cards,
vouchers, and coupons while preserving encryption, reliability, and a simple
mobile experience.

This project starts after the encrypted SQLite repository and production UI
switch in `ENCRYPTED_SQLITE_PROJECT.md` are complete.

## Scope

- Multiple wallet-item types and type-specific forms.
- Expiry dates and local reminders.
- Gift-card balances and transaction history.
- Favourites, archive, categories, sorting, and filtering.
- Image and PDF attachments and barcode scanning from an image.
- Dark mode and optional device authentication.
- Settings and feature-specific integration tests.

Cloud accounts, sharing, and cross-device synchronization belong to the cloud
synchronization project.

## Safety rules

1. Every feature must work without internet access.
2. Balance changes and their transaction records must commit atomically.
3. Notification permission denial must not block normal wallet use.
4. Attachments must remain private and use app-controlled storage.
5. Card numbers, notes, balances, and attachment contents must never be logged.
6. New fields require a tested database migration and safe defaults.
7. Each feature is hidden behind a debug feature flag until its tests pass.

## Step 0: Feature foundation and baseline

### Work

- Confirm the encrypted SQLite project completion gates are green.
- Add a feature-flag service with debug overrides.
- Create test fixtures for each item type, currency, and expiry state.
- Add a debug-only **Feature diagnostics** screen.

### Automated tests

- Feature flags default to the intended release values.
- Debug overrides cannot appear in release builds.
- Existing loyalty-card behavior remains unchanged.

### In-app functional test

1. Open Feature diagnostics in a debug build.
2. Toggle each unfinished feature on and off.
3. Confirm disabled features are absent from normal navigation.
4. Restart and confirm release defaults remain authoritative.

### Completion gate

Current cards remain readable and all baseline tests and builds pass.

## Step 1: Add gift cards, vouchers, and coupons

### Work

- Add type-specific fields and validation.
- Build a type picker and tailored create/edit forms.
- Clearly label each type in lists and details.
- Preserve the common barcode, notes, branding, and archive behavior.

### Automated tests

- Every type saves, reloads, edits, and deletes correctly.
- Required fields differ correctly by type.
- Switching type does not silently discard entered data.
- Old loyalty cards receive the loyalty-card type during migration.

### In-app functional test

1. Create one item of every type.
2. Add a barcode and notes to each item.
3. Close and reopen the app.
4. Edit every item and confirm the correct form is shown.
5. Confirm search finds all four types.

### Completion gate

All item types survive restart and remain usable in airplane mode.

## Step 2: Add expiry dates and reminders

### Work

- Add optional expiry date, reminder schedule, and reminder status.
- Display expired, expiring-soon, and active states consistently.
- Schedule local notifications using the device timezone.
- Reschedule after edits, restart, timezone change, and device reboot where the
  platform permits it.
- Explain notification permission and provide settings recovery guidance.

### Automated tests

- Date-boundary calculations cover leap years and timezone changes.
- Editing or deleting an item replaces or cancels its reminder.
- Duplicate reminders are not scheduled.
- Permission denial is handled without an application error.

### In-app functional test

1. Create a voucher expiring tomorrow and schedule a near-term test reminder.
2. Accept notification permission and verify one notification appears.
3. Change the expiry and confirm the previous reminder is replaced.
4. Delete the voucher and confirm its reminder is cancelled.
5. Deny permission on a clean installation and confirm the wallet still works.

### Completion gate

Notification behavior passes on a physical Android phone; iOS must be tested on
macOS before its release.

## Step 3: Add balances and transaction history

### Work

- Add initial balance, current balance, currency, and transaction tables.
- Support purchases, top-ups, corrections, and optional descriptions.
- Calculate balances with decimal-safe minor units rather than floating point.
- Commit a balance change and transaction entry in one database transaction.
- Prevent incompatible currency changes after transactions exist.

### Automated tests

- Purchases and top-ups calculate exact balances.
- Failed writes change neither balance nor history.
- Deleting or correcting a transaction recalculates consistently.
- Negative-balance policy is enforced.
- Different currencies never combine silently.

### In-app functional test

1. Create a $100 gift card.
2. Record a $24.95 purchase and confirm $75.05 remains.
3. Record a $10 top-up and confirm $85.05 remains.
4. Force-close and confirm the balance and history persist.
5. Simulate a failed transaction in debug mode and confirm nothing changes.

### Completion gate

The displayed balance always agrees with the transaction ledger after restart.

## Step 4: Improve organization and discovery

### Work

- Add favourites, categories, archive, sorting, and type/status filters.
- Save the user's preferred view safely.
- Add empty states and a clear-all-filters action.
- Keep database queries responsive with at least 1,000 generated items.

### Automated tests

- Filters combine correctly and can be cleared.
- Archive and restore preserve all item data.
- Sorting is stable and deterministic.
- Search handles case, whitespace, and punctuation.

### In-app functional test

1. Create items across multiple types and categories.
2. Favourite two, archive one, and apply combined filters.
3. Confirm counts and results are correct.
4. Restart and verify the selected view behavior.
5. Load the generated large wallet and confirm scrolling and search remain fluid.

### Completion gate

Users can find any test item within a few taps without losing filter context.

## Step 5: Add attachments and image scanning

### Work

- Import images and PDFs into private app storage.
- Store attachment metadata in SQLite, not large files in the database.
- Generate safe thumbnails and validate file type and size.
- Scan supported barcodes from a selected image.
- Delete orphaned files only after database changes commit.
- Include attachments in encrypted export and restore.

### Automated tests

- Unsupported, oversized, and damaged files are rejected safely.
- Deleting an item removes only its attachments.
- Failed database writes do not orphan or remove user files.
- Image scanning preserves the detected barcode type.

### In-app functional test

1. Attach a photo and PDF to an item and reopen the app.
2. Open, replace, and remove each attachment.
3. Scan a barcode from a saved image and confirm its value and format.
4. Try damaged and oversized files and confirm existing data is unchanged.
5. Export and restore the wallet and verify its attachments.

### Completion gate

Attachments remain private, survive restart and recovery, and leave no orphaned
files during the failure tests.

## Step 6: Add dark mode and device authentication

### Work

- Support system, light, and dark appearance settings.
- Audit logo, barcode, text, and fallback contrast in each theme.
- Add optional fingerprint, face, device PIN, or pattern authentication.
- Lock after a configurable background interval.
- Never invent an app PIN reset flow that can permanently strand local data.

### Automated tests

- Theme preference persists.
- Key screens render in light and dark themes without overflow.
- Authentication cancellation and lockout are handled safely.
- Returning from the background follows the configured lock interval.

### In-app functional test

1. Switch among system, light, and dark modes and inspect every main screen.
2. Enable device authentication, background the app, and return.
3. Test success, cancellation, unavailable hardware, and temporary lockout.
4. Confirm card content is hidden while locked.
5. Disable authentication and confirm the preference persists.

### Completion gate

No sensitive wallet content appears before successful authentication when the
feature is enabled.

## Step 7: Feature release qualification

### Automated verification

- Static analysis and all unit/widget tests.
- End-to-end add/edit/delete flows for every item type.
- Notification scheduling and cancellation tests.
- Ledger consistency and attachment lifecycle tests.
- Android debug, signed release, and web fallback builds.

### In-app functional test

- Fresh installation and upgrade installation.
- Complete offline use.
- All item types, barcodes, expiry states, and balance operations.
- Notification accepted and denied paths.
- Attachment import, image scan, export, and restore.
- Dark mode, large text, and biometric success/failure paths.

### Completion gate

No data loss, duplicate reminders, incorrect balances, attachment leaks, or
authentication bypasses remain.

## Definition of done

The project is complete when every feature works offline, has automated and
physical-device coverage, preserves encryption, and passes its completion gate.
