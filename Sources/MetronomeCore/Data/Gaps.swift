// SPDX-License-Identifier: GPL-3.0-only
//
// Gaps.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.Gaps.

import Foundation

/// Set of silent beat indices (1-based) within a bar.
/// Backed by a strictly ascending array to preserve Kotlin `SortedSet<Int>` semantics.
public struct Gaps: Equatable, Hashable, Sendable, Codable, Sequence {
    public let values: [Int]

    public init(_ values: [Int] = []) {
        for value in values {
            precondition(
                Beats.valueRange.contains(value),
                "gap index must be between \(Beats.MIN_VALUE) and \(Beats.MAX_VALUE) but was \(value)"
            )
        }
        self.values = Array(Set(values)).sorted()
    }

    public init(sortedSet values: [Int]) {
        self.init(values)
    }

    public init(set: Set<Int>) {
        self.init(Array(set))
    }

    public static func parse(_ values: [Int]) throws -> Gaps {
        for value in values {
            guard Beats.valueRange.contains(value) else {
                throw DomainValidationError.gapIndexOutOfRange(value)
            }
        }
        return Gaps(values)
    }

    public static func parseSet(_ values: Set<Int>) throws -> Gaps {
        try parse(Array(values))
    }

    public var isEmpty: Bool {
        values.isEmpty
    }

    public var count: Int {
        values.count
    }

    public var valueSet: Set<Int> {
        Set(values)
    }

    public func contains(_ beat: Int) -> Bool {
        values.contains(beat)
    }

    /// Toggles whether `gap` is a silent beat index and returns a new sorted `Gaps` value.
    public func toggle(_ gap: Int) -> Gaps {
        var next = Set(values)
        if next.contains(gap) {
            next.remove(gap)
        } else {
            next.insert(gap)
        }
        return Gaps(sortedSet: Array(next).sorted())
    }

    /// Serializes gap indices as a comma-separated ascending string matching upstream DataStore format.
    public func serialized() -> String {
        values.map(String.init).joined(separator: ",")
    }

    /// Parses a comma-separated string into a sorted `Gaps` value, ignoring empty tokens.
    public static func deserialize(_ raw: String) -> Gaps {
        let parsed = raw
            .split(separator: ",")
            .compactMap { Int($0) }
            .filter { Beats.valueRange.contains($0) }
            .sorted()
        return Gaps(sortedSet: parsed)
    }

    public func makeIterator() -> IndexingIterator<[Int]> {
        values.makeIterator()
    }
}
