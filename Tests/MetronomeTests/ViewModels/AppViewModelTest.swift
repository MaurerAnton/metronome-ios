// SPDX-License-Identifier: GPL-3.0-only
//
// AppViewModelTest.swift
// MetronomeTests
//
// Port of upstream AppViewModelTest.kt.

import XCTest
import Combine
@testable import MetronomeCore

final class AppViewModelTest: XCTestCase {

    private let debounce: TimeInterval = 0.05

    func testInitialStateLoadsFromSettings() {
        let settings = FakeSettingsRepository(nightMode: .yes)
        let viewModel = AppViewModel(settingsRepository: settings, debounceInterval: debounce)
        XCTAssertEqual(.yes, viewModel.nightMode)
    }

    func testSetNightModeUpdatesState() {
        let viewModel = AppViewModel(settingsRepository: FakeSettingsRepository(), debounceInterval: debounce)
        viewModel.setNightMode(.no)
        XCTAssertEqual(.no, viewModel.nightMode)
    }

    func testNightModePersistedToSettingsAfterDebounce() {
        let settings = FakeSettingsRepository()
        let viewModel = AppViewModel(settingsRepository: settings, debounceInterval: debounce)

        viewModel.setNightMode(.yes)
        XCTAssertFalse(settings.nightModeWritten, "Should not write before debounce expires")

        let expectation = expectation(description: "Night mode persisted after debounce")
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce + 0.08) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)

        XCTAssertTrue(settings.nightModeWritten)
        XCTAssertEqual(.yes, settings.writtenNightMode)
    }

    func testInitialValueNotPersistedToSettings() {
        let settings = FakeSettingsRepository()
        _ = AppViewModel(settingsRepository: settings, debounceInterval: debounce)

        let expectation = expectation(description: "Wait past debounce")
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce + 0.08) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)

        XCTAssertFalse(settings.nightModeWritten)
    }

    func testMultipleRapidChangesCoalesceIntoSinglePersist() {
        let settings = FakeSettingsRepository()
        let viewModel = AppViewModel(settingsRepository: settings, debounceInterval: debounce)

        viewModel.setNightMode(.yes)
        viewModel.setNightMode(.no)
        viewModel.setNightMode(.yes)

        let expectation = expectation(description: "Debounced write")
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce + 0.08) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)

        XCTAssertEqual(1, settings.nightModeWriteCount)
        XCTAssertEqual(.yes, settings.writtenNightMode)
    }
}
