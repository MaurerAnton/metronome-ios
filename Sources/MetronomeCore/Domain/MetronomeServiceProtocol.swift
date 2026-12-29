// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomePlaybackSink.swift
// Metronome
//
// Port of upstream com.bobek.metronome.iMetronomeService and RefreshFlow semantics.

import Foundation
import Combine

/// Abstraction over the metronome playback engine and service connection matching downstream interfaces.
public protocol MetronomeServiceProtocol: AnyObject {
    var beats: Beats { get set }
    var subdivisions: Subdivisions { get set }
    var gaps: Gaps { get set }
    var tempo: Tempo { get set }
    var emphasizeFirstBeat: Bool { get set }
    var sound: Sound { get set }
    var playing: Bool { get set }

    var tickPublisher: AnyPublisher<Tick, Never> { get }
    var refreshPublisher: AnyPublisher<Void, Never> { get }
}

public typealias IMetronomeService = MetronomeServiceProtocol
