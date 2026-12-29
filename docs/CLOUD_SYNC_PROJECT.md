# Cloud Synchronization Project

## Objective

Add optional accounts, PostgreSQL backup, and reliable cross-device
synchronization while keeping encrypted SQLite as the offline source used by
the interface.

This project starts only after the encrypted SQLite repository is stable.

## Scope

- Separate development, staging, and production Supabase projects.
- Authentication and account lifecycle.
- PostgreSQL schema, migrations, grants, and Row Level Security (RLS).
- Offline outbox, incremental pull, retries, and conflict handling.
- Attachment synchronization and item sharing.
- Sync diagnostics, recovery, and staged rollout.

## Safety rules

1. The mobile app must never contain a database password, service-role key, or
   other server secret.
2. Every exposed table must use least-privilege grants and tested RLS policies.
3. Local writes must work offline and enter a durable outbox.
4. Retrying an operation must be idempotent.
5. Deletions use tombstones until every relevant device can observe them.
6. Sync errors must never delete the only valid copy of user data.
7. Users choose whether to enable cloud sync.
8. Development data and credentials must never reach production.

## Step 0: Define sync behavior and environments

### Work

- Document account, ownership, deletion, retention, and conflict rules.
- Create isolated development and staging backend projects.
- Define environment configuration that exposes only publishable client values.
- Add a debug-only **Sync diagnostics** screen.

### Automated tests

- Release builds cannot select development infrastructure.
- Secret-like configuration is rejected by repository checks.
- Sync-disabled mode performs no network requests.

### In-app functional test

1. Confirm the app works normally with sync disabled and no internet.
2. Open Sync diagnostics and verify the selected environment.
3. Confirm no service-role or database credential is displayed or packaged.

### Completion gate

The written conflict and deletion rules are approved before backend tables are
created.

## Step 1: Build and secure the PostgreSQL schema

### Work

- Create version-controlled SQL migrations for profiles, wallet items,
  transactions, attachments, memberships, and sync metadata.
- Reference authenticated users by stable UUID.
- Enable RLS and explicitly grant only required operations.
- Add owner/member policies and server-generated timestamps or versions.
- Add automated policy tests using two unrelated users.

### Automated tests

- User A cannot read, insert, modify, or delete User B's private rows.
- Anonymous users cannot access wallet data.
- Invalid ownership and malformed writes are rejected.
- Database migrations apply cleanly to an empty and previous-version database.

### In-app functional test

1. Sign in as two development users on separate devices/emulators.
2. Create private items for each account.
3. Confirm each device sees only its own items.
4. Use diagnostics to run an authorized and intentionally unauthorized probe.

### Completion gate

All cross-user access probes fail securely before normal sync is implemented.

## Step 2: Add authentication and account lifecycle

### Work

- Add sign-up, sign-in, sign-out, email verification, and password recovery or
  passwordless login.
- Store sessions using platform-secure storage.
- Define what happens to local items on first sign-in, sign-out, and account
  switching.
- Add account export and deletion paths.

### Automated tests

- Authentication errors do not expose sensitive server details.
- Expired sessions refresh or return to sign-in safely.
- Sign-out does not upload local data to a different account.
- Account switching cannot mix owners.

### In-app functional test

1. Create an account, verify it, sign out, and sign in again.
2. Test wrong password, expired link, cancellation, and offline sign-in.
3. Switch between two test accounts and confirm their data remains separated.
4. Request export and account deletion in the staging environment.

### Completion gate

All account transitions have an explicit, tested local-data outcome.

## Step 3: Add local sync metadata and outbox

### Work

- Add `ownerId`, `serverVersion`, `syncState`, `deletedAt`, and last-server-change
  metadata to local records.
- Add a durable outbox containing operation IDs and retry state.
- Queue local changes in the same SQLite transaction as the user change.
- Build deterministic retry and backoff behavior.

### Automated tests

- Offline edits survive restart in the outbox.
- Repeated delivery does not create duplicates.
- Delete tombstones prevent deleted records returning.
- A failed queue write rolls back the user-visible change.

### In-app functional test

1. Enable airplane mode and create, edit, and delete several items.
2. Restart the app and inspect the pending operation count.
3. Restore internet and confirm the queue drains exactly once.
4. Restart again and confirm no duplicate server records appear.

### Completion gate

No local change can exist without either a committed outbox operation or an
explicit local-only status.

## Step 4: Implement incremental push and pull

### Work

- Push queued operations with unique operation IDs.
- Pull changes using a server cursor/version rather than downloading everything.
- Apply remote changes in one local transaction.
- Sync on launch, resume, manual refresh, and suitable background opportunities.
- Display honest states: offline, pending, syncing, current, and error.

### Automated tests

- Interrupted pushes and pulls resume safely.
- Pagination cannot skip or duplicate records.
- A malformed remote record is quarantined without blocking valid changes.
- Network timeout, rate limit, and session expiry preserve the outbox.

### In-app functional test

1. Add an item on Device A and observe it on Device B.
2. Repeat while Device B is offline, then reconnect it.
3. Interrupt connectivity during upload and download.
4. Confirm both devices converge without duplicates or lost edits.

### Completion gate

Two devices converge repeatedly under normal and interrupted connectivity.

## Step 5: Resolve conflicts deterministically

### Work

- Implement the approved conflict policy per record or field.
- Use server versions, not untrusted device clocks, for ordering.
- Preserve a recoverable copy when automatic resolution could discard content.
- Show users a conflict screen only when their decision is meaningful.

### Automated tests

- Simultaneous edits produce the documented result.
- Edit-versus-delete and delete-versus-restore cases are deterministic.
- Notes and transactions are not silently discarded.
- Resolving the same conflict twice is idempotent.

### In-app functional test

1. Take two devices offline and edit the same item differently.
2. Reconnect them in both possible orders.
3. Confirm the same final result each time.
4. Test edit-versus-delete and verify the recovery/history option.

### Completion gate

Every conflict case has a tested result and no infinite sync loop.

## Step 6: Synchronize attachments safely

### Work

- Use private object storage and short-lived authorized access.
- Queue uploads/downloads separately from metadata.
- Verify size, type, owner, and checksum.
- Clean abandoned uploads without deleting referenced files.
- Encrypt especially sensitive exports before upload.

### Automated tests

- Cross-user attachment access is denied.
- Interrupted transfers resume or retry safely.
- Checksum mismatch rejects the file.
- Deleting an item follows the documented retention policy.

### In-app functional test

1. Attach an image on Device A and open it on Device B.
2. Interrupt upload and download, then resume.
3. Sign in as another user and confirm the file is inaccessible.
4. Delete and restore the item according to the retention policy.

### Completion gate

Metadata never claims an attachment is available until its verified object is
accessible to the authorized user.

## Step 7: Add sharing

### Work

- Add invitations and owner/viewer/editor roles.
- Require explicit acceptance and support revocation.
- Enforce permissions in RLS rather than only in the interface.
- Clearly identify shared items and their owner.

### Automated tests

- Viewers cannot edit; editors cannot transfer ownership or bypass restrictions.
- Revocation immediately blocks new access.
- Invitation guessing and reuse fail.
- Sharing cannot expose unrelated items or attachments.

### In-app functional test

1. Share an item with a second account as viewer.
2. Confirm viewing works and editing fails.
3. Upgrade to editor and verify permitted changes synchronize.
4. Revoke access and confirm the item and attachments become inaccessible.

### Completion gate

Server policy tests—not hidden buttons—prove the role boundaries.

## Step 8: Recovery and staged rollout

### Work

- Add sync reset, local export, server restore, and support diagnostics.
- Record redacted metrics for queue age, failures, and conflict frequency.
- Roll out to internal users, then a small beta group, before general release.
- Keep a server-side rollback plan for every migration.

### In-app functional test

1. Seed items locally and remotely, reset sync, and verify safe reconciliation.
2. Restore a test account from backup.
3. Simulate service outage and confirm offline use continues.
4. Verify diagnostics contain IDs and states but no card numbers or notes.

### Completion gate

Beta devices converge with no data loss, cross-user exposure, or unrecoverable
queues during the agreed observation period.

## Definition of done

Cloud sync is complete when it is optional, secure by server policy, reliable
offline, deterministic under conflicts, recoverable, and proven across two or
more physical devices.
