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
  The app ships no retailer logos, so there are no trademark problems. If you
  want logos on your own phone, you can add your own logo.dev key (see below).

## Features

- Add, edit and delete loyalty cards, with notes.
- Each card has a **card number**, which is drawn as the barcode, and an
  optional **member number** for stores that print both. The member number is
  shown under the barcode with its own Copy button and is saved and shared with
  the card.
- Every card has a random ID that stays the same when you edit, save, share or
  restore it. Cards saved by an earlier version get one the first time the
  updated app starts. This groundwork is for syncing cards with a home server
  later.
- Scan a barcode with the camera, or type the number in by hand (letters and
  digits are allowed).
- Show the card as a barcode: Code 128, EAN-13, UPC, QR, PDF417, Aztec and
  more.
- Pick a colour for each card, or let the app choose one for well-known stores.
- Cards are listed from A to Z. Tap the star on a card (or choose **Add to
  favourites** in its Manage list) to pin it. You can pin up to two. Pinned
  cards sit under their own **Favourites** heading (with a grey count such as 1/2), with the rest below under
  **My Cards**.
  Pins stay on your own phone: sharing or backing up cards does not carry them.
  Searching lists the matches from A to Z.
- Settings: full brightness and a screen that stays awake while a card is open,
  so the barcode can be scanned at the till, a System, Light or Dark theme, a
  text size that changes straight away (it is added to your phone's own text
  size and never grows past a safe limit, so cards and lists stay tidy), and an
  About section with the app version and open source licences.
- Share one card or the whole wallet as a passphrase-encrypted `.lwallet` file
  through the system share sheet, and import such files.
- Optional store logos: save your own logo.dev publishable key in the app and
  logos are fetched from logo.dev by each store's website address. The key is
  kept in secure storage on your phone only. Without a key the app makes no
  network requests.
- Key check: when you save a key, the app first asks logo.dev for one logo to
  make sure the key works, with a loading screen and a 10-second limit. A
  rejected key is not saved. If logo.dev cannot be reached, you can choose
  "Save without checking".

## Store logos (optional)

1. Create a free account at [logo.dev](https://www.logo.dev) and copy your
   **publishable** key (it starts with `pk_`). Never use the secret key
   (`sk_`); the app refuses it.
2. Do not add website or domain restrictions to the key. A phone app has no
   website, so a restricted key is rejected.
3. In the app, open the key screen from the home screen (the "Personal API
   settings" button, Android and iOS only), paste the key and tap **Save key**.
4. Each family phone needs its own key entry. Keys are not shared in
   `.lwallet` files and are never stored in this repository.

Only the store's website address and your key are sent to logo.dev, over
HTTPS. logo.dev can therefore see which stores you have cards for, but not
your card numbers or barcodes. Remove the key in the same screen to turn logos
off again.

## Sharing cards with family

1. Open a card and choose **Share card**, or use the two-arrows menu at the top
   of the home screen and choose **Share all cards**.
2. Choose a passphrase of at least 12 characters. A few words in a row
   work well, and longer is better.
3. Send the `.lwallet` file with any app you like.
4. Tell the other person the passphrase through a **different** channel.
5. On Android they can tap the file in their messages, email or file manager
   and choose Loyalty Wallet, or open Loyalty Wallet, choose **Import cards**
   and pick the file. On iPhone and iPad they use **Import cards** for now.
   They then type the passphrase. A file that is not a Loyalty Wallet card
   file is refused before the passphrase is asked for.
6. The app opens a **Review cards** screen before anything is added. New cards
   are ticked, so you can untick any you do not want. If you already have a
   card for the same store with a different number, you choose for each one:
   **Update** (replaces the number, keeps your notes and colour), **Keep both**
   or **Skip**. Cards whose number you already have are skipped.

Received files are treated as untrusted. They are read as plain data only:
text is cleaned of hidden and control characters, lengths are limited, a file
may hold at most 500 cards, and nothing in a file is ever run or opened. The
passphrase proves the file was not changed after it was made; it does not prove
who made it, so only import files from people you trust.

## Backing up your cards

Open **Settings > Back up cards**, choose a passphrase and pick where to save
the file (Drive, your Downloads folder, a USB drive, and so on). It is the same
encrypted `.lwallet` file used for sharing, named with the date, for example
`loyalty-wallet-backup-2026-12-31.lwallet`. Settings shows when you last backed
up. **Restore from backup** opens the same Review cards screen as a received
file, so nothing is added until you choose, and cards you already have are never
deleted. A lost passphrase cannot be recovered, so keep it somewhere safe and
away from the backup file. Nothing is uploaded by the app.

If you have cards and have never backed up (or the last backup is over 30 days
old), the home screen shows a reminder with **Back up now** and **Later**
(which hides it for a week). Turn it off in **Settings > Backup reminder**.

## App lock

Turn on **Settings > Lock the app** to ask for your fingerprint, face or phone
PIN, pattern or password when the app opens and when you come back to it after
30 seconds or more. It uses your phone's own lock, so the app never sees or
stores a fingerprint, face or PIN. It is off by default, and it is switched on
only after you pass the check once. If your phone has no screen lock set up,
the lock cannot be turned on. This stops someone who picks up your unlocked
phone from opening your cards; it does not change how the card file is
encrypted.

A card number can be used by only one card, whichever store it is for. This
stops the same number being pasted into a second card by mistake. Adding or
editing a card with a number that is already in the wallet is refused, and the
message names the store that uses it. Importing a file skips any card whose
number is already in the wallet. The optional member number is not checked.

The file is encrypted on your phone with AES-256-GCM, using a key derived from
your passphrase with PBKDF2-HMAC-SHA256 (600,000 iterations; files made
earlier with 200,000 still open). Nothing is uploaded by the app. A lost passphrase cannot be recovered.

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
| `lib/card_id.dart` | Makes the random card IDs |
| `lib/wallet_snapshot.dart` | All cards plus a version counter and time (for sync later) |
| `lib/card_storage.dart` | Secure storage behind a small interface (easy to fake in tests) |
| `lib/card_share.dart` | Encrypted card files: encode, decode, import rules |
| `lib/backup.dart` | Saving an encrypted backup file, the last-backup wording and the reminder rule |
| `lib/app_lock.dart` | The app lock screen and the phone-lock check |
| `lib/incoming_file.dart` | Receives a card file opened from another app (Android) |
| `lib/share_dialogs.dart` | Passphrase and import-preview dialogs |
| `lib/add_card_screen.dart` | Add and edit a card, barcode format and colour picker |
| `lib/card_detail_screen.dart` | Card view with the barcode, notes, share and delete |
| `lib/scanner_screen.dart` | Camera barcode scanner |
| `lib/brand_helper.dart`, `lib/store_brand.dart` | Known store names and their colours |
| `lib/brand_logo.dart` | Text and monogram tile shown on each card |
| `lib/api_*.dart` | Optional logo.dev key storage and settings screen |
| `lib/app_settings.dart`, `lib/settings_screen.dart` | Settings: brightness, keep awake, theme, text size |
| `lib/app_palette.dart` | Light and dark colours |
| `lib/keep_awake.dart` | Keeps the screen on while a card is open |
| `lib/app_version.dart` | Reads the app version for the About section |
| `lib/logo_key_checker.dart` | Checks a logo.dev key with a timeout before it is saved |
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

## Ideas and feedback

Ideas and bug reports are very welcome. Things still to do include:

- Open a received `.lwallet` file directly on iPhone and iPad (an iOS document
  type; Android already does this).
- Import Apple Wallet `.pkpass` cards.
- A review of dark mode colours.
- Accessibility review: screen readers, large text, contrast.
- Translations and localisation.
- Screenshots for this README.

Check the open issues, or open a new one to share an idea or report a problem.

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

This is a personal project. Issues and ideas are welcome, and code changes are
accepted at the owner's discretion, so please open an issue first. Read
[CONTRIBUTING.md](CONTRIBUTING.md) and the
[Code of Conduct](CODE_OF_CONDUCT.md) before submitting a change. Do not add
brand logos, copied artwork, production card numbers or credentials without
clear permission and provenance.

This project is not affiliated with or endorsed by any retailer named in the
app. Retailer names and trademarks belong to their respective owners.

## License

Source code is available under the [MIT License](LICENSE).
