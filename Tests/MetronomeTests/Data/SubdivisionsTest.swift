// SPDX-License-Identifier: GPL-3.0-only
//
// SubdivisionsTest.swift
// MetronomeTests
//
// Port of upstream SubdivisionsTest.kt.

import XCTest
@testable import MetronomeCore

final class SubdivisionsTest: XCTestCase {

    func testDefaultValue() {
        XCTAssertEqual(Subdivisions.DEFAULT_VALUE, Subdivisions().value)
    }

    func testMinValue() {
        XCTAssertEqual(Subdivisions.MIN_VALUE, Subdivisions(Subdivisions.MIN_VALUE).value)
    }

    func testMaxValue() {
        XCTAssertEqual(Subdivisions.MAX_VALUE, Subdivisions(Subdivisions.MAX_VALUE).value)
    }

    func testBelowMinThrows() {
        XCTAssertThrowsError(try Subdivisions.parse(Subdivisions.MIN_VALUE - 1)) { error in
            XCTAssertEqual(error as? DomainValidationError, .subdivisionsOutOfRange(0))
        }
    }

    func testAboveMaxThrows() {
        XCTAssertThrowsError(try Subdivisions.parse(Subdivisions.MAX_VALUE + 1)) { error in
            XCTAssertEqual(error as? DomainValidationError, .subdivisionsOutOfRange(5))
        }
    }

    func testZeroThrows() {
        XCTAssertThrowsError(try Subdivisions.parse(0)) { error in
            XCTAssertEqual(error as? DomainValidationError, .subdivisionsOutOfRange(0))
        }
    }
}
