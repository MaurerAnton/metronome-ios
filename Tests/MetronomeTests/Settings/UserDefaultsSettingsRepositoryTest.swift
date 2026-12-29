// SPDX-License-Identifier: GPL-3.0-only
//
// UserDefaultsSettingsRepositoryTest.swift
// MetronomeTests
//
// Port of upstream DataStoreSettingsRepositoryTest.kt.

import XCTest
@testable import MetronomeCore

final class UserDefaultsSettingsRepositoryTest: XCTestCase {

    private var suiteName: String!
    private var repo: UserDefaultsSettingsRepository!

    override func setUp() {
        super.setUp()
        suiteName = "test.metronome.settings.\(UUID().uuidString)"
        repo = UserDefaultsSettingsRepository(suiteName: suiteName)
    }

    override func tearDown() {
        UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
        repo = nil
        suiteName = nil
        super.tearDown()
    }

    // MARK: - Beats

    func testBeatsDefaultValue() {
        XCTAssertEqual(Beats(Beats.DEFAULT_VALUE), repo.getBeatsValue())
    }

    func testBeatsRoundTrip() {
        let beats = Beats(6)
        repo.setBeats(beats)
        XCTAssertEqual(beats, repo.getBeatsValue())
    }

    // MARK: - Subdivisions

    func testSubdivisionsDefaultValue() {
        XCTAssertEqual(Subdivisions(Subdivisions.DEFAULT_VALUE), repo.getSubdivisionsValue())
    }

    func testSubdivisionsRoundTrip() {
        let subdivisions = Subdivisions(3)
        repo.setSubdivisions(subdivisions)
        XCTAssertEqual(subdivisions, repo.getSubdivisionsValue())
    }

    // MARK: - Gaps

    func testGapsDefaultValueIsEmpty() {
        XCTAssertTrue(repo.getGapsValue().isEmpty)
    }

    func testGapsRoundTrip() {
        let gaps = Gaps(sortedSet: [2, 4])
        repo.setGaps(gaps)
        XCTAssertEqual(gaps, repo.getGapsValue())
    }

    func testGapsEmptyRoundTrip() {
        repo.setGaps(Gaps(sortedSet: [1, 3]))
        repo.setGaps(Gaps())
        XCTAssertTrue(repo.getGapsValue().isEmpty)
    }

    // MARK: - Tempo

    func testTempoDefaultValue() {
        XCTAssertEqual(Tempo(Tempo.DEFAULT_VALUE), repo.getTempoValue())
    }

    func testTempoRoundTrip() {
        let tempo = Tempo(120)
        repo.setTempo(tempo)
        XCTAssertEqual(tempo, repo.getTempoValue())
    }

    // MARK: - EmphasizeFirstBeat

    func testEmphasizeFirstBeatDefaultIsTrue() {
        XCTAssertTrue(repo.getEmphasizeFirstBeatValue())
    }

    func testEmphasizeFirstBeatRoundTripFalse() {
        repo.setEmphasizeFirstBeat(false)
        XCTAssertFalse(repo.getEmphasizeFirstBeatValue())
    }

    func testEmphasizeFirstBeatRoundTripTrue() {
        repo.setEmphasizeFirstBeat(false)
        repo.setEmphasizeFirstBeat(true)
        XCTAssertTrue(repo.getEmphasizeFirstBeatValue())
    }

    // MARK: - Sound

    func testSoundDefaultIsSquareWave() {
        XCTAssertEqual(.squareWave, repo.getSoundValue())
    }

    func testSoundRoundTrip() {
        repo.setSound(.sineWave)
        XCTAssertEqual(.sineWave, repo.getSoundValue())
    }

    func testAllSoundsRoundTrip() {
        for sound in Sound.allCases {
            repo.setSound(sound)
            XCTAssertEqual(sound, repo.getSoundValue())
        }
    }

    // MARK: - NightMode

    func testNightModeDefaultIsFollowSystem() {
        XCTAssertEqual(.followSystem, repo.getNightModeValue())
    }

    func testNightModeRoundTrip() {
        repo.setNightMode(.yes)
        XCTAssertEqual(.yes, repo.getNightModeValue())
    }

    func testAllNightModesRoundTrip() {
        for nightMode in AppNightMode.allCases {
            repo.setNightMode(nightMode)
            XCTAssertEqual(nightMode, repo.getNightModeValue())
        }
    }

    // MARK: - PostNotificationsPermissionRequested

    func testPostNotificationsPermissionRequestedDefaultIsFalse() {
        XCTAssertFalse(repo.getPostNotificationsPermissionRequestedValue())
    }

    func testPostNotificationsPermissionRequestedRoundTrip() {
        repo.setPostNotificationsPermissionRequested(true)
        XCTAssertTrue(repo.getPostNotificationsPermissionRequestedValue())
    }

    func testPersistenceAcrossRepositoryReload() {
        repo.setBeats(Beats(7))
        repo.setTempo(Tempo(144))
        repo.setGaps(Gaps(sortedSet: [1, 5]))
        repo.setSound(.pluck)
        repo.setNightMode(.yes)
        let reloaded = UserDefaultsSettingsRepository(suiteName: suiteName)
        XCTAssertEqual(Beats(7), reloaded.getBeatsValue())
        XCTAssertEqual(Tempo(144), reloaded.getTempoValue())
        XCTAssertEqual(Gaps(sortedSet: [1, 5]), reloaded.getGapsValue())
        XCTAssertEqual(.pluck, reloaded.getSoundValue())
        XCTAssertEqual(.yes, reloaded.getNightModeValue())
    }
}
