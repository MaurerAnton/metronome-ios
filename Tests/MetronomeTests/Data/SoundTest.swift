// SPDX-License-Identifier: GPL-3.0-only
//
// SoundTest.swift
// MetronomeTests
//
// Port of upstream SoundTest.kt.

import XCTest
@testable import MetronomeCore

final class SoundTest: XCTestCase {

    func testSquareWavePreferenceValue() {
        XCTAssertEqual(.squareWave, Sound.forPreferenceValue(PreferenceConstants.soundValueSquareWave))
    }

    func testSineWavePreferenceValue() {
        XCTAssertEqual(.sineWave, Sound.forPreferenceValue(PreferenceConstants.soundValueSineWave))
    }

    func testRissetDrumPreferenceValue() {
        XCTAssertEqual(.rissetDrum, Sound.forPreferenceValue(PreferenceConstants.soundValueRissetDrum))
    }

    func testPluckPreferenceValue() {
        XCTAssertEqual(.pluck, Sound.forPreferenceValue(PreferenceConstants.soundValuePluck))
    }

    func testUnknownPreferenceValueFallsBackToSquareWave() {
        XCTAssertEqual(.squareWave, Sound.forPreferenceValue("unknown"))
    }

    func testSoundFileNames() {
        XCTAssertEqual("square_wave_strong.wav", Sound.squareWave.strongSoundFilename)
        XCTAssertEqual("sine_wave_weak.wav", Sound.sineWave.weakSoundFilename)
        XCTAssertEqual("risset_drum_sub.wav", Sound.rissetDrum.subSoundFilename)
        XCTAssertEqual("pluck_strong.wav", Sound.pluck.filename(for: .strong))
    }
}
