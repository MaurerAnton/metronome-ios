// SPDX-License-Identifier: GPL-3.0-only
//
// PreferenceConstants.swift
// Metronome
//
// Port of upstream com.bobek.metronome.settings.PreferenceConstants.

import Foundation

/// Persisted preference keys and values matching upstream `PreferenceConstants.kt`.
public enum PreferenceConstants {
    public static let beats = "beats"
    public static let subdivisions = "subdivisions"
    public static let gaps = "gaps"
    public static let tempo = "tempo"
    public static let emphasizeFirstBeat = "emphasize_first_beat"
    public static let sound = "sound"
    public static let soundValueSquareWave = "square_wave"
    public static let soundValueSineWave = "sine_wave"
    public static let soundValueRissetDrum = "risset_drum"
    public static let soundValuePluck = "pluck"
    public static let nightMode = "night_mode"
    public static let nightModeValueFollowSystem = "follow_system"
    public static let nightModeValueNo = "no"
    public static let nightModeValueYes = "yes"
    public static let postNotificationsPermissionRequested = "post_notifications_permission_requested"
}
