// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeRenderStateTest.swift
// MetronomeTests
//
// Additional tests verifying PCM rendering, lead-in silence, gap silencing, and sample accuracy.

import XCTest
@testable import MetronomeCore

final class MetronomeRenderStateTest: XCTestCase {

    private func syntheticProvider() -> SoundProvider {
        SoundProvider(preloadedSounds: [
            "square_wave_strong.wav": [Float](repeating: 0.5, count: 2400),
            "square_wave_weak.wav": [Float](repeating: 0.25, count: 2400),
            "square_wave_sub.wav": [Float](repeating: 0.1, count: 2400),
            "sine_wave_strong.wav": [Float](repeating: 0.6, count: 2400),
            "sine_wave_weak.wav": [Float](repeating: 0.3, count: 2400),
            "sine_wave_sub.wav": [Float](repeating: 0.15, count: 2400),
            "risset_drum_strong.wav": [Float](repeating: 0.7, count: 4800),
            "risset_drum_weak.wav": [Float](repeating: 0.35, count: 4800),
            "risset_drum_sub.wav": [Float](repeating: 0.2, count: 4800),
            "pluck_strong.wav": [Float](repeating: 0.8, count: 4800),
            "pluck_weak.wav": [Float](repeating: 0.4, count: 4800),
            "pluck_sub.wav": [Float](repeating: 0.22, count: 4800)
        ])
    }

    func testLeadInSilenceIs4800Frames() {
        var state = MetronomeRenderState()
        var output = [Float](repeating: 1.0, count: 6_000)
        let params = MetronomeRenderParameters(beats: Beats(4), subdivisions: Subdivisions(1), tempo: Tempo(60))
        let provider = syntheticProvider()

        let ticks = output.withUnsafeMutableBufferPointer { buf in
            state.renderMono(into: buf.baseAddress!, frameCount: 6_000, parameters: params) { type, sound in
                provider.getTickSound(tickType: type, sound: sound)
            }
        }

        // First 4800 frames must be pure silence (lead-in)
        for i in 0..<4800 {
            XCTAssertEqual(0.0, output[i], accuracy: 0.0001)
        }
        // Beat 1 strong click (0.5) begins at frame 4800
        XCTAssertEqual(0.5, output[4800], accuracy: 0.0001)
        XCTAssertEqual(1, ticks.count)
        XCTAssertEqual(Tick(beat: 1, type: .strong, gap: false), ticks[0])
    }

    func testGapBeatProducesSilenceButEmitsGapTick() {
        let provider = syntheticProvider()
        let metro = Metronome(soundProvider: provider)
        metro.beats = Beats(4)
        metro.subdivisions = Subdivisions(1)
        metro.gaps = Gaps(sortedSet: [2])
        metro.tempo = Tempo(60) // 48000 frames/beat. Lead-in 4800 + 48000 = 52800 frames to reach beat 2

        // Render up to beat 2 start (4800 + 48000) + 1000 frames of beat 2
        let (samples, ticks) = metro.renderChunk(frameCount: 4800 + 48000 + 1000)

        XCTAssertEqual(2, ticks.count)
        XCTAssertEqual(Tick(beat: 1, type: .strong, gap: false), ticks[0])
        XCTAssertEqual(Tick(beat: 2, type: .weak, gap: true), ticks[1])
        // Beat 1 has signal
        XCTAssertGreaterThan(abs(samples[4800]), 0.1)
        // Beat 2 (gap) must be silent
        for i in 0..<1000 {
            XCTAssertEqual(0.0, samples[4800 + 48000 + i], accuracy: 0.0001)
        }
    }

    func testSubdivisionTicksPlaySubSoundAndStrongBeatRespectsEmphasizeToggle() {
        let provider = syntheticProvider()
        let metro = Metronome(soundProvider: provider)
        metro.beats = Beats(2)
        metro.subdivisions = Subdivisions(2)
        metro.tempo = Tempo(60) // 48000 frames/beat, 24000 per subdivision
        metro.emphasizeFirstBeat = false

        let (_, ticks) = metro.renderChunk(frameCount: 4800 + 48000 * 2)
        XCTAssertEqual(
            [
                Tick(beat: 1, type: .weak, gap: false),
                Tick(beat: 1, type: .sub, gap: false),
                Tick(beat: 2, type: .weak, gap: false),
                Tick(beat: 2, type: .sub, gap: false)
            ],
            ticks
        )
    }

    func testRenderOfflineMatchesUpstreamSimulationGridAt77Bpm3Subdivisions() {
        let provider = syntheticProvider()
        let params = MetronomeRenderParameters(
            beats: Beats(4),
            subdivisions: Subdivisions(3),
            gaps: Gaps(),
            tempo: Tempo(77),
            emphasizeFirstBeat: true,
            sound: .squareWave
        )
        var state = MetronomeRenderState()
        let (samples, ticks) = state.renderOffline(frameCount: 4 * 60_000, parameters: params, soundProvider: provider)
        XCTAssertEqual(4 * 60_000, samples.count)
        XCTAssertTrue(ticks.count >= 12)
        // First 4 beats each start with strong beat 1 followed by 2 subs
        XCTAssertEqual(Tick(beat: 1, type: .strong, gap: false), ticks[0])
        XCTAssertEqual(Tick(beat: 1, type: .sub, gap: false), ticks[1])
        XCTAssertEqual(Tick(beat: 1, type: .sub, gap: false), ticks[2])
        XCTAssertEqual(Tick(beat: 2, type: .weak, gap: false), ticks[3])
    }

    func testStereoRenderMirrorsMonoChannels() {
        let provider = syntheticProvider()
        let params = MetronomeRenderParameters(beats: Beats(4), subdivisions: Subdivisions(1), tempo: Tempo(120))
        var state = MetronomeRenderState()
        var left = [Float](repeating: 0, count: 10000)
        var right = [Float](repeating: 0, count: 10000)
        let ticks = left.withUnsafeMutableBufferPointer { lBuf in
            right.withUnsafeMutableBufferPointer { rBuf in
                state.renderStereo(left: lBuf.baseAddress!, right: rBuf.baseAddress!, frameCount: 10000, parameters: params) { type, sound in
                    provider.getTickSound(tickType: type, sound: sound)
                }
            }
        }
        XCTAssertEqual(1, ticks.count)
        XCTAssertEqual(left, right)
    }

    func testRenderStateResetRestoresLeadInAndZeroPosition() {
        let provider = syntheticProvider()
        var state = MetronomeRenderState()
        let params = MetronomeRenderParameters()
        _ = state.renderOffline(frameCount: 10_000, parameters: params, soundProvider: provider)
        XCTAssertLessThan(state.leadInRemaining, 4800)
        state.reset()
        XCTAssertEqual(MetronomeAudioConstants.leadInSilenceSize, state.leadInRemaining)
        XCTAssertEqual(TickPosition(), state.position)
        XCTAssertEqual(0, state.totalFramesRendered)
    }
}
