// SPDX-License-Identifier: GPL-3.0-only
//
// DataValidationError.swift
// Metronome
//
// Domain validation errors matching upstream com.bobek.metronome.data invariants.

import Foundation

/// Validation errors matching upstream `require(...)` domain bounds across `Beats`, `Subdivisions`, `Gaps`, `Tempo`, and `Tick`.
public enum DomainValidationError: Error, Equatable, Sendable, LocalizedError {
    case beatsOutOfRange(Int)
    case subdivisionsOutOfRange(Int)
    case gapIndexOutOfRange(Int)
    case tempoOutOfRange(Int)
    case tickBeatOutOfRange(Int)

    public var errorDescription: String? {
        switch self {
        case .beatsOutOfRange(let value):
            return "beats must be between \(Beats.MIN_VALUE) and \(Beats.MAX_VALUE) but was \(value)"
        case .subdivisionsOutOfRange(let value):
            return "subdivisions must be between \(Subdivisions.MIN_VALUE) and \(Subdivisions.MAX_VALUE) but was \(value)"
        case .gapIndexOutOfRange(let value):
            return "gap index must be between \(Beats.MIN_VALUE) and \(Beats.MAX_VALUE) but was \(value)"
        case .tempoOutOfRange(let value):
            return "tempo must be between \(Tempo.MIN_VALUE) and \(Tempo.MAX_VALUE) but was \(value)"
        case .tickBeatOutOfRange(let value):
            return "beat must be between \(Beats.MIN_VALUE) and \(Beats.MAX_VALUE) but was \(value)"
        }
    }
}
