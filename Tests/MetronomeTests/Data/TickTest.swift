// SPDX-License-Identifier: GPL-3.0-only
//
// TickTest.swift
// MetronomeTests
//
// Port of upstream TickTest.kt.

import XCTest
@testable import MetronomeCore

final class TickTest: XCTestCase {

    func testValidTickStoresAllFields() {
        let tick = Tick(beat: 1, type: .strong, gap: false)
        XCTAssertEqual(1, tick.beat)
        XCTAssertEqual(.strong, tick.type)
        XCTAssertFalse(tick.gap)
    }

    func testGapTickIsStored() {
        let tick = Tick(beat: 3, type: .weak, gap: true)
        XCTAssertTrue(tick.gap)
    }

    func testBeatAtMinIsValid() {
        XCTAssertNoThrow(Tick(beat: Beats.MIN_VALUE, type: .weak, gap: false))
    }

    func testBeatAtMaxIsValid() {
        XCTAssertNoThrow(Tick(beat: Beats.MAX_VALUE, type: .sub, gap: false))
    }

    func testBeatBelowMinThrows() {
        XCTAssertThrowsError(try Tick.validated(beat: Beats.MIN_VALUE - 1, type: .weak, gap: false)) { error in
            XCTAssertEqual(error as? DomainValidationError, .tickBeatOutOfRange(0))
        }
    }

    func testBeatAboveMaxThrows() {
        XCTAssertThrowsError(try Tick.validated(beat: Beats.MAX_VALUE + 1, type: .weak, gap: false)) { error in
            XCTAssertEqual(error as? DomainValidationError, .tickBeatOutOfRange(9))
        }
    }

    func testZeroBeatThrows() {
        XCTAssertThrowsError(try Tick.validated(beat: 0, type: .strong, gap: false)) { error in
            XCTAssertEqual(error as? DomainValidationError, .tickBeatOutOfRange(0))
        }
    }

    func testAllTickTypesAreAccepted() {
        for type in TickType.allCases {
            XCTAssertNoThrow(Tick(beat: 1, type: type, gap: false))
        }
    }
}
