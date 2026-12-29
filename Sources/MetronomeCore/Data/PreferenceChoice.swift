// SPDX-License-Identifier: GPL-3.0-only
//
// PreferenceChoice.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.PreferenceChoice.

import Foundation

/// Common contract for enum preference choices stored as strings in settings.
public protocol PreferenceChoice {
    var label: String { get }
    var preferenceValue: String { get }
}
