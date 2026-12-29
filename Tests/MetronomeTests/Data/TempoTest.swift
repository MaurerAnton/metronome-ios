// SPDX-License-Identifier: GPL-3.0-only
//
// TempoTest.swift
// MetronomeTests
//
// Port of upstream TempoTest.kt.

import XCTest
@testable import MetronomeCore

final class TempoTest: XCTestCase {

    func testDefaultValue() {
        XCTAssertEqual(Tempo.DEFAULT_VALUE, Tempo().value)
    }

    func testMinValue() {
        XCTAssertEqual(Tempo.MIN_VALUE, Tempo(Tempo.MIN_VALUE).value)
    }

    func testMaxValue() {
        XCTAssertEqual(Tempo.MAX_VALUE, Tempo(Tempo.MAX_VALUE).value)
    }

    func testBelowMinThrows() {
        XCTAssertThrowsError(try Tempo.parse(Tempo.MIN_VALUE - 1)) { error in
            XCTAssertEqual(error as? DomainValidationError, .tempoOutOfRange(29))
        }
    }

    func testAboveMaxThrows() {
        XCTAssertThrowsError(try Tempo.parse(Tempo.MAX_VALUE + 1)) { error in
            XCTAssertEqual(error as? DomainValidationError, .tempoOutOfRange(253))
        }
    }

    func testMarkingForDefaultTempo() {
        XCTAssertEqual(TempoMarking.andante, Tempo().marking)
    }

    func testMarkingForMinTempo() {
        XCTAssertEqual(TempoMarking.largo, Tempo(Tempo.MIN_VALUE).marking)
    }

    func testMarkingForMaxTempo() {
        XCTAssertEqual(TempoMarking.prestissimo, Tempo(Tempo.MAX_VALUE).marking)
    }

    func testClamped() {
        XCTAssertEqual(Tempo(Tempo.MIN_VALUE), Tempo.clamped(-100))
        XCTAssertEqual(Tempo(Tempo.MAX_VALUE), Tempo.clamped(500))
        XCTAssertEqual(Tempo(123), Tempo.clamped(123))
    }
}
