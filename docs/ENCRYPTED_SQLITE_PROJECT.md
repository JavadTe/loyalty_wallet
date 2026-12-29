# Encrypted SQLite Migration Project

## Objective

Move Loyalty Wallet from one encrypted JSON value to a structured, encrypted
SQLite database without losing existing cards or weakening their protection.

The migration is complete only when existing users upgrade successfully,
database encryption is verified at runtime, every card operation uses the new
repository, and all automated and in-app functional tests pass.

## Scope

This project includes:

- A versioned wallet-item model with permanent IDs.
- An encrypted SQLite database for Android and iOS.
- A database key generated on-device and stored in secure storage.
- A repository API for reading and changing wallet items.
- Transactional migration from the current secure-storage format.
- Debug-only in-app storage diagnostics.
- Automated unit, widget, migration, and integration tests.
- Release verification and a documented rollback path.

PostgreSQL synchronization, accounts, sharing, attachments, transactions, and
expiry notifications are separate projects that depend on this foundation.

## Safety rules

1. Never hardcode or log the database key.
2. Never open the production database without confirming that the cipher is
   active.
3. Never delete the old encrypted data during the first release using SQLite.
4. Run migration in one database transaction.
5. Mark migration complete only after verifying the inserted records.
6. Running migration repeatedly must not create duplicates.
7. If migration fails, keep using the current `SecureCardStore`.
8. Keep the web app on the existing secure-storage backend during this project.

## Target architecture

```mermaid
flowchart LR
    UI["Flutter screens"] --> Repository["Wallet repository"]
    Repository --> Native["Encrypted SQLite on Android/iOS"]
    Repository --> Web["Existing secure storage on web"]
    Native --> Key["Keychain / Android Keystore"]
    Legacy["Existing encrypted JSON"] --> Migrator["Transactional migrator"]
    Migrator --> Native
```

## Step 0: Protect the current baseline

### Work

- Record the current 33-test baseline.
- Add representative legacy cards covering every supported barcode format.
- Add a fixture containing one damaged record among valid cards.
- Document how to restore the current storage implementation.

### Automated tests

- Existing tests continue to pass.
- Fixture parsing preserves all valid cards.
- A damaged card does not hide valid cards.

### In-app functional test

1. Install the current debug APK.
2. Add two cards with different barcode formats and notes.
3. Close the app completely and reopen it.
4. Confirm both cards, formats, and notes remain correct.
5. Record screenshots and the number of cards as the migration baseline.

### Completion gate

No implementation begins until `flutter analyze`, `flutter test`, and the
Android debug build pass.

## Step 1: Introduce the versioned wallet model

### Work

- Replace identity-by-content with a permanent UUID.
- Introduce an item type: loyalty card, gift card, voucher, or coupon.
- Add `createdAt`, `updatedAt`, optional expiry, balance, currency, favourite,
  and archive fields.
- Keep compatibility with the existing `LoyaltyCard` JSON format.

### Automated tests

- Old JSON converts into the new model.
- IDs remain stable through serialization.
- Invalid types and dates are rejected safely.
- Optional fields use documented defaults.
- Two visually identical cards still receive different IDs.

### In-app functional test

1. Open every existing card.
2. Edit the name and notes of one card.
3. Confirm only that card changes.
4. Delete one of two otherwise identical test cards.
5. Confirm the other card remains.

### Completion gate

All current UI behavior remains unchanged and all model tests pass.

## Step 2: Add the encrypted database and key manager

### Work

- Add Drift and the supported encrypted SQLite runtime.
- Generate a random 256-bit database key on first launch.
- Store only that key in `flutter_secure_storage`.
- Open the database with the key before running any query.
- Verify the cipher implementation at runtime and refuse plaintext fallback.
- Set schema version 1 and create the `wallet_items` table.

### Automated tests

- A key is generated only once.
- The key is never included in logs or exceptions.
- A database reopens with the correct key.
- Opening with the wrong key fails.
- Cipher verification fails when a normal plaintext SQLite runtime is used.
- Schema version 1 creates all required columns and indexes.

### In-app functional test

Add a debug-only **Storage diagnostics** screen showing:

- Secure key available: pass/fail.
- Cipher active: pass/fail.
- Schema version: expected/actual.
- Database write/read/delete probe: pass/fail.
- Database file is not readable as plaintext: pass/fail.

The probe must use a temporary diagnostic row and remove it when finished.
The screen must not display the database key and must not be accessible in a
release build.

### Completion gate

Every diagnostic is green on a physical Android phone. iOS must pass before an
iOS release, using a physical device or simulator on macOS.

## Step 3: Implement the SQLite repository

### Work

Create a `WalletRepository` that supports:

- Watching all active items.
- Getting an item by ID.
- Adding, updating, deleting, archiving, and restoring items.
- Searching, filtering, and sorting through database queries.
- Transactions for multi-step changes.

Keep the existing storage implementation behind the same repository boundary
until migration is complete.

### Automated tests

- CRUD operations persist after closing and reopening the database.
- Updates and deletes affect only the requested ID.
- Search is case-insensitive.
- Archived items do not appear in the normal list.
- Failed transactions leave no partial changes.
- Repository streams emit after successful changes only.

### In-app functional test

1. Use the diagnostics screen to create a diagnostic item.
2. Confirm it appears in the repository test list.
3. Edit it, close the app, and reopen it.
4. Confirm the edit persisted.
5. Archive, restore, and delete it.
6. Confirm each list updates immediately.

### Completion gate

Repository tests pass without connecting the production home screen to SQLite.

## Step 4: Migrate existing encrypted cards

### Work

- Read cards through the current `SecureCardStore`.
- Convert every valid card to a versioned wallet item.
- Insert them in one SQLite transaction.
- Preserve barcode format, colour, logo, number, and notes.
- Verify IDs and record counts before committing.
- Save a secure migration-complete marker after commit.
- Leave the original encrypted JSON intact for rollback.
- Skip migration when the marker is present.

### Automated tests

- Empty storage produces an empty database.
- One and many cards migrate correctly.
- Every barcode format is preserved.
- A damaged record is reported while valid records migrate.
- An insertion failure rolls back every inserted row.
- Restarting during or after migration creates no duplicates.
- A completed migration is not repeated.

### In-app functional test

1. Install the pre-migration build and create at least five cards.
2. Include notes, custom colours, custom stores, and different barcodes.
3. Upgrade to the migration build without uninstalling the app.
4. Confirm the migration summary reports expected, migrated, and skipped counts.
5. Compare every card with the Step 0 screenshots.
6. Restart the app twice and confirm no duplicates appear.
7. Use diagnostics to confirm the migration marker and database count.

### Completion gate

All test cards match exactly and the old encrypted value still exists as a
rollback copy.

## Step 5: Switch the production UI to SQLite

### Work

- Load the home screen from the SQLite repository.
- Route add, edit, notes, delete, search, archive, and restore through it.
- Show useful errors without claiming failed writes succeeded.
- Keep the secure-storage repository available for automatic rollback when the
  database cannot be opened or migration has not completed.

### Automated tests

- Home reflects repository stream changes.
- Add, edit, notes, archive, restore, and delete persist immediately.
- Simulated write failures leave the UI and database unchanged.
- Search and sorting operate on SQLite results.
- Database-open failure activates the safe fallback.

### In-app functional test

1. Add, scan, edit, search, archive, restore, and delete cards.
2. Force-close after each type of write and verify it after reopening.
3. Deny camera permission and confirm manual entry still works.
4. Trigger a simulated write failure in debug mode and confirm no false success
   message or phantom card appears.
5. Restart the phone and verify the wallet again.

### Completion gate

The complete wallet workflow passes on a physical Android device with airplane
mode enabled.

## Step 6: Recovery, backup, and upgrade testing

### Work

- Add an encrypted, versioned export format.
- Validate an import completely before replacing any data.
- Add schema upgrade tests for a sample version 1 to version 2 migration.
- Document recovery when secure storage or the database is unavailable.
- Decide when the old JSON fallback may be removed in a later release.

### Automated tests

- Export and import produce equivalent records.
- A wrong export password is rejected.
- Corrupted and unsupported backups change nothing.
- Duplicate import behavior is deterministic.
- A simulated schema upgrade preserves every record.

### In-app functional test

1. Export a test wallet.
2. Add and delete several cards.
3. Import the exported wallet and verify the documented merge/replace behavior.
4. Try a wrong password and a damaged file.
5. Confirm neither failed attempt changes the wallet.

### Completion gate

Recovery has been successfully tested, not merely documented.

## Step 7: Release qualification

### Automated verification

Run:

```text
flutter analyze
flutter test
flutter build apk --debug
flutter build web
flutter build apk --release
```

The release build must use the owner's permanent signing key. Verify the APK
signature after building. iOS compilation and Keychain behavior must be tested
on macOS before publishing an iOS build.

### In-app functional test

- Fresh installation with an empty wallet.
- Upgrade installation containing legacy cards.
- Migration with one damaged card.
- At least 100 generated cards for scrolling and search performance.
- Offline operation.
- Device restart persistence.
- Correct-key database reopen and wrong-key rejection.
- Camera permission accepted and denied.
- Light and large-text accessibility checks.
- Backup export and recovery import.

### Completion gate

No critical or high-severity defects, no data loss, no plaintext database, and
all supported-platform checks pass.

## Delivery order

Work should be delivered in small reviewable changes:

1. Model and compatibility tests.
2. Encryption key manager and database bootstrap.
3. Database schema and repository.
4. Debug storage diagnostics.
5. Transactional migration.
6. Production UI switch.
7. Backup and recovery.
8. Release qualification.

Do not combine migration and the production UI switch in the same change. The
database must be testable independently before user data depends on it.

## Definition of done

The project is finished when:

- Existing cards migrate without loss or duplication.
- The database cannot be opened without its secure key.
- Cipher activation is verified rather than assumed.
- Every card operation is persistent and transactional.
- The old encrypted storage remains available for the agreed rollback period.
- Debug diagnostics and all automated tests pass.
- Android release signing and physical-device acceptance testing pass.
- Documentation explains migration, recovery, and future schema upgrades.
