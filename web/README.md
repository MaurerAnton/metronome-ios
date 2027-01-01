<!-- SPDX-License-Identifier: GPL-3.0-only -->
# Metronome Web PWA

Installable offline Progressive Web App (PWA) port of **Metronome** (`Kr0oked/Metronome`, `GPL-3.0-only`).

## Features

- Sample-accurate Web Audio beat-grid engine using the real upstream 12 WAV sound files (Hard beep, Soft beep, Synth drum, Pluck)
- Tempo 30–252 BPM with Italian tempo markings, slider, ±1 / ±10 steppers, and 5-second rolling Tap Tempo
- 1–8 beats per bar with interactive circular beat dots, tap-to-toggle silent gaps, 1–4 subdivisions, and Emphasize First Beat
- Full settings persistence (`localStorage`), Follow System / Light / Dark themes, GPLv3 & third-party license browser
- Installable standalone PWA with offline Service Worker cache

## Development & Verification

```bash
cd web
npm ci
npm run typecheck
npm run test -- --run --coverage
npm run build
npm run test:e2e
```

```bash
python3 tools/web_tidy.py --spdx GPL-3.0-only --max-swift-loc 3807 --min-ratio 0.55
```
