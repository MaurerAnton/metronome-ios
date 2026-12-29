// SPDX-License-Identifier: GPL-3.0-only
//
// SoundLoaderTest.swift
// MetronomeTests
//
// Port of upstream SoundLoaderTest.kt using bundled WAV fixtures.

import XCTest
@testable import MetronomeCore

final class SoundLoaderTest: XCTestCase {

    private func fixtureData(_ name: String) throws -> Data {
        guard let url = Bundle(for: SoundLoaderTest.self).url(forResource: name, withExtension: "wav") else {
            XCTFail("Missing fixture \(name).wav in unit test bundle")
            return Data()
        }
        return try Data(contentsOf: url)
    }

    func testSingleFrame() throws {
        let data = try fixtureData("singleFrame")
        let floats = try SoundLoader.readDataFromWavPcmFloat(data)
        XCTAssertEqual([Float(1.0)], floats)
    }

    func testNoContent() throws {
        let data = try fixtureData("no_payload")
        let floats = try SoundLoader.readDataFromWavPcmFloat(data)
        XCTAssertEqual([], floats)
    }

    func testInvalidData() throws {
        let data = try fixtureData("invalid_data")
        XCTAssertThrowsError(try SoundLoader.readDataFromWavPcmFloat(data)) { error in
            XCTAssertEqual(error as? SoundLoaderError, .tooShortDataChunk)
        }
    }

    func testNoDataMarker() throws {
        let data = try fixtureData("no_data_marker")
        XCTAssertThrowsError(try SoundLoader.readDataFromWavPcmFloat(data)) { error in
            XCTAssertEqual(error as? SoundLoaderError, .dataMarkerNotFound)
        }
    }

    func testInputStreamVariant() throws {
        let data = try fixtureData("singleFrame")
        let stream = InputStream(data: data)
        let floats = try SoundLoader.readDataFromWavPcmFloat(inputStream: stream)
        XCTAssertEqual([Float(1.0)], floats)
    }

    func testSoundProviderLoadsAll12BundledClickSamples() {
        let appBundle = Bundle(for: SoundLoaderTestBundleMarker.self)
        let mainBundle = Bundle.main
        let provider = SoundProvider(bundle: mainBundle, subdirectory: "Sounds")
        let providerFallback = SoundProvider(bundle: appBundle, subdirectory: "Sounds")
        let active = provider.loadedKeys.isEmpty ? providerFallback : provider
        XCTAssertEqual(12, active.loadedKeys.count)
        for sound in Sound.allCases {
            for tickType in TickType.allCases {
                let samples = active.getTickSound(tickType: tickType, sound: sound)
                XCTAssertFalse(samples.isEmpty, "Expected non-empty PCM data for \(sound.rawValue) / \(tickType)")
                XCTAssertTrue(samples.allSatisfy(\.isFinite))
            }
        }
        // Verify exact sample counts from upstream WAV assets
        XCTAssertEqual(2400, active.getTickSound(tickType: .strong, sound: .squareWave).count)
        XCTAssertEqual(2400, active.getTickSound(tickType: .weak, sound: .sineWave).count)
        XCTAssertEqual(4800, active.getTickSound(tickType: .sub, sound: .rissetDrum).count)
        XCTAssertEqual(4800, active.getTickSound(tickType: .strong, sound: .pluck).count)
    }

    func testSoundNotLoadedExceptionDescription() {
        let err = SoundNotLoadedException(resourceId: "missing.wav")
        XCTAssertEqual("Sound with resource missing.wav is not loaded", err.errorDescription)
    }
}

private final class SoundLoaderTestBundleMarker {}
