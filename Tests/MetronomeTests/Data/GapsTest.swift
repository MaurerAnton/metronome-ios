// SPDX-License-Identifier: GPL-3.0-only
//
// GapsTest.swift
// MetronomeTests
//
// Port of upstream GapsTest.kt.

import XCTest
@testable import MetronomeCore

final class GapsTest: XCTestCase {

    func testEmptyGapsIsValid() {
        XCTAssertTrue(Gaps().values.isEmpty)
    }

    func testValidGapIndicesAreAccepted() {
        let gaps = Gaps(sortedSet: [1, 4, 8])
        XCTAssertEqual([1, 4, 8], gaps.values)
    }

    func testMinValidGapIndex() {
        XCTAssertNoThrow(Gaps(sortedSet: [Beats.MIN_VALUE]))
    }

    func testMaxValidGapIndex() {
        XCTAssertNoThrow(Gaps(sortedSet: [Beats.MAX_VALUE]))
    }

    func testGapBelowMinThrows() {
        XCTAssertThrowsError(try Gaps.parse([Beats.MIN_VALUE - 1])) { error in
            XCTAssertEqual(error as? DomainValidationError, .gapIndexOutOfRange(0))
        }
    }

    func testGapAboveMaxThrows() {
        XCTAssertThrowsError(try Gaps.parse([Beats.MAX_VALUE + 1])) { error in
            XCTAssertEqual(error as? DomainValidationError, .gapIndexOutOfRange(9))
        }
    }

    func testZeroGapIndexThrows() {
        XCTAssertThrowsError(try Gaps.parse([0])) { error in
            XCTAssertEqual(error as? DomainValidationError, .gapIndexOutOfRange(0))
        }
    }

    func testToggleAddsMissingGap() {
        let gaps = Gaps().toggle(3)
        XCTAssertEqual([3], gaps.values)
    }

    func testToggleRemovesPresentGap() {
        let gaps = Gaps(sortedSet: [3]).toggle(3)
        XCTAssertTrue(gaps.values.isEmpty)
    }

    func testTogglePreservesOtherGaps() {
        let gaps = Gaps(sortedSet: [1, 3]).toggle(2)
        XCTAssertEqual([1, 2, 3], gaps.values)
    }

    func testToggleIsIdempotentWhenAppliedTwice() {
        let original = Gaps(sortedSet: [2])
        XCTAssertEqual(original, original.toggle(2).toggle(2))
    }

    func testValueIsSortedAscending() {
        let gaps = Gaps(sortedSet: [5, 1, 3])
        XCTAssertEqual([1, 3, 5], gaps.values)
    }

    func testSerializationAndDeserializationRoundTrip() {
        let gaps = Gaps(sortedSet: [2, 4, 7])
        XCTAssertEqual("2,4,7", gaps.serialized())
        XCTAssertEqual(gaps, Gaps.deserialize("2,4,7"))
        XCTAssertEqual(Gaps(), Gaps.deserialize(""))
    }
}
