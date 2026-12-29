// SPDX-License-Identifier: GPL-3.0-only
//
// Metronome.swift
// Metronome
//
// Port of upstream com.bobek.metronome.domain.Metronome (offline/simulated engine facade + DSP access).

import Foundation

/// Headless metronome engine implementing the upstream `Metronome` API surface for deterministic testing
/// and offline PCM generation. The real-time iOS playback path is driven by `AVAudioEngineMetronomeService`.
public final class Metronome {
    public let soundProvider: SoundProvider
    public weak var tickListener: MetronomeTickListener?

    public var beats: Beats = Beats()
    public var subdivisions: Subdivisions = Subdivisions()
    public var gaps: Gaps = Gaps()
    public var tempo: Tempo = Tempo()
    public var emphasizeFirstBeat: Bool = true
    public var sound: Sound = Sound.squareWave

    public private(set) var playing: Bool = false
    public private(set) var renderState = MetronomeRenderState()

    public init(soundProvider: SoundProvider, tickListener: MetronomeTickListener? = nil) {
        self.soundProvider = soundProvider
        self.tickListener = tickListener
    }

    public func start() {
        guard !playing else { return }
        renderState.reset()
        playing = true
    }

    public func stop() {
        playing = false
    }

    public var currentParameters: MetronomeRenderParameters {
        MetronomeRenderParameters(
            beats: beats,
            subdivisions: subdivisions,
            gaps: gaps,
            tempo: tempo,
            emphasizeFirstBeat: emphasizeFirstBeat,
            sound: sound
        )
    }

    /// Renders a chunk of PCM float audio using the current settings and fires `tickListener` for each tick.
    @discardableResult
    public func renderChunk(frameCount: Int) -> (samples: [Float], ticks: [Tick]) {
        let params = currentParameters
        var output = [Float](repeating: 0, count: frameCount)
        let ticks = output.withUnsafeMutableBufferPointer { buffer in
            renderState.renderMono(
                into: buffer.baseAddress!,
                frameCount: frameCount,
                parameters: params
            ) { [soundProvider] type, sound in
                soundProvider.getTickSound(tickType: type, sound: sound)
            }
        }
        if let listener = tickListener {
            for tick in ticks {
                listener.onTick(tick)
            }
        }
        return (output, ticks)
    }

    /// Renders an entire playback lifetime up to `totalFrames` while yielding settings updates every `chunkSize` frames.
    public func renderChunked(
        totalFrames: Int,
        chunkSize: Int = MetronomeAudioConstants.silenceChunkSize,
        settingsAtFrame: (Int64) -> MetronomeRenderParameters
    ) -> (samples: [Float], ticks: [(frame: Int64, tick: Tick)]) {
        renderState.reset()
        playing = true
        defer { playing = false }

        var allSamples: [Float] = []
        allSamples.reserveCapacity(totalFrames)
        var recordedTicks: [(frame: Int64, tick: Tick)] = []
        var rendered: Int64 = 0
        let total = Int64(totalFrames)

        while rendered < total {
            let params = settingsAtFrame(rendered)
            let chunk = Int(min(Int64(chunkSize), total - rendered))
            let startFrame = renderState.totalFramesRendered
            let result = renderChunkWith(params: params, frameCount: chunk)
            allSamples.append(contentsOf: result.samples)

            if result.ticks.count == 1 {
                recordedTicks.append((startFrame, result.ticks[0]))
            } else if result.ticks.count > 1 {
                for t in result.ticks {
                    recordedTicks.append((startFrame, t))
                }
            }
            rendered += Int64(chunk)
        }

        return (allSamples, recordedTicks)
    }

    private func renderChunkWith(
        params: MetronomeRenderParameters,
        frameCount: Int
    ) -> (samples: [Float], ticks: [Tick]) {
        var output = [Float](repeating: 0, count: frameCount)
        let ticks = output.withUnsafeMutableBufferPointer { buffer in
            renderState.renderMono(
                into: buffer.baseAddress!,
                frameCount: frameCount,
                parameters: params
            ) { [soundProvider] type, sound in
                soundProvider.getTickSound(tickType: type, sound: sound)
            }
        }
        return (output, ticks)
    }
}
