// SPDX-License-Identifier: GPL-3.0-only
//
// AppNightMode.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.AppNightMode.

import Foundation

/// Theme appearance preference (Follow system / Light / Dark).
public enum AppNightMode: String, CaseIterable, Equatable, Hashable, Sendable, Codable, Identifiable, PreferenceChoice {
    public var id: String { rawValue }
    case followSystem = "follow_system"
    case no = "no"
    case yes = "yes"

    public var label: String {
        switch self {
        case .followSystem: return "Follow system"
        case .no: return "Light"
        case .yes: return "Dark"
        }
    }

    public var preferenceValue: String {
        rawValue
    }

    public static func forPreferenceValue(_ preferenceValue: String) -> AppNightMode {
        switch preferenceValue {
        case PreferenceConstants.NIGHT_MODE_VALUE_NO: return .no
        case PreferenceConstants.NIGHT_MODE_VALUE_YES: return .yes
        default: return .followSystem
        }
    }
}
