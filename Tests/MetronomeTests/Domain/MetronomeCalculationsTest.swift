// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeCalculationsTest.swift
// MetronomeTests
//
// Port of upstream MetronomeCalculationsTest.kt (MetronomeTickTest).

import XCTest
@testable import MetronomeCore

final class MetronomeCalculationsTest: XCTestCase {

    // MARK: - getCurrentBeat

    func testFirstTickIsFirstBeat() {
        XCTAssertEqual(1, MetronomeCalculations.getCurrentBeat(TickPosition()))
    }

    func testBeatIsOneBasedBeatInBar() {
        XCTAssertEqual(3, MetronomeCalculations.getCurrentBeat(TickPosition(beatInBar: 2, subdivisionIndex: 1)))
    }

    // MARK: - getCurrentTickType

    func testFirstTickIsStrongWhenEmphasizeFirstBeatEnabled() {
        XCTAssertEqual(
            .strong,
            MetronomeCalculations.getCurrentTickType(TickPosition(), emphasizeFirstBeat: true)
        )
    }

    func testFirstTickIsWeakWhenEmphasizeFirstBeatDisabled() {
        XCTAssertEqual(
            .weak,
            MetronomeCalculations.getCurrentTickType(TickPosition(), emphasizeFirstBeat: false)
        )
    }

    func testBeatStartIsWeak() {
        XCTAssertEqual(
            .weak,
            MetronomeCalculations.getCurrentTickType(TickPosition(beatInBar: 1), emphasizeFirstBeat: true)
        )
    }

    func testSubdivisionIsSubType() {
        XCTAssertEqual(
            .sub,
            MetronomeCalculations.getCurrentTickType(
                TickPosition(beatInBar: 0, subdivisionIndex: 1),
                emphasizeFirstBeat: true
            )
        )
    }

    // MARK: - isGap

    func testBeatInGapSetIsGap() {
        XCTAssertTrue(MetronomeCalculations.isGap(beat: 2, gapIndices: [2, 4]))
    }

    func testBeatNotInGapSetIsNotGap() {
        XCTAssertFalse(MetronomeCalculations.isGap(beat: 3, gapIndices: [2, 4]))
    }

    func testEmptyGapSetIsNeverGap() {
        XCTAssertFalse(MetronomeCalculations.isGap(beat: 1, gapIndices: []))
    }

    // MARK: - calculateBeatSize

    func testBeatSizeAt60Bpm() {
        XCTAssertEqual(48_000, MetronomeCalculations.calculateBeatSize(tempo: 60))
    }

    func testBeatSizeAt120Bpm() {
        XCTAssertEqual(24_000, MetronomeCalculations.calculateBeatSize(tempo: 120))
    }

    // MARK: - calculateSubdivisionOffset

    func testSubdivisionOffsetsSplitBeatEvenly() {
        XCTAssertEqual(0, MetronomeCalculations.calculateSubdivisionOffset(subdivisionIndex: 0, beatSize: 48_000, subdivisions: 4))
        XCTAssertEqual(12_000, MetronomeCalculations.calculateSubdivisionOffset(subdivisionIndex: 1, beatSize: 48_000, subdivisions: 4))
        XCTAssertEqual(36_000, MetronomeCalculations.calculateSubdivisionOffset(subdivisionIndex: 3, beatSize: 48_000, subdivisions: 4))
    }

    func testLastSubdivisionOffsetIsExactlyBeatSizeEvenIfNotDivisible() {
        XCTAssertEqual(10, MetronomeCalculations.calculateSubdivisionOffset(subdivisionIndex: 3, beatSize: 10, subdivisions: 3))
    }

    // MARK: - getNextSubdivisionIndex

    func testNextSubdivisionIndexFromBeatStart() {
        XCTAssertEqual(
            1,
            MetronomeCalculations.getNextSubdivisionIndex(
                tickStartInBeat: 0,
                framesWritten: 2_000,
                beatSize: 48_000,
                subdivisions: 4
            )
        )
    }

    func testNextSubdivisionIndexIsNeverCurrentTickWhenNothingWrittenYet() {
        XCTAssertEqual(
            2,
            MetronomeCalculations.getNextSubdivisionIndex(
                tickStartInBeat: 12_000,
                framesWritten: 0,
                beatSize: 48_000,
                subdivisions: 4
            )
        )
    }

    func testNextSubdivisionIndexSkipsPassedSubdivisions() {
        XCTAssertEqual(
            3,
            MetronomeCalculations.getNextSubdivisionIndex(
                tickStartInBeat: 0,
                framesWritten: 30_000,
                beatSize: 48_000,
                subdivisions: 4
            )
        )
    }

    func testNextSubdivisionIndexIsSubdivisionStartingExactlyWhereWritingEnded() {
        XCTAssertEqual(
            1,
            MetronomeCalculations.getNextSubdivisionIndex(
                tickStartInBeat: 0,
                framesWritten: 12_000,
                beatSize: 48_000,
                subdivisions: 4
            )
        )
    }

    func testNextSubdivisionIndexIsNextBeatWithoutSubdivisions() {
        XCTAssertEqual(
            1,
            MetronomeCalculations.getNextSubdivisionIndex(
                tickStartInBeat: 0,
                framesWritten: 2_000,
                beatSize: 48_000,
                subdivisions: 1
            )
        )
    }

    func testNextSubdivisionIndexIsNextBeatAfterLastSubdivision() {
        XCTAssertEqual(
            2,
            MetronomeCalculations.getNextSubdivisionIndex(
                tickStartInBeat: 24_000,
                framesWritten: 2_000,
                beatSize: 48_000,
                subdivisions: 2
            )
        )
    }

    // MARK: - calculateFramesUntilNextTick

    func testFramesUntilNextTickIsSubdivisionPeriod() {
        XCTAssertEqual(
            12_000,
            MetronomeCalculations.calculateFramesUntilNextTick(
                TickPosition(),
                framesWritten: 2_000,
                beatSize: 48_000,
                subdivisions: 4
            )
        )
    }

    func testFramesUntilNextTickKeepsBeatGridWhenSubdivisionsReduced() {
        let position = TickPosition(beatInBar: 0, subdivisionIndex: 1, tickStartInBeat: 12_000)
        XCTAssertEqual(
            36_000,
            MetronomeCalculations.calculateFramesUntilNextTick(
                position,
                framesWritten: 2_000,
                beatSize: 48_000,
                subdivisions: 1
            )
        )
    }

    func testFramesUntilNextTickIsZeroWhenTempoIncreasedPastBeatEnd() {
        let position = TickPosition(beatInBar: 0, subdivisionIndex: 1, tickStartInBeat: 30_000)
        XCTAssertEqual(
            0,
            MetronomeCalculations.calculateFramesUntilNextTick(
                position,
                framesWritten: 2_000,
                beatSize: 24_000,
                subdivisions: 2
            )
        )
    }

    // MARK: - getNextTickPosition

    func testNextTickPositionWithinBeat() {
        XCTAssertEqual(
            TickPosition(beatInBar: 0, subdivisionIndex: 1, tickStartInBeat: 12_000),
            MetronomeCalculations.getNextTickPosition(
                TickPosition(),
                framesWritten: 12_000,
                beats: 4,
                beatSize: 48_000,
                subdivisions: 4
            )
        )
    }

    func testNextTickPositionSkipsPassedSubdivisions() {
        XCTAssertEqual(
            TickPosition(beatInBar: 0, subdivisionIndex: 3, tickStartInBeat: 36_000),
            MetronomeCalculations.getNextTickPosition(
                TickPosition(),
                framesWritten: 36_000,
                beats: 4,
                beatSize: 48_000,
                subdivisions: 4
            )
        )
    }

    func testNextTickPositionStartsNextBeat() {
        let position = TickPosition(beatInBar: 1, subdivisionIndex: 1, tickStartInBeat: 24_000)
        XCTAssertEqual(
            TickPosition(beatInBar: 2),
            MetronomeCalculations.getNextTickPosition(
                position,
                framesWritten: 24_000,
                beats: 4,
                beatSize: 48_000,
                subdivisions: 2
            )
        )
    }

    func testNextTickPositionWrapsToFirstBeat() {
        XCTAssertEqual(
            TickPosition(beatInBar: 0),
            MetronomeCalculations.getNextTickPosition(
                TickPosition(beatInBar: 3),
                framesWritten: 48_000,
                beats: 4,
                beatSize: 48_000,
                subdivisions: 1
            )
        )
    }

    // MARK: - getNextBeatInBar

    func testNextBeatInBarAdvances() {
        XCTAssertEqual(2, MetronomeCalculations.getNextBeatInBar(beatInBar: 1, beats: 4))
    }

    func testNextBeatInBarWrapsAfterLastBeat() {
        XCTAssertEqual(0, MetronomeCalculations.getNextBeatInBar(beatInBar: 3, beats: 4))
    }

    func testNextBeatInBarIsFirstBeatWhenBeatsReducedBelowCurrentBeat() {
        XCTAssertEqual(0, MetronomeCalculations.getNextBeatInBar(beatInBar: 5, beats: 3))
    }

    // MARK: - Simulated playback (regression tests for changing settings while playing)

    private struct SimSettings {
        let beats: Int
        let tempo: Int
        let subdivisions: Int
    }

    private struct SimTick {
        let frame: Int64
        let position: TickPosition
    }

    private func simulate(
        ticks: Int,
        tickSoundSize: Int = 2_000,
        chunkSize: Int = 8_000,
        settingsAt: (Int64) -> SimSettings
    ) -> [SimTick] {
        var result: [SimTick] = []
        var position = TickPosition()
        var frame: Int64 = 0

        for _ in 0..<ticks {
            result.append(SimTick(frame: frame, position: position))

            let tickSettings = settingsAt(frame)
            let tickBeatSize = MetronomeCalculations.calculateBeatSize(tempo: tickSettings.tempo)
            var written = min(
                tickSoundSize,
                MetronomeCalculations.calculateFramesUntilNextTick(
                    position,
                    framesWritten: 0,
                    beatSize: tickBeatSize,
                    subdivisions: tickSettings.subdivisions
                )
            )

            while true {
                let settings = settingsAt(frame + Int64(written))
                let beatSize = MetronomeCalculations.calculateBeatSize(tempo: settings.tempo)
                let framesUntilNextTick = MetronomeCalculations.calculateFramesUntilNextTick(
                    position,
                    framesWritten: written,
                    beatSize: beatSize,
                    subdivisions: settings.subdivisions
                )
                if written >= framesUntilNextTick {
                    position = MetronomeCalculations.getNextTickPosition(
                        position,
                        framesWritten: written,
                        beats: settings.beats,
                        beatSize: beatSize,
                        subdivisions: settings.subdivisions
                    )
                    break
                }
                written += min(chunkSize, framesUntilNextTick - written)
            }

            frame += Int64(written)
        }

        return result
    }

    private func assertBeatsOnGrid(_ ticks: [SimTick], beatSize: Int, file: StaticString = #filePath, line: UInt = #line) {
        let beatStarts = ticks.filter { $0.position.subdivisionIndex == 0 }
        for (index, tick) in beatStarts.enumerated() {
            XCTAssertEqual(Int64(index) * Int64(beatSize), tick.frame, "Beat \(index) starts off the beat grid", file: file, line: line)
            XCTAssertEqual(index % 4, tick.position.beatInBar, "Beat \(index) has wrong position in bar", file: file, line: line)
        }
    }

    func testBeatGridIsKeptWhenSubdivisionsIncreasedMidBeat() {
        let ticks = simulate(ticks: 30) { frame in
            SimSettings(beats: 4, tempo: 60, subdivisions: frame < Int64(2 * 48_000 + 30_000) ? 1 : 4)
        }
        assertBeatsOnGrid(ticks, beatSize: 48_000)
        XCTAssertTrue(ticks.contains { $0.frame == Int64(2 * 48_000 + 36_000) && $0.position.subdivisionIndex == 3 })
    }

    func testBeatGridIsKeptWhenSubdivisionsReducedMidBeat() {
        let ticks = simulate(ticks: 30) { frame in
            SimSettings(beats: 4, tempo: 60, subdivisions: frame < Int64(2 * 48_000 + 13_000) ? 4 : 1)
        }
        assertBeatsOnGrid(ticks, beatSize: 48_000)
    }

    func testDownbeatIsKeptWhenSubdivisionsChangedOnLastBeat() {
        let ticks = simulate(ticks: 10) { frame in
            SimSettings(beats: 4, tempo: 60, subdivisions: frame < Int64(3 * 48_000 + 1_000) ? 1 : 4)
        }
        guard let tickAfterBar = ticks.first(where: { $0.frame == Int64(4 * 48_000) }) else {
            return XCTFail("Expected tick at bar boundary")
        }
        XCTAssertEqual(.strong, MetronomeCalculations.getCurrentTickType(tickAfterBar.position, emphasizeFirstBeat: true))
        XCTAssertEqual(1, MetronomeCalculations.getCurrentBeat(tickAfterBar.position))
    }

    func testSubdivisionsDoNotDriftWhenBeatSizeNotDivisible() {
        let beatSize = MetronomeCalculations.calculateBeatSize(tempo: 77)
        XCTAssertNotEqual(0, beatSize % 3)
        let ticks = simulate(ticks: 300) { _ in
            SimSettings(beats: 4, tempo: 77, subdivisions: 3)
        }
        assertBeatsOnGrid(ticks, beatSize: beatSize)
    }

    func testBarRestartsWhenBeatsReducedBelowCurrentBeat() {
        let ticks = simulate(ticks: 8) { frame in
            SimSettings(beats: frame < Int64(3 * 48_000 + 1_000) ? 4 : 3, tempo: 60, subdivisions: 1)
        }
        XCTAssertEqual([1, 2, 3, 4, 1, 2, 3, 1], ticks.map { MetronomeCalculations.getCurrentBeat($0.position) })
    }

    func testBarContinuesWhenBeatsReducedAboveCurrentBeat() {
        let ticks = simulate(ticks: 6) { frame in
            SimSettings(beats: frame < Int64(48_000 + 1_000) ? 4 : 3, tempo: 60, subdivisions: 1)
        }
        XCTAssertEqual([1, 2, 3, 1, 2, 3], ticks.map { MetronomeCalculations.getCurrentBeat($0.position) })
    }
}
