// SPDX-License-Identifier: GPL-3.0-only
//
// SoundNotLoadedException.swift
// Metronome
//
// Port of upstream com.bobek.metronome.audio.SoundNotLoadedException.

import Foundation

public struct SoundNotLoadedException: Error, Equatable, LocalizedError, Sendable {
    public let resourceId: String

    public init(resourceId: String) {
        self.resourceId = resourceId
    }

    public init(id: String) {
        self.resourceId = id
    }

    public var errorDescription: String? {
        "Sound with resource \(resourceId) is not loaded"
    }
}
