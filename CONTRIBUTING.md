# Contributing

Thank you for helping improve Loyalty Wallet. The project is in early alpha, so
small, focused pull requests with tests are easiest to review.

## Development workflow

1. Create a branch from the latest `main`.
2. Make one focused change and update tests and documentation with it.
3. Format and validate the project:

   ```sh
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze
   flutter test
   flutter build apk --debug
   ```

4. Open a pull request and complete its checklist.

## Security and private data

Never commit API keys, tokens, passwords, signing files, real loyalty-card
numbers, personal information, or production configuration. Use obvious test
values in fixtures. If sensitive data is committed accidentally, stop sharing
it, rotate the credential, and follow [SECURITY.md](SECURITY.md).

## Assets and trademarks

Do not add retailer logos, fonts, photos, icons, or other copied assets unless
their redistribution terms are documented in the pull request and in a notice
file. Prefer original, generic UI and text labels. A publicly visible image is
not automatically licensed for reuse.

## Code and tests

- Keep storage, scanning, and UI logic testable through injected interfaces.
- Add regression tests for bug fixes and functional tests for user-visible work.
- Preserve existing stored data unless a documented migration is included.
- Explain platform-specific behaviour and test Android/iOS changes where
  practical.

By contributing, you agree that your contribution is licensed under the MIT
License that covers this repository.
