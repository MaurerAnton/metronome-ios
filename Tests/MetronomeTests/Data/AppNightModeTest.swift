// SPDX-License-Identifier: GPL-3.0-only
//
// AppNightModeTest.swift
// MetronomeTests
//
// Port of upstream AppNightModeTest.kt.

import XCTest
@testable import MetronomeCore

final class AppNightModeTest: XCTestCase {

    func testFollowSystemPreferenceValue() {
        XCTAssertEqual(
            .followSystem,
            AppNightMode.forPreferenceValue(PreferenceConstants.nightModeValueFollowSystem)
        )
    }

    func testNoPreferenceValue() {
        XCTAssertEqual(
            .no,
            AppNightMode.forPreferenceValue(PreferenceConstants.nightModeValueNo)
        )
    }

    func testYesPreferenceValue() {
        XCTAssertEqual(
            .yes,
            AppNightMode.forPreferenceValue(PreferenceConstants.nightModeValueYes)
        )
    }

    func testUnknownPreferenceValueFallsBackToFollowSystem() {
        XCTAssertEqual(
            .followSystem,
            AppNightMode.forPreferenceValue("unknown")
        )
    }
}
