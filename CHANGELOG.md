# Changelog

All notable changes to Loyalty Wallet are listed here, newest first. The
numbers are pull requests on GitHub.

## 1.3.0

### Added
- App lock: ask for the phone's PIN, pattern or fingerprint when the app opens
  or comes back after 30 seconds away. It is off until you turn it on in
  Settings. (#61)
- Backup reminder. (#61)
- Back up all cards to one encrypted file from Settings. (#57)
- Open a `.lwallet` file straight from the phone's share sheet on Android. (#56)
- Pin up to 2 favourite cards. They sit under a "Favourites" heading, with the
  rest under "My Cards" from A to Z. (#59, #62, #63)

### Changed
- Card and backup files now use 600,000 PBKDF2 rounds (was 200,000) and need a
  passphrase of at least 12 characters (was 8). Files made earlier still open.
  (#73, closes #69)
- Dark mode colour fixes. (#65)
- Contributing wording. The licence stays MIT. (#64)

### Under the hood
- Updated for Flutter 3.50: Android Gradle Plugin, Gradle and Kotlin (#66, #68)
  and the standalone `material_ui` package (#67). CI now uses Flutter 3.50.4.
- New test that a logo that fails to load keeps the store initials. (#72)

## 1.2.0

See pull request #58.
