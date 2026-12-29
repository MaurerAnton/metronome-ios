// SPDX-License-Identifier: GPL-3.0-only
//
// Beats.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.Beats.

import Foundation

/// Number of beats per bar. Valid range: 1...8, default: 4.
public struct Beats: Equatable, Hashable, Sendable, Codable, Comparable {
    public static let MIN_VALUE = 1
    public static let MAX_VALUE = 8
    public static let DEFAULT_VALUE = 4
    public static let valueRange = MIN_VALUE...MAX_VALUE
    public static let allValues: [Int] = Array(valueRange)

    public let value: Int

    public init(_ value: Int = DEFAULT_VALUE) {
        precondition(
            Beats.valueRange.contains(value),
            "value must be between \(Beats.MIN_VALUE) and \(Beats.MAX_VALUE) but was \(value)"
        )
        self.value = value
    }

    public static func isValid(_ value: Int) -> Bool {
        valueRange.contains(value)
    }

    public static func parse(_ value: Int) throws -> Beats {
        guard isValid(value) else {
            throw DomainValidationError.beatsOutOfRange(value)
        }
        return Beats(value)
    }

    public static let defaultValue = Beats(DEFAULT_VALUE)

    public static func < (lhs: Beats, rhs: Beats) -> Bool {
        lhs.value < rhs.value
    }
}
