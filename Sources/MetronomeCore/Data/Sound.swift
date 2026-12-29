// SPDX-License-Identifier: GPL-3.0-only
//
// Sound.swift
// Metronome
//
// Port of upstream com.bobek.metronome.data.Sound.

import Foundation

/// Available metronome click sounds bundled from upstream `res/raw/*.wav`.
public enum Sound: String, CaseIterable, Equatable, Hashable, Sendable, Codable, Identifiable, PreferenceChoice {
    public var id: String { rawValue }
    case squareWave = "square_wave"
    case sineWave = "sine_wave"
    case rissetDrum = "risset_drum"
    case pluck = "pluck"

    public var label: String {
        switch self {
        case .squareWave: return "Hard beep"
        case .sineWave: return "Soft beep"
        case .rissetDrum: return "Synth drum"
        case .pluck: return "Pluck"
        }
    }

    public var preferenceValue: String {
        rawValue
    }

    public var strongSoundFilename: String {
        "\(rawValue)_strong.wav"
    }

    public var weakSoundFilename: String {
        "\(rawValue)_weak.wav"
    }

    public var subSoundFilename: String {
        "\(rawValue)_sub.wav"
    }

    public var strongSoundResourceId: String { strongSoundFilename }
    public var weakSoundResourceId: String { weakSoundFilename }
    public var subSoundResourceId: String { subSoundFilename }

    public func filename(for tickType: TickType) -> String {
        switch tickType {
        case .strong: return strongSoundFilename
        case .weak: return weakSoundFilename
        case .sub: return subSoundFilename
        }
    }

    public static func forPreferenceValue(_ preferenceValue: String) -> Sound {
        switch preferenceValue {
        case PreferenceConstants.SOUND_VALUE_SQUARE_WAVE: return .squareWave
        case PreferenceConstants.SOUND_VALUE_SINE_WAVE: return .sineWave
        case PreferenceConstants.SOUND_VALUE_RISSET_DRUM: return .rissetDrum
        case PreferenceConstants.SOUND_VALUE_PLUCK: return .pluck
        default: return .squareWave
        }
    }
}
