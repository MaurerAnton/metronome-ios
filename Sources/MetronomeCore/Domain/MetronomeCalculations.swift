// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeCalculations.swift
// Metronome
//
// Port of upstream com.bobek.metronome.domain.MetronomeCalculations.

import Foundation

public let SAMPLE_RATE_IN_HZ: Int = 48_000

/// Position of a tick within the bar, anchored to the beat grid so live changes to beats/subdivisions never shift beats.
public struct TickPosition: Equatable, Hashable, Sendable {
    public let beatInBar: Int
    public let subdivisionIndex: Int
    public let tickStartInBeat: Int

    public init(beatInBar: Int = 0, subdivisionIndex: Int = 0, tickStartInBeat: Int = 0) {
        self.beatInBar = beatInBar
        self.subdivisionIndex = subdivisionIndex
        self.tickStartInBeat = tickStartInBeat
    }

    public func copy(
        beatInBar: Int? = nil,
        subdivisionIndex: Int? = nil,
        tickStartInBeat: Int? = nil
    ) -> TickPosition {
        TickPosition(
            beatInBar: beatInBar ?? self.beatInBar,
            subdivisionIndex: subdivisionIndex ?? self.subdivisionIndex,
            tickStartInBeat: tickStartInBeat ?? self.tickStartInBeat
        )
    }
}

public enum MetronomeCalculations {
    /// 1-based beat number in bar from zero-based `TickPosition`.
    public static func getCurrentBeat(_ position: TickPosition) -> Int {
        position.beatInBar + 1
    }

    public static func getCurrentTickType(_ position: TickPosition, emphasizeFirstBeat: Bool) -> TickType {
        if position.subdivisionIndex != 0 {
            return .sub
        }
        if emphasizeFirstBeat && position.beatInBar == 0 {
            return .strong
        }
        return .weak
    }

    public static func isGap(beat: Int, gapIndices: Set<Int>) -> Bool {
        gapIndices.contains(beat)
    }

    public static func isGap(beat: Int, gaps: Gaps) -> Bool {
        gaps.contains(beat)
    }

    /// Number of PCM float frames in one beat at `tempo` BPM (48 kHz mono).
    public static func calculateBeatSize(tempo: Int) -> Int {
        60 * SAMPLE_RATE_IN_HZ / tempo
    }

    /// Frame offset of subdivision `subdivisionIndex` from the start of the beat.
    public static func calculateSubdivisionOffset(subdivisionIndex: Int, beatSize: Int, subdivisions: Int) -> Int {
        Int((Int64(subdivisionIndex) * Int64(beatSize)) / Int64(subdivisions))
    }

    /// Returns index of next subdivision to play, or `subdivisions` if next tick starts a new beat.
    public static func getNextSubdivisionIndex(
        tickStartInBeat: Int,
        framesWritten: Int,
        beatSize: Int,
        subdivisions: Int
    ) -> Int {
        let earliestNextTickStart = tickStartInBeat + max(framesWritten, 1)
        if subdivisions > 1 {
            for index in 1..<subdivisions {
                if calculateSubdivisionOffset(subdivisionIndex: index, beatSize: beatSize, subdivisions: subdivisions) >= earliestNextTickStart {
                    return index
                }
            }
        }
        return subdivisions
    }

    /// Frames from start of tick at `position` to next tick, clamped to >= 0.
    public static func calculateFramesUntilNextTick(
        _ position: TickPosition,
        framesWritten: Int,
        beatSize: Int,
        subdivisions: Int
    ) -> Int {
        let nextIndex = getNextSubdivisionIndex(
            tickStartInBeat: position.tickStartInBeat,
            framesWritten: framesWritten,
            beatSize: beatSize,
            subdivisions: subdivisions
        )
        let nextOffset = calculateSubdivisionOffset(
            subdivisionIndex: nextIndex,
            beatSize: beatSize,
            subdivisions: subdivisions
        )
        return max(nextOffset - position.tickStartInBeat, 0)
    }

    /// Returns position of the tick following `position` once `framesWritten` frames of it were written.
    public static func getNextTickPosition(
        _ position: TickPosition,
        framesWritten: Int,
        beats: Int,
        beatSize: Int,
        subdivisions: Int
    ) -> TickPosition {
        let nextIndex = getNextSubdivisionIndex(
            tickStartInBeat: position.tickStartInBeat,
            framesWritten: framesWritten,
            beatSize: beatSize,
            subdivisions: subdivisions
        )
        if nextIndex < subdivisions {
            return position.copy(
                subdivisionIndex: nextIndex,
                tickStartInBeat: position.tickStartInBeat + framesWritten
            )
        } else {
            return TickPosition(beatInBar: getNextBeatInBar(beatInBar: position.beatInBar, beats: beats))
        }
    }

    public static func getNextBeatInBar(beatInBar: Int, beats: Int) -> Int {
        (beatInBar + 1 >= beats) ? 0 : (beatInBar + 1)
    }
}
