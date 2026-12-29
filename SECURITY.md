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
- A compromised or unlocked device, malicious keyboard, rooted/jailbroken
  operating system, screen capture, or modified application can bypass normal
  app protections.
- The app has not received an independent security audit.
