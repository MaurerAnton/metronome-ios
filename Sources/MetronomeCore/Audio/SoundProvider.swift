// SPDX-License-Identifier: GPL-3.0-only
//
// SoundProvider.swift
// Metronome
//
// Port of upstream com.bobek.metronome.audio.SoundProvider.

import Foundation

/// Preloads all 12 WAV click samples (4 sounds x 3 tick types) at initialization
/// and serves float PCM arrays by `(TickType, Sound)`.
public final class SoundProvider: @unchecked Sendable {
    private let loadedSounds: [String: [Float]]

    /// Initializes from a bundle and subdirectory (defaults to the app/main bundle and `"Sounds"`).
    public init(bundle: Bundle = .main, subdirectory: String = "Sounds") {
        var table: [String: [Float]] = [:]
        for sound in Sound.allCases {
            for filename in [sound.strongSoundFilename, sound.weakSoundFilename, sound.subSoundFilename] {
                if let url = Self.resolveURL(filename: filename, bundle: bundle, subdirectory: subdirectory),
                   let data = try? Data(contentsOf: url),
                   let floats = try? SoundLoader.readDataFromWavPcmFloat(data) {
                    table[filename] = floats
                }
            }
        }
        self.loadedSounds = table
    }

    /// Initializes from an explicit dictionary of filename (without extension or with `.wav`) to raw WAV `Data`.
    public init(wavDataByName: [String: Data]) {
        var table: [String: [Float]] = [:]
        for (name, data) in wavDataByName {
            let key = name.hasSuffix(".wav") ? name : "\(name).wav"
            if let floats = try? SoundLoader.readDataFromWavPcmFloat(data) {
                table[key] = floats
            }
        }
        self.loadedSounds = table
    }

    /// Initializes directly from pre-decoded float arrays (useful for unit tests or synthetic banks).
    public init(preloadedSounds: [String: [Float]]) {
        self.loadedSounds = preloadedSounds
    }

    public var loadedKeys: [String] {
        loadedSounds.keys.sorted()
    }

    public func getTickSound(tickType: TickType, sound: Sound) -> [Float] {
        switch tickType {
        case .strong:
            return getLoadedSound(sound.strongSoundFilename)
        case .weak:
            return getLoadedSound(sound.weakSoundFilename)
        case .sub:
            return getLoadedSound(sound.subSoundFilename)
        }
    }

    public func getTickSoundResourceId(tickType: TickType, sound: Sound) -> String {
        sound.filename(for: tickType)
    }

    private func getLoadedSound(_ resourceId: String) -> [Float] {
        guard let data = loadedSounds[resourceId] else {
            preconditionFailure("Sound with resource \(resourceId) is not loaded")
        }
        return data
    }

    private static func resolveURL(filename: String, bundle: Bundle, subdirectory: String) -> URL? {
        if let url = bundle.url(forResource: filename, withExtension: nil, subdirectory: subdirectory) {
            return url
        }
        let base = (filename as NSString).deletingPathExtension
        if let url = bundle.url(forResource: base, withExtension: "wav", subdirectory: subdirectory) {
            return url
        }
        if let url = bundle.url(forResource: base, withExtension: "wav") {
            return url
        }
        return bundle.url(forResource: filename, withExtension: nil)
    }
}
