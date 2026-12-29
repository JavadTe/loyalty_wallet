# Loyalty Wallet

[![Flutter checks](https://github.com/JavadTe/loyalty_wallet/actions/workflows/flutter.yml/badge.svg)](https://github.com/JavadTe/loyalty_wallet/actions/workflows/flutter.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

A free, open-source loyalty card wallet for your phone. Keep your shop and
rewards cards in one place, show their barcodes at the checkout, and share them
with your family, **without an account, a server or even an internet
connection**.

> **Project status: early alpha.** Use test data while evaluating the app and
> keep an independent copy of any important card numbers. Storage migrations,
> accessibility work and release hardening are still planned.

## Screenshots

<p align="center">
  <img src="docs/screenshots/home.png" alt="Home screen with a grid of card tiles" width="240">
  &nbsp;
  <img src="docs/screenshots/card.png" alt="A card showing its barcode and notes" width="240">
  &nbsp;
  <img src="docs/screenshots/manage.png" alt="The card's Manage list: edit, notes, share, delete" width="240">
</p>

*All cards shown are test data.*

## Why Loyalty Wallet?

- **Your cards stay on your phone.** No account, no analytics, no ads, no
  cloud. Cards are kept in the operating system's secure storage.
- **Family sharing that works offline.** Send a card (or all of them) as a
  small encrypted file by any route: a messaging app, email, Bluetooth, a USB
  stick. Only someone who also knows the passphrase can open it.
- **Honest and simple.** Cards are shown as clean colour tiles with a monogram.
  The app ships no retailer logos, so there are no trademark problems.

## Features

- Add, edit and delete loyalty cards, with notes.
- Scan a barcode with the camera, or type the number in by hand (letters and
  digits are allowed).
- Show the card as a barcode: Code 128, EAN-13, UPC, QR, PDF417, Aztec and
  more.
- Pick a colour for each card, or let the app choose one for well-known stores.
- Share one card or the whole wallet as a passphrase-encrypted `.lwallet` file
  through the system share sheet, and import such files.
- Optional personal API key, saved in secure storage (not connected to any
  service yet).

## Sharing cards with family

1. Open a card and choose **Share card**, or use the two-arrows menu at the top
   of the home screen and choose **Share all cards**.
2. Choose a passphrase of at least 8 characters. Longer is better.
3. Send the `.lwallet` file with any app you like.
4. Tell the other person the passphrase through a **different** channel.
5. They open Loyalty Wallet, choose **Import cards**, pick the file and type
   the passphrase. Cards they already have are skipped.

The file is encrypted on your phone with AES-256-GCM, using a key derived from
your passphrase with PBKDF2-HMAC-SHA256 (200,000 iterations). Nothing is
uploaded by the app. A lost passphrase cannot be recovered.

## Platform support

| Platform | Status |
| --- | --- |
| Android | Primary target |
| iOS | Primary target (needs a Mac to build) |
| Windows, macOS, Linux, web | Development targets only; secure storage and API-key entry are not fully supported |

Camera scanning needs a real, camera-enabled Android or iOS device.

## Getting started

Install the stable [Flutter SDK](https://docs.flutter.dev/get-started/install),
then:

```sh
git clone https://github.com/JavadTe/loyalty_wallet.git
cd loyalty_wallet
flutter pub get
flutter run
```

Before opening a pull request, run:

```sh
dart format lib test
flutter analyze
flutter test
```

The automated tests use fakes and do not access a real camera or secure
keystore.

## Code map

| File | What it does |
| --- | --- |
| `lib/main.dart` | App start-up, home screen, loading and saving, share and import |
| `lib/loyalty_card.dart` | The card data model and its JSON form |
| `lib/card_storage.dart` | Secure storage behind a small interface (easy to fake in tests) |
| `lib/card_share.dart` | Encrypted card files: encode, decode, import rules |
| `lib/share_dialogs.dart` | Passphrase and import-preview dialogs |
| `lib/add_card_screen.dart` | Add and edit a card, barcode format and colour picker |
| `lib/card_detail_screen.dart` | Card view with the barcode, notes, share and delete |
| `lib/scanner_screen.dart` | Camera barcode scanner |
| `lib/brand_helper.dart`, `lib/store_brand.dart` | Known store names and their colours |
| `lib/brand_logo.dart` | Text and monogram tile shown on each card |
| `lib/api_*.dart` | Optional personal API key storage and settings screen |
| `test/` | Unit and widget tests |

## Privacy and security

- Card details and API keys are never committed to this repository.
- The app has no analytics, advertising or cloud synchronisation.
- Android and iOS use their operating-system secure-storage facilities.

See [PRIVACY.md](PRIVACY.md) and [SECURITY.md](SECURITY.md) for the current
security boundaries and how to report a vulnerability.

## Roadmap

- [Product roadmap](docs/PRODUCT_ROADMAP.md)
- [Encrypted SQLite migration](docs/ENCRYPTED_SQLITE_PROJECT.md)
- [Valuable wallet features](docs/VALUABLE_FEATURES_PROJECT.md)
- [Cloud synchronisation (optional, future)](docs/CLOUD_SYNC_PROJECT.md)
- [Production quality](docs/PRODUCTION_QUALITY_PROJECT.md)

## Help wanted

New contributors are very welcome. Good places to start:

- Make the barcode screen brighter and keep the screen awake while it is shown.
- Treat the same number at two *different* stores as two different cards
  (today a repeated member number is treated as a duplicate).
- Open a received `.lwallet` file directly from the share sheet or file manager
  (Android intent filter, iOS document type).
- Biometric or PIN lock for the app.
- Import Apple Wallet `.pkpass` cards.
- Accessibility review: screen readers, large text, contrast.
- Translations and localisation.
- Tidy-ups: merge the duplicated barcode-format mapping in
  `card_detail_screen.dart` into `loyalty_barcode_format.dart`, remove unused
  card fields, and improve the home grid performance for very large wallets.
- Screenshots for this README.

Check the open issues, or open one to say what you would like to work on.

## Android release signing

Release builds intentionally fail when signing credentials are missing. Before
running `flutter build apk --release`, set these environment variables locally:

- `LOYALTY_KEYSTORE_PATH`
- `LOYALTY_KEYSTORE_PASSWORD`
- `LOYALTY_KEY_ALIAS`
- `LOYALTY_KEY_PASSWORD`

Keep the keystore and passwords outside the repository. Common key, credential
and environment-file names are ignored as an additional safeguard.

## Contributing

Contributions are welcome while the repository is in alpha. Read
[CONTRIBUTING.md](CONTRIBUTING.md) and the
[Code of Conduct](CODE_OF_CONDUCT.md) before submitting a change. Do not add
brand logos, copied artwork, production card numbers or credentials without
clear permission and provenance.

This project is not affiliated with or endorsed by any retailer named in the
app. Retailer names and trademarks belong to their respective owners.

## License

Source code is available under the [MIT License](LICENSE).
