// SPDX-License-Identifier: GPL-3.0-only
//
// TickType.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.TickType.

import Foundation

/// Accent classification of a metronome tick.
public enum TickType: String, CaseIterable, Equatable, Hashable, Sendable, Codable {
    case strong
    case weak
    case sub
}
