# Security policy

## Supported versions

Loyalty Wallet is in early alpha. Security fixes are applied only to the latest
revision of `main`; no released version is currently supported.

## Report a vulnerability

Please use GitHub's **Report a vulnerability** option in the repository's
Security tab. Do not open a public issue containing a vulnerability, API key,
card number, personal information, or exploit details.

Include the affected platform, app revision, reproduction steps, impact, and
any suggested fix. Remove real secrets and personal data from screenshots and
logs.

If a credential may have been exposed, revoke or rotate it immediately. Removing
it from the latest commit is not enough because Git history and forks may retain
copies.

## Current security boundaries

- Cards and personal API keys use platform-backed secure storage on supported
  mobile platforms.
- The application does not currently provide cloud backup or synchronization.
- The app makes no network requests unless you save your own logo.dev key. With
  a key it asks logo.dev for store logos using each store's website address, so
  logo.dev can see which stores you have cards for.
- Before a logo.dev key is saved, the app sends it to logo.dev once to check it
  works, with a 10-second limit. The key is sent only to logo.dev over HTTPS and
  is never logged. A secret key (`sk_`) is refused and never sent.
- Shared card files (`.lwallet`) are encrypted with AES-256-GCM using a key
  derived from the sender's passphrase with PBKDF2-HMAC-SHA256. Their strength
  depends on the passphrase: anyone who has both the file and the passphrase can
  read the cards and notes, and a short or guessable passphrase can be
  brute-forced. The app cannot revoke a file once it has been sent.
- A compromised or unlocked device, malicious keyboard, rooted/jailbroken
  operating system, screen capture, or modified application can bypass normal
  app protections.
- The app has not received an independent security audit.
