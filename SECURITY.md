# Security

## What the app does on the network
- Joins the bike's Wi-Fi (you do this in iOS Settings).
- Opens TCP ports 10920–10922 on the Wi-Fi interface only, and accepts connections only from the
  dash that answered the probe on port 10930 (or another address on the same /24).
- Listens on 127.0.0.1:10950 (loopback only) so the Mirror extension can hand its video to the app.
- One Internet request, only when "Temperature and weather" is on (default on): roughly every
  15 minutes it asks api.open-meteo.com for the current temperature, sending your position rounded
  to 2 decimal places (about 1 km). No key, no cookies, no identifiers. Turn the option off to stop it.
- No analytics, no accounts, no tracking.

## Data on the phone
- Bike Wi-Fi name and password (from the QR code) are stored in the iOS Keychain, on this device only
  (not synced to iCloud, not restored to another phone).
- Optional dashboard background photo and welcome clip are stored in the app's own folder.
- Location is used for speed and heading on the dashboard and is not stored or sent anywhere.

## Reporting a problem
Open an issue without personal details (Wi-Fi password, HUID, serial numbers). If the report
needs them, say so in the issue and we will agree on a private channel.
