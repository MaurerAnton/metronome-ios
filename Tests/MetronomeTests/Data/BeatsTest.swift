// SPDX-License-Identifier: GPL-3.0-only
//
// BeatsTest.swift
// MetronomeTests
//
// Port of upstream BeatsTest.kt.

import XCTest
@testable import MetronomeCore

final class BeatsTest: XCTestCase {

    func testDefaultValue() {
        XCTAssertEqual(Beats.DEFAULT_VALUE, Beats().value)
    }

    func testMinValue() {
        XCTAssertEqual(Beats.MIN_VALUE, Beats(Beats.MIN_VALUE).value)
    }

    func testMaxValue() {
        XCTAssertEqual(Beats.MAX_VALUE, Beats(Beats.MAX_VALUE).value)
    }

    func testValidParsing() throws {
        XCTAssertEqual(Beats(1), try Beats.parse(1))
        XCTAssertEqual(Beats(8), try Beats.parse(8))
    }

    func testBelowMinThrows() {
        XCTAssertThrowsError(try Beats.parse(Beats.MIN_VALUE - 1)) { error in
            XCTAssertEqual(error as? DomainValidationError, .beatsOutOfRange(0))
        }
    }

    func testAboveMaxThrows() {
        XCTAssertThrowsError(try Beats.parse(Beats.MAX_VALUE + 1)) { error in
            XCTAssertEqual(error as? DomainValidationError, .beatsOutOfRange(9))
        }
    }

    func testZeroThrows() {
        XCTAssertThrowsError(try Beats.parse(0)) { error in
            XCTAssertEqual(error as? DomainValidationError, .beatsOutOfRange(0))
        }
    }

    func testNegativeThrows() {
        XCTAssertThrowsError(try Beats.parse(-1)) { error in
            XCTAssertEqual(error as? DomainValidationError, .beatsOutOfRange(-1))
        }
    }
}
