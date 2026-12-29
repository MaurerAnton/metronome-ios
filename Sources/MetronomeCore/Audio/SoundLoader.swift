// SPDX-License-Identifier: GPL-3.0-only
//
// SoundLoader.swift
// Metronome
//
// Port of upstream com.bobek.metronome.audio.SoundLoader.

import Foundation

public enum SoundLoaderError: Error, Equatable, LocalizedError, Sendable {
    case dataMarkerNotFound
    case tooShortDataChunk

    public var errorDescription: String? {
        switch self {
        case .dataMarkerNotFound:
            return "Could not find data marker in the content"
        case .tooShortDataChunk:
            return "Too short data chunk"
        }
    }
}

/// Parses raw IEEE 754 32-bit little-endian PCM float WAV files by locating the `data` chunk,
/// matching upstream `SoundLoader.readDataFromWavPcmFloat`.
public enum SoundLoader {
    private static let dataMarker: [UInt8] = Array("data".utf8)
    private static let dataChunkHeaderSize = 8

    public static func readDataFromWavPcmFloat(_ data: Data) throws -> [Float] {
        let bytes = Array(data)
        guard let markerIndex = findSubsequence(dataMarker, in: bytes) else {
            throw SoundLoaderError.dataMarkerNotFound
        }

        let startOfSound = markerIndex + dataChunkHeaderSize
        guard startOfSound <= bytes.count else {
            throw SoundLoaderError.tooShortDataChunk
        }

        let payloadCount = bytes.count - startOfSound
        let frameCount = payloadCount / MemoryLayout<Float>.size
        guard frameCount > 0 else {
            return []
        }

        var floats = [Float](repeating: 0, count: frameCount)
        let payloadSlice = bytes[startOfSound..<(startOfSound + frameCount * MemoryLayout<Float>.size)]
        _ = floats.withUnsafeMutableBytes { dest in
            payloadSlice.withUnsafeBytes { src in
                dest.copyMemory(from: src)
            }
        }
        if !isHostLittleEndian {
            for i in floats.indices {
                floats[i] = Float(bitPattern: floats[i].bitPattern.byteSwapped)
            }
        }
        return floats
    }

    public static func readDataFromWavPcmFloat(inputStream: InputStream) throws -> [Float] {
        inputStream.open()
        defer { inputStream.close() }
        var data = Data()
        let bufferSize = 4096
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        while inputStream.hasBytesAvailable {
            let count = inputStream.read(&buffer, maxLength: bufferSize)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return try readDataFromWavPcmFloat(data)
    }

    private static var isHostLittleEndian: Bool {
        let number: UInt16 = 1
        return number.littleEndian == number
    }

    private static func findSubsequence(_ pattern: [UInt8], in haystack: [UInt8]) -> Int? {
        guard !pattern.isEmpty, haystack.count >= pattern.count else { return nil }
        let limit = haystack.count - pattern.count
        for i in 0...limit {
            var matched = true
            for j in 0..<pattern.count where haystack[i + j] != pattern[j] {
                matched = false
                break
            }
            if matched { return i }
        }
        return nil
    }
}
