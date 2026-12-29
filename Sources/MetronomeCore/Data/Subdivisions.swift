// SPDX-License-Identifier: GPL-3.0-only
//
// Subdivisions.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.Subdivisions.

import Foundation

/// Number of subdivisions per beat. Valid range: 1...4, default: 1.
public struct Subdivisions: Equatable, Hashable, Sendable, Codable, Comparable {
    public static let MIN_VALUE = 1
    public static let MAX_VALUE = 4
    public static let DEFAULT_VALUE = 1
    public static let valueRange = MIN_VALUE...MAX_VALUE
    public static let allValues: [Int] = Array(valueRange)

    public let value: Int

    public init(_ value: Int = DEFAULT_VALUE) {
        precondition(
            Subdivisions.valueRange.contains(value),
            "value must be between \(Subdivisions.MIN_VALUE) and \(Subdivisions.MAX_VALUE) but was \(value)"
        )
        self.value = value
    }

    public static func isValid(_ value: Int) -> Bool {
        valueRange.contains(value)
    }

    public static func parse(_ value: Int) throws -> Subdivisions {
        guard isValid(value) else {
            throw DomainValidationError.subdivisionsOutOfRange(value)
        }
        return Subdivisions(value)
    }

    public static let defaultValue = Subdivisions(DEFAULT_VALUE)

    public static func < (lhs: Subdivisions, rhs: Subdivisions) -> Bool {
        lhs.value < rhs.value
    }
}
