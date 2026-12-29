# SPDX-License-Identifier: GPL-3.0-only
# Metronome iOS — Native Swift/SwiftUI Port

[![CI](https://github.com/MaurerAnton/metronome-ios/actions/workflows/ci.yml/badge.svg)](https://github.com/MaurerAnton/metronome-ios/actions/workflows/ci.yml)
[![License: GPL-3.0-only](https://img.shields.io/badge/License-GPL--3.0--only-blue.svg)](LICENSE)

Native iOS port of [Kr0oked/Metronome](https://github.com/Kr0oked/Metronome) by Philipp Bobek, built with Swift, SwiftUI, Combine, and a sample-accurate `AVAudioEngine` / `AVAudioSourceNode` DSP metronome engine.

## Features

- **Sample-accurate 48 kHz mono PCM playback** using `AVAudioEngine` + `AVAudioSourceNode` with 100 ms lead-in silence and beat-grid-anchored tick periods so live tempo/subdivision/beat changes never drift.
- **All 4 authentic sound banks** bundled verbatim from upstream `res/raw/*.wav`: Hard beep (`square_wave`), Soft beep (`sine_wave`), Synth drum (`risset_drum`), and Pluck (`pluck`), each with strong, weak, and subdivision samples (12 WAV assets).
- **Adjustable beats (1–8), subdivisions (1–4), silent gap ticks, and tempo (30–252 BPM)** with sliders, direct numeric entry with validation feedback, +/- stepper buttons (1 BPM tap, 10 BPM long press), and Italian tempo markings (*Largo* through *Prestissimo*).
- **Tap tempo** over a rolling 5-second tap window with clamping to valid tempo bounds.
- **Real-time beat visualization** with circular beat dots, gap outline styling, and synchronized tick blinking; tap any beat to toggle silent gaps.
- **Background audio playback** with Lock Screen / Control Center Now Playing metadata and remote pause/stop controls via `MPNowPlayingInfoCenter` and `MPRemoteCommandCenter`.
- **Keep screen on** while playing (`UIApplication.shared.isIdleTimerDisabled`).
- **Adaptive portrait and landscape layouts** with scalable `ViewThatFits` controls and accessibility-friendly button sizing.
- **Full Settings screen**: Emphasize first beat, Sound choice, Theme (Follow system / Light / Dark), About section, GNU GPLv3 license viewer, and third-party license browser.
- **100% persistent settings** via `UserDefaultsSettingsRepository` with debounced writes and automatic flush on backgrounding.

## Architecture

- `Sources/MetronomeCore/` — Pure Swift core library: domain types (`Beats`, `Subdivisions`, `Gaps`, `Tempo`, `TempoMarking`, `Tick`, `Sound`, `AppNightMode`), `MetronomeCalculations`, `MetronomeRenderState`, `SoundLoader`, `SoundProvider`, `AVAudioEngineMetronomeService`, `UserDefaultsSettingsRepository`, `LicenseRepository`, `TapTempoCalculator`, `AppViewModel`, `MetronomeViewModel`.
- `Sources/MetronomeApp/` — SwiftUI app shell, `AppTheme`, `RootView`, `MetronomeScreen`, `MetronomeContentView`, `TickVisualizationView`, `SettingsScreen`, and `LicenseViews`.
- `Resources/Sounds/` — All 12 WAV tick assets copied directly from upstream.
- `Resources/Licenses/` — Bundled GPL-3.0, Apache-2.0, BSD-3-Clause, and LGPL/GPL license texts.
- `Tests/MetronomeTests/` — Comprehensive XCTest suite covering all upstream unit tests plus DSP/synthesis verification.
- `UITests/MetronomeUITests/` — End-to-end XCUITest UI suite.

## Build & Test

Requires macOS with Xcode 16+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
xcodegen generate
xcodebuild test -project Metronome.xcodeproj -scheme Metronome -destination 'platform=iOS Simulator,name=iPhone 16'
```

Repository hygiene and LOC parity check:

```sh
python3 tools/tidy.py --spdx GPL-3.0-only --upstream-loc 4854 --min-ratio 0.65
```

## License

GNU General Public License v3.0 only (`GPL-3.0-only`). See [LICENSE](LICENSE) and [NOTICE](NOTICE).
