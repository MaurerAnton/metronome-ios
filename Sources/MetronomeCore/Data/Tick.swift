// SPDX-License-Identifier: GPL-3.0-only
//
// Tick.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.Tick.

import Foundation

/// Single tick event emitted by the metronome engine.
public struct Tick: Equatable, Hashable, Sendable, Codable {
    public let beat: Int
    public let type: TickType
    public let gap: Bool

    public init(beat: Int, type: TickType, gap: Bool) {
        precondition(
            Beats.valueRange.contains(beat),
            "beat must be between \(Beats.MIN_VALUE) and \(Beats.MAX_VALUE) but was \(beat)"
        )
        self.beat = beat
        self.type = type
        self.gap = gap
    }

    public static func validated(beat: Int, type: TickType, gap: Bool) throws -> Tick {
        guard Beats.valueRange.contains(beat) else {
            throw DomainValidationError.tickBeatOutOfRange(beat)
        }
        return Tick(beat: beat, type: type, gap: gap)
    }
}
