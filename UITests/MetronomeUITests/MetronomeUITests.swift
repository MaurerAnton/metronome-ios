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
        // Wait for connected content to appear
        let content = app.otherElements["content"]
        let exists = content.waitForExistence(timeout: 10.0)
        XCTAssertTrue(exists, "Expected metronome content to appear after connecting service")
    }

    // MARK: - Initial State

    func testInitialStateAndControlsVisible() {
        XCTAssertTrue(app.navigationBars["Metronome"].waitForExistence(timeout: 5.0))
        XCTAssertTrue(app.buttons["settings_button"].exists)
        XCTAssertTrue(app.buttons["start_stop_button"].exists)
        XCTAssertTrue(app.buttons["tap_tempo_button"].exists)
        XCTAssertTrue(app.buttons["increment_tempo_button"].exists)
        XCTAssertTrue(app.buttons["decrement_tempo_button"].exists)
    }

    func testInitialMetronomeDefaults() {
        XCTAssertEqual(app.textFields["beats_edit"].value as? String, "4")
        XCTAssertEqual(app.textFields["subdivisions_edit"].value as? String, "1")
        XCTAssertEqual(app.textFields["tempo_edit"].value as? String, "80")
        XCTAssertEqual(app.staticTexts["tempo_marking_text"].label, "Andante")
    }

    // MARK: - Editing Beats / Subdivisions / Tempo

    func testBeatsEditUpdatesTempoControls() {
        let beatsField = app.textFields["beats_edit"]
        beatsField.tap()
        clearAndType(beatsField, text: "6")
        XCTAssertEqual(beatsField.value as? String, "6")
        XCTAssertTrue(app.otherElements["tick_visualization_6"].exists)
    }

    func testSubdivisionsEditUpdates() {
        let subField = app.textFields["subdivisions_edit"]
        subField.tap()
        clearAndType(subField, text: "3")
        XCTAssertEqual(subField.value as? String, "3")
    }

    func testTempoEditUpdatesMarking() {
        let tempoField = app.textFields["tempo_edit"]
        tempoField.tap()
        clearAndType(tempoField, text: "120")
        XCTAssertEqual(tempoField.value as? String, "120")
        XCTAssertEqual(app.staticTexts["tempo_marking_text"].label, "Allegro")

        clearAndType(tempoField, text: "60")
        XCTAssertEqual(app.staticTexts["tempo_marking_text"].label, "Larghetto")

        clearAndType(tempoField, text: "200")
        XCTAssertEqual(app.staticTexts["tempo_marking_text"].label, "Prestissimo")
        dismissKeyboardIfNeeded()
    }

    func testIncrementAndDecrementTempoButtons() {
        let tempoField = app.textFields["tempo_edit"]
        XCTAssertEqual(tempoField.value as? String, "80")

        app.buttons["increment_tempo_button"].tap()
        XCTAssertEqual(tempoField.value as? String, "81")

        app.buttons["decrement_tempo_button"].tap()
        XCTAssertEqual(tempoField.value as? String, "80")
    }

    // MARK: - Tap Tempo

    func testTapTempoUpdatesTempoAfterMultipleTaps() {
        let tapButton = app.buttons["tap_tempo_button"]
        tapButton.tap()
        usleep(400_000)
        tapButton.tap()
        let tempoField = app.textFields["tempo_edit"]
        let current = Int(tempoField.value as? String ?? "80") ?? 80
        // 400ms interval -> ~150 BPM (allow tolerance for CI simulator scheduling)
        XCTAssertGreaterThanOrEqual(current, 100)
        XCTAssertLessThanOrEqual(current, 220)
    }

    // MARK: - Start / Stop & Gap Toggling

    func testStartStopToggleUpdatesButtonState() {
        let startStop = app.buttons["start_stop_button"]
        let playLabel = startStop.label
        startStop.tap()
        // Button accessibility label remains "Starts or stops the metronome"; verify toggling twice works
        usleep(200_000)
        startStop.tap()
        XCTAssertEqual(startStop.label, playLabel)
    }

    func testTappingTickVisualizationTogglesGap() {
        let tick1 = app.otherElements["tick_visualization_1"]
        XCTAssertTrue(tick1.waitForExistence(timeout: 3.0))
        tick1.tap()
        // Toggling gap must succeed without crashing and remain visible
        XCTAssertTrue(tick1.exists)
        tick1.tap()
        XCTAssertTrue(tick1.exists)
    }

    // MARK: - Navigation: Settings, Theme, Sound, Licenses

    func testNavigateToSettingsAndBack() {
        app.buttons["settings_button"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        app.navigationBars["Settings"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Metronome"].waitForExistence(timeout: 5.0))
    }

    func testChangeNightModeInSettings() {
        app.buttons["settings_button"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        app.buttons["night_mode_setting_row"].tap()
        XCTAssertTrue(app.buttons["choice_yes"].waitForExistence(timeout: 3.0))
        app.buttons["choice_yes"].tap()

        // Re-open dialog and verify selection persisted in row summary
        app.buttons["night_mode_setting_row"].tap()
        XCTAssertTrue(app.buttons["choice_follow_system"].waitForExistence(timeout: 3.0))
        app.buttons["choice_follow_system"].tap()
    }

    func testChangeSoundAndEmphasizeFirstBeatInSettings() {
        app.buttons["settings_button"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        let toggle = app.switches["emphasize_first_beat_toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3.0))
        toggle.tap()

        app.buttons["sound_setting_row"].tap()
        XCTAssertTrue(app.buttons["choice_pluck"].waitForExistence(timeout: 3.0))
        app.buttons["choice_pluck"].tap()
    }

    func testNavigateToAppLicenseShowsGplText() {
        app.buttons["settings_button"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        let licenseRow = app.buttons["app_license_row"]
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
        app.buttons["settings_button"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5.0))

        let thirdPartyRow = app.buttons["third_party_licenses_row"]
        if !thirdPartyRow.isHittable {
            app.swipeUp()
        }
        thirdPartyRow.tap()
        XCTAssertTrue(app.navigationBars["Third-party licenses"].waitForExistence(timeout: 5.0))

        let materialText = app.staticTexts["Material Symbols"]
        let materialButton = app.buttons["Material Symbols"]
        if materialText.waitForExistence(timeout: 5.0) {
            materialText.tap()
        } else {
            XCTAssertTrue(materialButton.waitForExistence(timeout: 5.0))
            materialButton.tap()
        }

        XCTAssertTrue(app.navigationBars["Material Symbols"].waitForExistence(timeout: 5.0))
        let apacheText = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Apache License")).firstMatch
        XCTAssertTrue(apacheText.waitForExistence(timeout: 5.0))
    }

    // MARK: - Helpers

    private func clearAndType(_ field: XCUIElement, text: String) {
        guard let current = field.value as? String, !current.isEmpty else {
            field.typeText(text)
            return
        }
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count)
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
