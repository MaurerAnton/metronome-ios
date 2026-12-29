// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeRenderState.swift
// Metronome
//
// Sample-accurate 48 kHz mono PCM render state machine mirroring upstream Metronome.kt.

import Foundation

/// Constants matching upstream `Metronome.kt`.
public enum MetronomeAudioConstants {
    public static let silenceChunkSize: Int = 8_000
    public static let leadInSilenceSize: Int = SAMPLE_RATE_IN_HZ / 10 // 4800 frames (100 ms)
}

/// Configuration snapshot consumed by the DSP renderer for a single render call.
public struct MetronomeRenderParameters: Equatable, Sendable {
    public var beats: Beats
    public var subdivisions: Subdivisions
    public var gaps: Gaps
    public var tempo: Tempo
    public var emphasizeFirstBeat: Bool
    public var sound: Sound

    public init(
        beats: Beats = Beats(),
        subdivisions: Subdivisions = Subdivisions(),
        gaps: Gaps = Gaps(),
        tempo: Tempo = Tempo(),
        emphasizeFirstBeat: Bool = true,
        sound: Sound = Sound.squareWave
    ) {
        self.beats = beats
        self.subdivisions = subdivisions
        self.gaps = gaps
        self.tempo = tempo
        self.emphasizeFirstBeat = emphasizeFirstBeat
        self.sound = sound
    }
}

/// Pure PCM float renderer implementing the exact tick period accounting from upstream `Metronome.kt`:
/// 1. Lead-in silence of 4800 frames (100 ms) on start.
/// 2. First tick (beat 1) starts immediately after lead-in silence.
/// 3. On each tick: if not a gap, write the preloaded click sample capped to `framesUntilNextTick`; then pad with silence,
///    re-evaluating live settings on every render call so beat grid never drifts when tempo/subdivisions/beats change.
public struct MetronomeRenderState: Equatable, Sendable {
    public private(set) var position: TickPosition = TickPosition()
    public private(set) var framesWrittenInPeriod: Int = 0
    public private(set) var leadInRemaining: Int = MetronomeAudioConstants.leadInSilenceSize
    public private(set) var hasStartedFirstTick: Bool = false
    public private(set) var isInTickSound: Bool = false
    public private(set) var tickSoundOffset: Int = 0
    public private(set) var tickSoundEnd: Int = 0
    public private(set) var totalFramesRendered: Int64 = 0

    public init() {}

    public mutating func reset() {
        self = MetronomeRenderState()
    }

    /// Renders `frameCount` mono float samples into `output` and returns any ticks started during this render call.
    public mutating func renderMono(
        into output: UnsafeMutablePointer<Float>,
        frameCount: Int,
        parameters: MetronomeRenderParameters,
        soundLookup: (TickType, Sound) -> [Float]
    ) -> [Tick] {
        var startedTicks: [Tick] = []
        var framesToFill = frameCount
        var outOffset = 0

        // Safety guard against any theoretical zero-length period cycle
        var iterations = 0
        let maxIterations = max(frameCount * 8, 512)

        while framesToFill > 0 && iterations < maxIterations {
            iterations += 1

            // 1. Lead-in silence before first tick (100 ms = 4800 frames)
            if leadInRemaining > 0 {
                let n = min(leadInRemaining, framesToFill)
                for i in 0..<n {
                    output[outOffset + i] = 0
                }
                leadInRemaining -= n
                outOffset += n
                framesToFill -= n
                totalFramesRendered += Int64(n)
                continue
            }

            // 2. Emit the very first tick (beat 1) immediately after lead-in silence
            if !hasStartedFirstTick {
                hasStartedFirstTick = true
                let beat = MetronomeCalculations.getCurrentBeat(position)
                let tickType = MetronomeCalculations.getCurrentTickType(
                    position,
                    emphasizeFirstBeat: parameters.emphasizeFirstBeat
                )
                let tick = Tick(
                    beat: beat,
                    type: tickType,
                    gap: MetronomeCalculations.isGap(beat: beat, gaps: parameters.gaps)
                )
                startedTicks.append(tick)

                if !tick.gap {
                    let beatSize = MetronomeCalculations.calculateBeatSize(tempo: parameters.tempo.value)
                    let nextLimit = MetronomeCalculations.calculateFramesUntilNextTick(
                        position,
                        framesWritten: 0,
                        beatSize: beatSize,
                        subdivisions: parameters.subdivisions.value
                    )
                    let sample = soundLookup(tick.type, parameters.sound)
                    let toPlay = min(sample.count, max(0, nextLimit))
                    if toPlay > 0 && !sample.isEmpty {
                        isInTickSound = true
                        tickSoundOffset = 0
                        tickSoundEnd = toPlay
                    }
                }
                continue
            }

            // 3. Write currently active tick sound slice if any
            if isInTickSound {
                let activeSound = soundLookup(
                    MetronomeCalculations.getCurrentTickType(position, emphasizeFirstBeat: parameters.emphasizeFirstBeat),
                    parameters.sound
                )
                let remainingInSample = max(0, tickSoundEnd - tickSoundOffset)
                let n = min(remainingInSample, framesToFill)
                if n > 0 && tickSoundOffset < activeSound.count {
                    let available = min(n, activeSound.count - tickSoundOffset)
                    for i in 0..<available {
                        output[outOffset + i] = activeSound[tickSoundOffset + i]
                    }
                    if available < n {
                        for i in available..<n {
                            output[outOffset + i] = 0
                        }
                    }
                    tickSoundOffset += n
                    framesWrittenInPeriod += n
                    outOffset += n
                    framesToFill -= n
                    totalFramesRendered += Int64(n)
                }
                if tickSoundOffset >= tickSoundEnd || n == 0 {
                    isInTickSound = false
                    tickSoundOffset = 0
                    tickSoundEnd = 0
                }
                continue
            }

            // 4. Period boundary: advance to next tick position and start next tick
            let beatSize = MetronomeCalculations.calculateBeatSize(tempo: parameters.tempo.value)
            let framesUntilNextTick = MetronomeCalculations.calculateFramesUntilNextTick(
                position,
                framesWritten: framesWrittenInPeriod,
                beatSize: beatSize,
                subdivisions: parameters.subdivisions.value
            )

            if framesWrittenInPeriod >= framesUntilNextTick {
                let nextPosition = MetronomeCalculations.getNextTickPosition(
                    position,
                    framesWritten: framesWrittenInPeriod,
                    beats: parameters.beats.value,
                    beatSize: beatSize,
                    subdivisions: parameters.subdivisions.value
                )
                position = nextPosition
                framesWrittenInPeriod = 0

                let beat = MetronomeCalculations.getCurrentBeat(position)
                let tickType = MetronomeCalculations.getCurrentTickType(
                    position,
                    emphasizeFirstBeat: parameters.emphasizeFirstBeat
                )
                let tick = Tick(
                    beat: beat,
                    type: tickType,
                    gap: MetronomeCalculations.isGap(beat: beat, gaps: parameters.gaps)
                )
                startedTicks.append(tick)

                if !tick.gap {
                    let nextLimit = MetronomeCalculations.calculateFramesUntilNextTick(
                        position,
                        framesWritten: 0,
                        beatSize: beatSize,
                        subdivisions: parameters.subdivisions.value
                    )
                    let sample = soundLookup(tick.type, parameters.sound)
                    let toPlay = min(sample.count, max(0, nextLimit))
                    if toPlay > 0 && !sample.isEmpty {
                        isInTickSound = true
                        tickSoundOffset = 0
                        tickSoundEnd = toPlay
                    }
                }
                continue
            }

            // 5. Pad remainder with silence up to next tick boundary
            let silenceFrames = min(framesUntilNextTick - framesWrittenInPeriod, framesToFill)
            if silenceFrames > 0 {
                for i in 0..<silenceFrames {
                    output[outOffset + i] = 0
                }
                framesWrittenInPeriod += silenceFrames
                outOffset += silenceFrames
                framesToFill -= silenceFrames
                totalFramesRendered += Int64(silenceFrames)
            }
        }

        // Fill any unexpected remainder with silence
        if framesToFill > 0 {
            for i in 0..<framesToFill {
                output[outOffset + i] = 0
            }
            totalFramesRendered += Int64(framesToFill)
        }

        return startedTicks
    }

    /// Renders stereo channels by mirroring mono PCM to both left and right buffers.
    public mutating func renderStereo(
        left: UnsafeMutablePointer<Float>,
        right: UnsafeMutablePointer<Float>,
        frameCount: Int,
        parameters: MetronomeRenderParameters,
        soundLookup: (TickType, Sound) -> [Float]
    ) -> [Tick] {
        let ticks = renderMono(into: left, frameCount: frameCount, parameters: parameters, soundLookup: soundLookup)
        for i in 0..<frameCount {
            right[i] = left[i]
        }
        return ticks
    }

    /// Convenience offline render returning a Float array and emitted ticks.
    public mutating func renderOffline(
        frameCount: Int,
        parameters: MetronomeRenderParameters,
        soundProvider: SoundProvider
    ) -> (samples: [Float], ticks: [Tick]) {
        var output = [Float](repeating: 0, count: frameCount)
        let ticks = output.withUnsafeMutableBufferPointer { buf in
            renderMono(into: buf.baseAddress!, frameCount: frameCount, parameters: parameters) { type, sound in
                soundProvider.getTickSound(tickType: type, sound: sound)
            }
        }
        return (output, ticks)
    }
}
