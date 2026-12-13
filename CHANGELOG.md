# Changelog

## 1.7.0
- Seven themes adapted from popular open-source palettes on GitHub: Nord, Dracula, Catppuccin,
  Tokyo Night, Gruvbox, Rosé Pine, One Dark (backgrounds darkened for night riding).
- Sport (motorcycle-style LED bar) is the default layout for new installs.
- QR scanner: the scan frame now sits in the space above the controls, so nothing overlaps on small
  phones; the tap-to-focus marker lands where you tapped.
- Mirror: if the dashboard link is open but the dash hasn't asked for a picture size yet, the
  broadcast waits for it instead of falling back and fighting over the ports.
- Icon: 88 in the middle of an arc gauge with a redline zone. Settings icons are a little larger
  and use the same weight everywhere.
- README rewritten with short section headers.

## 1.6.0
- Mirror no longer freezes the bike. With the dashboard connected, the broadcast hands its video to the
  app over a local (loopback) link and the app sends it down the connection that is already open, so
  the dash never has to reconnect. Ending the broadcast switches straight back to the dashboard.
  Without an open connection the broadcast still connects on its own, as before.
- Two new gauge layouts: Arc (tick-mark speedometer with scale) and Sport (rising LED bar).
- Background styles: solid, gradient, glow, carbon, grid. Three more presets: emerald, arctic, violet.
- My themes: save the current colours as your own theme, long-press to delete.
- The welcome animation no longer shows any text, only the sweep and the unit.
- New icon: arc gauge on a dark screen.
- Wording pass over the Thai and English text; new help topic for the Mirror freeze.

## 1.5.0
- Welcome animation on the bike when it connects: the speed bar sweeps to full and back, then fades
  into the dashboard. It can be previewed and replayed from the dashboard designer, or turned off.
- LED-style speed bar on every layout (the last segments use the alert colour), phone charging state.
- Four new colour presets: neon, carbon, gold, sunset.
- Home screen: one main button (scan, then connect), a "connected" badge, LIVE tag, phone battery tile.
- Animated launch screen. Demo mode removed. Logo removed from the home toolbar.
- Opening the Mirror tab no longer cuts the dashboard; the bike link only stops when the broadcast
  actually starts, and the broadcast retries its ports for a few seconds instead of failing.

## 1.4.0
- Lower latency: frames are rendered and encoded when the dash asks for one, so nothing waits in a queue.
- Speed reads 0 as soon as the bike stops: GPS jitter is filtered, and a lost fix drops to 0 after 2.5 s.
  GPS now runs in navigation mode with no distance filter, so the number follows the bike more closely.
- Tuned video defaults are applied automatically (dashboard 20 fps, keyframe every second). Manual
  overrides moved to Settings › Advanced, with a one-tap "Use recommended".
- Auto-connect: scanning the QR copies the Wi-Fi password and starts connecting; the app keeps looking
  for the dash while there's no Wi-Fi yet and checks again when you come back to it.
- The scanned pairing code (with the Wi-Fi password) is stored in the Keychain, device-only.
- Settings regrouped: Connection, Look, Permissions, Support, Advanced.
- New minimal icon and logo: a plain speed screen.
- CI: actions pinned to commit SHAs, Node 24 versions, release name read from the project version.

## 1.3.0
- Renamed (first MotoScreen, now ZScreen). The bundle id stays `com.motolink.app`, so it installs over older versions
  and keeps its settings. The release file is now `ZScreen.ipa`.
- New icon: TFT dash with a glowing tach arc and 7-segment speed.
- The app font follows the chosen font style (rounded by default) on iOS 16.1+.
- Settings redesigned with icons; Help screen with fixes for common problems; live hints under the
  connection status; step-by-step Mirror instructions; logo in the home screen toolbar.

## 1.2.0
- QR scanner rebuilt for bright TFT screens: starts slightly darker, adjustable camera brightness,
  zoom, tap to focus, close-up focus, torch, scan from a photo or screenshot, paste the link by hand.
- New app icon: a motorcycle TFT dash with a 7-segment speed readout (`design/make_icon.py`).
- Smoother UI: dashboard preview rendered off the main thread and only after changes settle,
  animated status, number transitions, button and screen transitions, haptics on connect / error.
- Mirror uses less battery: frames are dropped before scaling instead of after.
- Clear message when iOS blocks Local Network access.
- Fixes: brightness is restored if the app leaves the foreground while dimmed; GPS stops when
  leaving the Mirror tab without starting a broadcast.

## 1.1.0
- Light, dark and system app theme; Thai and English, switchable in the app.
- Dashboard designer: colour presets and per-colour pickers, three layouts, four font styles,
  km/h or mph, 12/24-hour clock, choose which fields show, speed alert, background photo,
  bottom margin for the bike's own status strip. Live preview.
- New app icon (SVG source in `design/`).
- Mirror: when the phone locks and iOS ends the broadcast, the bike switches to the dashboard.
- Security: listening ports only accept the dash that answered the probe; socket count capped;
  Wi-Fi password never written to the log and expires from the clipboard after 2 minutes.
- Port conflicts now show an error instead of waiting forever.
- Background work trimmed: stats and preview pause when the app is not visible.

## 1.0.0
- Dashboard over EasyConn/Carbit, screen-off software encoder, Mirror broadcast extension,
  in-app demo dash, onboarding and permissions.
