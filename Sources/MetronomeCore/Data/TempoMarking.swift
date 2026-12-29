// SPDX-License-Identifier: GPL-3.0-only
//
// TempoMarking.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.TempoMarking.

import Foundation

/// Italian musical tempo markings mapped from BPM ranges.
public enum TempoMarking: String, CaseIterable, Equatable, Hashable, Sendable, Codable {
    case largo
    case larghetto
    case adagio
    case andante
    case moderato
    case allegro
    case presto
    case prestissimo

    /// English display label matching upstream `strings.xml`.
    public var label: String {
        switch self {
        case .largo: return "Largo"
        case .larghetto: return "Larghetto"
        case .adagio: return "Adagio"
        case .andante: return "Andante"
        case .moderato: return "Moderato"
        case .allegro: return "Allegro"
        case .presto: return "Presto"
        case .prestissimo: return "Prestissimo"
        }
    }

    /// Upstream BPM boundary mapping:
    /// 0..<60 Largo, 60..<66 Larghetto, 66..<76 Adagio, 76..<108 Andante,
    /// 108..<120 Moderato, 120..<168 Allegro, 168..<200 Presto, >=200 Prestissimo.
    public static func forTempo(_ tempo: Int) -> TempoMarking {
        switch tempo {
        case ..<60:
            return .largo
        case 60..<66:
            return .larghetto
        case 66..<76:
            return .adagio
        case 76..<108:
            return .andante
        case 108..<120:
            return .moderato
        case 120..<168:
            return .allegro
        case 168..<200:
            return .presto
        default:
            return .prestissimo
        }
    }
}
