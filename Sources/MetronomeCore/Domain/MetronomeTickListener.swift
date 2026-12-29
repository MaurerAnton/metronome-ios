// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeTickListener.swift
// Metronome
//
// Port of upstream com.bobek.metronome.domain.MetronomeTickListener.

import Foundation

/// Callback fired once per tick synchronized to audible playback.
public protocol MetronomeTickListener: AnyObject {
    func onTick(_ tick: Tick)
}
