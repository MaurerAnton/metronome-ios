<!-- SPDX-License-Identifier: GPL-3.0-only -->
# Metronome Web PWA Parity Matrix

- Upstream Android repo: `Kr0oked/Metronome` (`GPL-3.0-only`)
- iOS Swift reference port: `Sources/MetronomeCore/` + `Sources/MetronomeApp/` (3,807 source LOC)
- Web PWA implementation: `web/src/core/` + `web/src/ui/`

| Swift / Android Module | Web TypeScript Module | Status |
|---|---|---|
| `Beats.swift`, `Subdivisions.swift`, `Gaps.swift`, `Tempo.swift`, `TempoMarking.swift`, `Sound.swift`, `Tick.swift`, `TickType.swift` | `web/src/core/models.ts` | Complete: exact bounds, clamping, 8 tempo markings, 4 sound banks, sorted `Gaps` toggle/serialization |
| `MetronomeCalculations.swift` | `web/src/core/models.ts` (`calculateBeatSize`, `calculateSubdivisionOffset`, `getNextSubdivisionIndex`, `getNextTickPosition`) | Complete: exact 48 kHz sample-grid math matching upstream |
| `TapTempoCalculator.swift` | `web/src/core/models.ts` (`TapTempoCalculator`) | Complete: 5-second rolling tap window with clamping |
| `MetronomeViewModel.swift` & `SettingsRepository` | `web/src/core/metronomeEngine.ts` | Complete: full state management, `localStorage` persistence, gap/beat/subdivision/tempo/sound/theme setters, `BeatGridClock` |
| `AVAudioEngineMetronomeService.swift` (real 12 WAV sound banks) | `web/src/core/webAudioAdapter.ts` + `web/public/sounds/*.wav` (all 12 WAV files verbatim) | Complete: Web Audio API lookahead scheduler with 100 ms lead-in, beat-grid-anchored seamless live updates |
| `LicenseRepository.swift` | `web/src/core/licenseRepository.ts` + `web/public/licenses.json` | Complete: GPLv3 app license + pipe-delimited OSS third-party metadata parser |
| `MetronomeContent.swift` / `TickVisualization.swift` / `SettingsScreen.swift` / `LicenseViews.swift` | `web/src/ui/app.ts` + `web/src/styles.css` | Complete: responsive layout, huge tempo readout, slider, +-1/+-10/Tap Tempo, circular beat dots with gap toggling & tick flash, sound/beats/subdivisions selectors, settings modal, licenses browser |
| PWA App Shell | `web/manifest.webmanifest` + `web/public/sw.js` + icons | Complete: installable standalone PWA caching app shell, all 12 WAVs, and licenses offline |
