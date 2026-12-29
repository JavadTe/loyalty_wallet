# Loyalty Wallet

An offline-first Flutter app for storing loyalty cards and showing their
barcodes. Card data and optional personal API credentials stay on the device
and are protected with platform-backed secure storage.

> **Project status:** early alpha. Use test data while evaluating the app and
> keep an independent copy of any important card numbers. Storage migrations,
> accessibility work, and release hardening are still planned.

## Features

- Add, edit, and delete loyalty cards.
- Scan common barcode formats with the phone camera.
- Display saved card numbers as barcodes.
- Share cards with family as a passphrase-encrypted `.lwallet` file through the
  system share sheet, and import such files, with no account or internet needed.
- Persist cards using encrypted, platform-backed storage.
- Save an optional personal API key through an in-app secure entry screen.
- Run without a cloud account or background synchronization.

The app does not include third-party service credentials. The personal API key
field is generic and is not connected to a remote service yet.

## Privacy and security

- Card details and personal API keys are not committed to this repository.
- The app does not contain analytics, advertisements, or cloud synchronization.
- API keys entered in the app are never displayed again after saving.
- Android and iOS use their operating-system secure-storage facilities.
- Desktop and web are development targets; secure API-key entry is intentionally
  hidden there until their security behaviour is fully supported and tested.

See [PRIVACY.md](PRIVACY.md) and [SECURITY.md](SECURITY.md) for the current
security boundaries and reporting process.

## Run locally

Install the stable Flutter SDK, then run:

```sh
flutter pub get
flutter run
```

Before opening a pull request, run:

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

Camera scanning requires a physical or camera-enabled Android/iOS device. The
automated tests use fakes and do not access a real camera or secure keystore.

## Project plans

- [Product roadmap](docs/PRODUCT_ROADMAP.md)
- [Encrypted SQLite migration](docs/ENCRYPTED_SQLITE_PROJECT.md)
- [Valuable wallet features](docs/VALUABLE_FEATURES_PROJECT.md)
- [Cloud synchronization](docs/CLOUD_SYNC_PROJECT.md)
- [Production quality](docs/PRODUCTION_QUALITY_PROJECT.md)

Each project document includes functional acceptance tests for its stages.

## Android release signing

Release builds intentionally fail when signing credentials are missing. Before
running `flutter build apk --release`, set these environment variables locally:

- `LOYALTY_KEYSTORE_PATH`
- `LOYALTY_KEYSTORE_PASSWORD`
- `LOYALTY_KEY_ALIAS`
- `LOYALTY_KEY_PASSWORD`

Keep the keystore and passwords outside the repository. Common key, credential,
and environment-file names are ignored as an additional safeguard.

## Contributing

Contributions are welcome while the repository is in alpha. Read
[CONTRIBUTING.md](CONTRIBUTING.md) before submitting a change. Do not add brand
logos, copied artwork, production card numbers, or credentials without clear
permission and provenance.

This project is not affiliated with or endorsed by any retailer named in the
app. Retailer names and trademarks belong to their respective owners.

## License

Source code is available under the [MIT License](LICENSE).
