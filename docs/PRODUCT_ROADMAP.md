# Loyalty Wallet Product Roadmap

The product should be delivered in this order because each project depends on
the safety and data guarantees established by the previous one.

## Project 1: Encrypted SQLite foundation

[Project plan](ENCRYPTED_SQLITE_PROJECT.md)

Creates permanent IDs, an encrypted relational database, safe migration,
repository boundaries, diagnostics, backup, and recovery.

## Project 2: Valuable wallet features

[Project plan](VALUABLE_FEATURES_PROJECT.md)

Adds wallet-item types, expiry reminders, balances and transactions,
organization, attachments, image scanning, dark mode, and device authentication.

## Project 3: Cloud synchronization

[Project plan](CLOUD_SYNC_PROJECT.md)

Adds optional accounts, protected PostgreSQL storage, offline synchronization,
conflict handling, attachment sync, sharing, and cloud recovery.

## Project 4: Production quality

[Project plan](PRODUCTION_QUALITY_PROJECT.md)

Adds release gates, integration testing, security/privacy hardening,
accessibility, performance budgets, automated delivery, store readiness, and a
staged rollout.

## Cross-project rule

A later project may be prototyped, but it must not become the production source
of user data until the preceding project's completion gates pass. Production
quality work begins early and continues throughout; Project 4 is the final
qualification and release program, not the first time quality is considered.
