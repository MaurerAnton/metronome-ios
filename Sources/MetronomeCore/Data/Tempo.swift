// SPDX-License-Identifier: GPL-3.0-only
//
// Tempo.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.Tempo.

import Foundation

/// Tempo in beats per minute. Valid range: 30...252, default: 80.
public struct Tempo: Equatable, Hashable, Sendable, Codable, Comparable {
    public static let MIN_VALUE = 30
    public static let MAX_VALUE = 252
    public static let DEFAULT_VALUE = 80
    public static let valueRange = MIN_VALUE...MAX_VALUE

    public let value: Int
    public let marking: TempoMarking

    public init(_ value: Int = DEFAULT_VALUE) {
        precondition(
            Tempo.valueRange.contains(value),
            "value must be between \(Tempo.MIN_VALUE) and \(Tempo.MAX_VALUE) but was \(value)"
        )
        self.value = value
        self.marking = TempoMarking.forTempo(value)
    }

    public static func isValid(_ value: Int) -> Bool {
        valueRange.contains(value)
    }

    public static func parse(_ value: Int) throws -> Tempo {
        guard isValid(value) else {
            throw DomainValidationError.tempoOutOfRange(value)
        }
        return Tempo(value)
    }

    /// Returns a clamped tempo for an unbounded integer delta or tap tempo estimate.
    public static func clamped(_ value: Int) -> Tempo {
        if value < MIN_VALUE {
            return Tempo(MIN_VALUE)
        } else if value > MAX_VALUE {
            return Tempo(MAX_VALUE)
        }
        return Tempo(value)
    }

    public static let defaultValue = Tempo(DEFAULT_VALUE)

    public static func < (lhs: Tempo, rhs: Tempo) -> Bool {
        lhs.value < rhs.value
    }
}
