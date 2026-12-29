<!-- SPDX-License-Identifier: GPL-3.0-only -->
# Parity Matrix — Metronome (Android -> iOS)

Upstream repository: `Kr0oked/Metronome` at commit `17d91b8` (`GPL-3.0-only`).
Target repository: `MaurerAnton/metronome-ios` (`GPL-3.0-only`).

## 1. Domain Model & Data Layer

| Upstream File | iOS Counterpart | Parity Notes |
| --- | --- | --- |
| `data/Beats.kt` | `Sources/MetronomeCore/Data/Beats.swift` | Exact bounds 1...8, default 4, validation error parity. |
| `data/Subdivisions.kt` | `Sources/MetronomeCore/Data/Subdivisions.swift` | Exact bounds 1...4, default 1, validation error parity. |
| `data/Gaps.kt` | `Sources/MetronomeCore/Data/Gaps.swift` | Sorted set semantics, `toggle`, serialization `"2,4"` parity, validation 1...8. |
| `data/Tempo.kt` | `Sources/MetronomeCore/Data/Tempo.swift` | Exact bounds 30...252, default 80, computed `marking`, clamping helper. |
| `data/TempoMarking.kt` | `Sources/MetronomeCore/Data/TempoMarking.swift` | All 8 Italian markings with exact BPM range boundaries (60/66/76/108/120/168/200). |
| `data/Tick.kt` | `Sources/MetronomeCore/Data/Tick.swift` | `beat`, `type`, `gap` with range validation. |
| `data/TickType.kt` | `Sources/MetronomeCore/Data/TickType.swift` | `strong`, `weak`, `sub`. |
| `data/Sound.kt` | `Sources/MetronomeCore/Data/Sound.swift` | All 4 sounds (`square_wave`, `sine_wave`, `risset_drum`, `pluck`), fallback to `squareWave`. |
| `data/AppNightMode.kt` | `Sources/MetronomeCore/Data/AppNightMode.swift` | `followSystem`, `no` (Light), `yes` (Dark), fallback to `followSystem`. |
| `data/PreferenceChoice.kt` | `Sources/MetronomeCore/Data/PreferenceChoice.swift` | Protocol for enum choices. |
| `settings/PreferenceConstants.kt` | `Sources/MetronomeCore/Settings/PreferenceConstants.swift` | Exact keys and string preference values. |

## 2. Domain Calculations & Audio Engine

| Upstream File | iOS Counterpart | Parity Notes |
| --- | --- | --- |
| `domain/MetronomeCalculations.kt` | `Sources/MetronomeCore/Domain/MetronomeCalculations.swift` | `SAMPLE_RATE_IN_HZ = 48000`, `TickPosition`, `getCurrentBeat`, `getCurrentTickType`, `isGap`, `calculateBeatSize`, `calculateSubdivisionOffset`, `getNextSubdivisionIndex`, `calculateFramesUntilNextTick`, `getNextTickPosition`, `getNextBeatInBar`. |
| `domain/Metronome.kt` | `Sources/MetronomeCore/Audio/MetronomeRenderState.swift`, `Sources/MetronomeCore/Domain/Metronome.swift`, `Sources/MetronomeCore/Audio/AVAudioEngineMetronomeService.swift` | 4800-frame (100 ms) lead-in silence, 8000-frame silence chunking, beat-grid anchoring, gap beat skipping, sample-accurate `AVAudioSourceNode` rendering, `AVAudioSession.playback`, interruption/route change handling. |
| `audio/SoundLoader.kt` | `Sources/MetronomeCore/Audio/SoundLoader.swift` | Exact `data` chunk marker scan + 8-byte header skip + little-endian IEEE 754 float PCM decoding. |
| `audio/SoundProvider.kt` | `Sources/MetronomeCore/Audio/SoundProvider.swift` | Preloads all 12 bundled WAV samples at init; serves by `(TickType, Sound)`. |
| `audio/SoundNotLoadedException.kt` | `Sources/MetronomeCore/Audio/SoundNotLoadedException.swift` | Matching message and error type. |
| `res/raw/*.wav` (12 files) | `Resources/Sounds/*.wav` (12 files) | All 12 WAV files copied byte-for-byte from upstream. |
| `MetronomeService.kt` | `Sources/MetronomeCore/Audio/AVAudioEngineMetronomeService.swift` | Implements `MetronomeServiceProtocol` (`IMetronomeService`), tick/refresh publishers, Now Playing metadata, remote pause/stop handlers. |
| `MetronomePlayer.kt` | `Sources/MetronomeCore/Audio/AVAudioEngineMetronomeService.swift` | `MPNowPlayingInfoCenter` + `MPRemoteCommandCenter` pause/stop/togglePlayPause while playing. |

## 3. Persistence & State Management

| Upstream File | iOS Counterpart | Parity Notes |
| --- | --- | --- |
| `settings/SettingsRepository.kt` | `Sources/MetronomeCore/Settings/SettingsRepository.swift` | Full protocol with Combine publishers and synchronous snapshot accessors. |
| `settings/DataStoreSettingsRepository.kt` | `Sources/MetronomeCore/Settings/UserDefaultsSettingsRepository.swift` | Persistent storage with exact keys, defaults, gap CSV format, and validation fallback. |
| `ui/AppViewModel.kt` | `Sources/MetronomeCore/ViewModels/AppViewModel.swift` | Night mode state with 1-second debounced persistence. |
| `ui/metronome/MetronomeViewModel.kt` | `Sources/MetronomeCore/ViewModels/MetronomeViewModel.swift` | All state, setters, `changeTempo`, 5-second rolling `tapTempo`, `startStop`, service binding (push when idle, pull when playing, cancel old subscriptions on reconnect), 1-second debounced persistence. |

## 4. Licenses

| Upstream File | iOS Counterpart | Parity Notes |
| --- | --- | --- |
| `licenses/LicenseRepository.kt` | `Sources/MetronomeCore/Licenses/LicenseRepository.swift` | Manual Material Symbols override, URL-to-bundled-text mapping (`license_apache_2_0.txt`, `license_bsd_3_clause.txt`, `license_lgpl_gpl_3_0.txt`), OSS metadata parser (`offset:length name`), app GPL-3.0 text. |
| `res/raw/license_*.txt` (4 files) | `Resources/Licenses/*.txt` (4 files) | Bundled verbatim from upstream. |

## 5. UI & Interaction Parity

| Upstream File | iOS Counterpart | Parity Notes |
| --- | --- | --- |
| `MainActivity.kt` | `Sources/MetronomeApp/MetronomeApp.swift` | App entry point, `isIdleTimerDisabled` while playing, settings flush on background. |
| `ui/MainContent.kt` | `Sources/MetronomeApp/Views/RootView.swift` | Navigation routes: metronome, settings, app license, third-party licenses, library license detail; theme resolution (Follow system / Light / Dark). |
| `ui/theme/Color.kt`, `Theme.kt`, `dimens.xml` | `Sources/MetronomeApp/Theme/AppTheme.swift` | Exact light/dark Material 3 teal color palette hex values and responsive dimension metrics. |
| `ui/metronome/MetronomeScreen.kt` | `Sources/MetronomeApp/Views/MetronomeContent.swift` | Top bar title, Settings button, connecting indicator, content test identifier. |
| `ui/metronome/MetronomeContent.kt` | `Sources/MetronomeApp/Views/MetronomeContent.swift` | Portrait & landscape layouts, 1/2-row beat visualization, adaptive `ViewThatFits` control sections, Beats/Subdivisions/Tempo sliders + numeric entry fields with error state, Start/Stop, Tap Tempo (with haptic), +/- tempo buttons with long-press (+/-10 BPM). |
| `ui/metronome/TickVisualization.kt` | `Sources/MetronomeApp/Views/TickVisualization.swift` | Circular non-gap dots, stroked gap dots, blinking synchronized to non-sub ticks, tap to toggle gap with haptic feedback. |
| `ui/settings/SettingsScreen.kt` | `Sources/MetronomeApp/Views/SettingsScreen.swift` | Emphasize first beat toggle, Sound row + dialog, Theme row + dialog, About section (Author Philipp Bobek, GPLv3 license, Third-party licenses, Source code GitHub link, Version). |
| `ui/settings/SingleChoiceDialog.kt` | `Sources/MetronomeApp/Views/SettingsScreen.swift` (`SingleChoiceDialogView`) | Radio-button single-choice sheet with Cancel button. |
| `ui/licenses/ThirdPartyLicensesScreen.kt`, `LicenseScreen.kt` | `Sources/MetronomeApp/Views/LicenseViews.swift` | Scrollable monospace license text viewer and searchable third-party library list. |
| `res/mipmap-*/ic_launcher*.webp` | `Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` | 1024x1024 app icon matching upstream teal palette and metronome silhouette. |

## 6. Test Parity

| Upstream Test File | iOS Test Counterpart | Coverage |
| --- | --- | --- |
| `BeatsTest.kt` | `Tests/MetronomeTests/Data/BeatsTest.swift` | Default/min/max/validation bounds. |
| `SubdivisionsTest.kt` | `Tests/MetronomeTests/Data/SubdivisionsTest.swift` | Default/min/max/validation bounds. |
| `GapsTest.kt` | `Tests/MetronomeTests/Data/GapsTest.swift` | Validation, sorting, toggle, serialization. |
| `TempoTest.kt` | `Tests/MetronomeTests/Data/TempoTest.swift` | Bounds, markings, clamping. |
| `TempoMarkingTest.kt` | `Tests/MetronomeTests/Data/TempoMarkingTest.swift` | Every range lower/upper boundary + labels. |
| `TickTest.kt` | `Tests/MetronomeTests/Data/TickTest.swift` | Fields, gap flag, beat bounds, all types. |
| `SoundTest.kt` | `Tests/MetronomeTests/Data/SoundTest.swift` | Preference mapping, fallback, filenames. |
| `AppNightModeTest.kt` | `Tests/MetronomeTests/Data/AppNightModeTest.swift` | Preference mapping, fallback. |
| `SoundLoaderTest.kt` | `Tests/MetronomeTests/Audio/SoundLoaderTest.swift` | Single frame, empty payload, invalid data, missing marker, stream variant, all 12 bundled WAVs. |
| `MetronomeCalculationsTest.kt` | `Tests/MetronomeTests/Domain/MetronomeCalculationsTest.swift` | Every calculation test and 6 simulated playback grid-change regression tests. |
| *(new DSP tests)* | `Tests/MetronomeTests/Domain/MetronomeRenderStateTest.swift` | Lead-in silence, gap silence, subdivision ticks, emphasize toggle, 77 BPM/3 subdivisions offline grid, stereo mirroring, reset. |
| `LicenseRepositoryTest.kt` | `Tests/MetronomeTests/Licenses/LicenseRepositoryTest.swift` | GPL text, sorted library names, Material Symbols override, URL mapping, raw fallback, unknown library, bundled resources. |
| `DataStoreSettingsRepositoryTest.kt` | `Tests/MetronomeTests/Settings/UserDefaultsSettingsRepositoryTest.swift` | Every default and round-trip test + cross-reload persistence. |
| `AppViewModelTest.kt` | `Tests/MetronomeTests/ViewModels/AppViewModelTest.swift` | Initial load, set, debounced persist, no initial write, coalescing. |
| `MetronomeViewModelTest.kt` | `Tests/MetronomeTests/ViewModels/MetronomeViewModelTest.swift` | Every initial/setter/changeTempo/tapTempo/startStop/service binding/debounce test + tick forwarding. |
| `InstrumentedTest.kt` | `UITests/MetronomeUITests/MetronomeUITests.swift` | Real XCUITest end-to-end tests for main screen, editing beats/subdivisions/tempo, markings, +/- buttons, tap tempo, start/stop, gap toggling, settings, theme, sound, emphasize first beat, GPL license & Material Symbols Apache license. |
