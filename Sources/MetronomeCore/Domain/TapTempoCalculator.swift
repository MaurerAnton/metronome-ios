// SPDX-License-Identifier: GPL-3.0-only
//
// TapTempoCalculator.swift
// Metronome
//
// Port of upstream tap-tempo algorithm in com.bobek.metronome.ui.metronome.MetronomeViewModel.

import Foundation

/// Abstract monotonic time source enabling deterministic unit tests for tap tempo and debouncing.
public protocol MonotonicTimeSource: AnyObject {
    func elapsedSeconds() -> TimeInterval
    func markNow() -> TimeInterval
}

/// Default production monotonic clock based on `CACurrentMediaTime` / `ProcessInfo.systemUptime`.
public final class SystemMonotonicTimeSource: MonotonicTimeSource, @unchecked Sendable {
    public init() {}

    public func elapsedSeconds() -> TimeInterval {
        ProcessInfo.processInfo.systemUptime
    }

    public func markNow() -> TimeInterval {
        ProcessInfo.processInfo.systemUptime
    }
}

/// Rolling 5-second tap window that computes average tap interval and converts it to clamped BPM.
public final class TapTempoCalculator {
    public static let tapWindowSeconds: TimeInterval = 5.0

    private let timeSource: MonotonicTimeSource
    private let startMark: TimeInterval
    private var taps: [TimeInterval] = []

    public init(timeSource: MonotonicTimeSource = SystemMonotonicTimeSource()) {
        self.timeSource = timeSource
        self.startMark = timeSource.markNow()
    }

    public func reset() {
        taps.removeAll()
    }

    /// Registers a tap and returns the new tempo if at least two taps fall within the 5-second window.
    public func registerTap() -> Tempo? {
        let elapsed = timeSource.elapsedSeconds() - startMark
        pruneOldTaps(elapsed: elapsed)
        taps.append(elapsed)

        guard let averageInterval = averageTapInterval(), averageInterval > 0 else {
            return nil
        }
        let rawTempo = Int(60.0 / averageInterval)
        return Tempo.clamped(rawTempo)
    }

    private func pruneOldTaps(elapsed: TimeInterval) {
        taps.removeAll { elapsed - $0 > TapTempoCalculator.tapWindowSeconds }
    }

    private func averageTapInterval() -> TimeInterval? {
        guard taps.count >= 2 else { return nil }
        var total: TimeInterval = 0
        for index in 1..<taps.count {
            total += taps[index] - taps[index - 1]
        }
        return total / Double(taps.count - 1)
    }
}
