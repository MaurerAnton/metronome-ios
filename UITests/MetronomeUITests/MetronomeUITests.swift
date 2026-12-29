// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeUITests.swift
// MetronomeUITests
//
// Port of upstream InstrumentedTest.kt and MetronomeContentScalingTest.kt to XCUITest.

import XCTest

final class MetronomeUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-UITesting"]
        app.launch()
        let content = app.descendants(matching: .any)["content"]
        let exists = content.waitForExistence(timeout: 10.0)
        XCTAssertTrue(exists, "Expected metronome content to appear after connecting service")
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    // MARK: - Initial State

    func testInitialStateAndControlsVisible() {
        XCTAssertTrue(app.navigationBars["Metronome"].waitForExistence(timeout: 5.0))
        XCTAssertTrue(element("settings_button").exists)
        XCTAssertTrue(element("start_stop_button").exists)
        XCTAssertTrue(element("tap_tempo_button").exists)
        XCTAssertTrue(element("increment_tempo_button").exists)
        XCTAssertTrue(element("decrement_tempo_button").exists)
    }

    func testInitialMetronomeDefaults() {
        XCTAssertEqual(element("beats_edit").value as? String, "4")
        XCTAssertEqual(element("subdivisions_edit").value as? String, "1")
        XCTAssertEqual(element("tempo_edit").value as? String, "80")
        XCTAssertEqual(element("tempo_marking_text").label, "Andante")
    }

    // MARK: - Editing Beats / Subdivisions / Tempo

    func testBeatsEditUpdatesControls() {
        let beatsField = element("beats_edit")
        clearAndType(beatsField, text: "6")
        XCTAssertEqual(beatsField.value as? String, "6")
        XCTAssertTrue(element("tick_visualization_6").exists)
    }

    func testSubdivisionsEditUpdates() {
        let subField = element("subdivisions_edit")
        clearAndType(subField, text: "3")
        XCTAssertEqual(subField.value as? String, "3")
    }

    func testTempoEditUpdatesMarking() {
        let tempoField = element("tempo_edit")
        clearAndType(tempoField, text: "120")
        XCTAssertEqual(tempoField.value as? String, "120")
        XCTAssertEqual(element("tempo_marking_text").label, "Allegro")

        clearAndType(tempoField, text: "60")
        XCTAssertEqual(element("tempo_marking_text").label, "Larghetto")

        clearAndType(tempoField, text: "200")
        XCTAssertEqual(element("tempo_marking_text").label, "Prestissimo")
        dismissKeyboardIfNeeded()
    }

    func testIncrementAndDecrementTempoButtons() {
        let tempoField = element("tempo_edit")
        XCTAssertEqual(tempoField.value as? String, "80")

        element("increment_tempo_button").tap()
        XCTAssertEqual(tempoField.value as? String, "81")

        element("decrement_tempo_button").tap()
        XCTAssertEqual(tempoField.value as? String, "80")
    }

    // MARK: - Tap Tempo

    func testTapTempoUpdatesTempoAfterMultipleTaps() {
        let tapButton = element("tap_tempo_button")
        tapButton.tap()
        usleep(250_000)
        tapButton.tap()
        let tempoField = element("tempo_edit")
        let current = Int(tempoField.value as? String ?? "80") ?? 80
        XCTAssertNotEqual(current, 80, "Expected tap tempo to update BPM from default 80")
        XCTAssertGreaterThanOrEqual(current, 30)
        XCTAssertLessThanOrEqual(current, 252)
    }

    // MARK: - Start / Stop & Gap Toggling

    func testStartStopToggle() {
        let startStop = element("start_stop_button")
        startStop.tap()
        usleep(250_000)
        startStop.tap()
        XCTAssertTrue(element("content").waitForExistence(timeout: 3.0))
    }

    func testTappingTickVisualizationTogglesGap() {
        let tick1 = element("tick_visualization_1")
        XCTAssertTrue(tick1.waitForExistence(timeout: 3.0))
        tick1.tap()
        XCTAssertTrue(tick1.exists)
        tick1.tap()
        XCTAssertTrue(tick1.exists)
    }

    // MARK: - Navigation: Settings, Theme, Sound, Licenses

    func testNavigateToSettingsAndBack() {
        element("settings_button").tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        app.navigationBars["Settings"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Metronome"].waitForExistence(timeout: 5.0))
    }

    func testChangeNightModeInSettings() {
        element("settings_button").tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        element("night_mode_setting_row").tap()
        let darkChoice = element("choice_yes")
        XCTAssertTrue(darkChoice.waitForExistence(timeout: 3.0))
        darkChoice.tap()

        element("night_mode_setting_row").tap()
        let followChoice = element("choice_follow_system")
        XCTAssertTrue(followChoice.waitForExistence(timeout: 3.0))
        followChoice.tap()
    }

    func testChangeSoundAndEmphasizeFirstBeatInSettings() {
        element("settings_button").tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        let toggle = element("emphasize_first_beat_toggle")
        XCTAssertTrue(toggle.waitForExistence(timeout: 3.0))
        toggle.tap()

        element("sound_setting_row").tap()
        let pluckChoice = element("choice_pluck")
        XCTAssertTrue(pluckChoice.waitForExistence(timeout: 3.0))
        pluckChoice.tap()
    }

    func testNavigateToAppLicenseShowsGplText() {
        element("settings_button").tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        let licenseRow = element("app_license_row")
        if !licenseRow.isHittable {
            app.swipeUp()
        }
        licenseRow.tap()
        XCTAssertTrue(app.navigationBars["GNU GPLv3"].waitForExistence(timeout: 5.0))
        let gplText = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "GNU GENERAL PUBLIC LICENSE")).firstMatch
        XCTAssertTrue(gplText.waitForExistence(timeout: 5.0))

        app.navigationBars["GNU GPLv3"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))
    }

    func testNavigateToThirdPartyLicensesAndMaterialSymbols() {
        element("settings_button").tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        let thirdPartyRow = element("third_party_licenses_row")
        if !thirdPartyRow.isHittable {
            app.swipeUp()
        }
        thirdPartyRow.tap()
        XCTAssertTrue(app.navigationBars["Third-party licenses"].waitForExistence(timeout: 5.0))

        let materialRow = element("third_party_library_Material Symbols")
        XCTAssertTrue(materialRow.waitForExistence(timeout: 5.0))
        materialRow.tap()

        XCTAssertTrue(app.navigationBars["Material Symbols"].waitForExistence(timeout: 5.0))
        let apacheText = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Apache License")).firstMatch
        XCTAssertTrue(apacheText.waitForExistence(timeout: 5.0))
    }

    // MARK: - Helpers

    private func clearAndType(_ field: XCUIElement, text: String) {
        // Tap near the trailing edge so the insertion caret is placed after existing text
        // even when the TextField uses centered alignment for single digits.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).tap()
        let current = field.value as? String ?? ""
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(current.count, 1))
        field.typeText(deleteString + text)
    }

    private func dismissKeyboardIfNeeded() {
        if app.keyboards.count > 0 {
            if app.buttons["Return"].exists {
                app.buttons["Return"].tap()
            } else if app.keyboards.buttons["Done"].exists {
                app.keyboards.buttons["Done"].tap()
            } else {
                app.navigationBars["Metronome"].tap()
            }
        }
    }
}
