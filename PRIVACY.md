# Privacy

Loyalty Wallet is designed to work locally. The app does not currently include
accounts, advertising, analytics, telemetry, or cloud synchronization.

## Data stored on the device

The app may store loyalty-card names, member numbers, barcode formats, notes,
store-domain metadata, and an optional personal API key. Supported mobile
platforms place sensitive values in operating-system-backed secure storage.

## Camera

Camera access is requested only when the user opens barcode scanning. Frames are
processed for barcode recognition and are not intentionally saved or uploaded by
this application.

## Network use

The current app does not send card data or the optional API key to a service.
Future cloud or API features must update this notice and ask for appropriate
consent before release.

Uninstalling the app normally removes its local data, subject to operating-system
backup and secure-storage behaviour. This alpha software does not yet include a
full-wallet backup or account-based deletion process.

You can share cards with other people by creating a card file. The file is
encrypted on the device with a passphrase you choose (AES-256-GCM, key derived
with PBKDF2) before it is handed to the operating system's share sheet. The app
does not upload the file or the passphrase anywhere; how the file travels
depends on the app you choose to send it with. Anyone who has both the file and
the passphrase can read the cards, including any notes, so send the passphrase
separately and use a long one. A lost passphrase cannot be recovered.
