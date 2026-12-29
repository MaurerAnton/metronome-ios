// SPDX-License-Identifier: GPL-3.0-only
//
// TempoMarkingTest.swift
// MetronomeTests
//
// Port of upstream TempoMarkingTest.kt.

import XCTest
@testable import MetronomeCore

final class TempoMarkingTest: XCTestCase {

    func testLargoAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.largo, TempoMarking.forTempo(1))
    }

    func testLargoAtUpperBoundary() {
        XCTAssertEqual(TempoMarking.largo, TempoMarking.forTempo(59))
    }

    func testLarghettoAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.larghetto, TempoMarking.forTempo(60))
    }

    func testLarghettoAtUpperBoundary() {
        XCTAssertEqual(TempoMarking.larghetto, TempoMarking.forTempo(65))
    }

    func testAdagioAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.adagio, TempoMarking.forTempo(66))
    }

    func testAdagioAtUpperBoundary() {
        XCTAssertEqual(TempoMarking.adagio, TempoMarking.forTempo(75))
    }

    func testAndanteAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.andante, TempoMarking.forTempo(76))
    }

    func testAndanteAtUpperBoundary() {
        XCTAssertEqual(TempoMarking.andante, TempoMarking.forTempo(107))
    }

    func testModeratoAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.moderato, TempoMarking.forTempo(108))
    }

    func testModeratoAtUpperBoundary() {
        XCTAssertEqual(TempoMarking.moderato, TempoMarking.forTempo(119))
    }

    func testAllegroAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.allegro, TempoMarking.forTempo(120))
    }

    func testAllegroAtUpperBoundary() {
        XCTAssertEqual(TempoMarking.allegro, TempoMarking.forTempo(167))
    }

    func testPrestoAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.presto, TempoMarking.forTempo(168))
    }

    func testPrestoAtUpperBoundary() {
        XCTAssertEqual(TempoMarking.presto, TempoMarking.forTempo(199))
    }

    func testPrestissimoAtLowerBoundary() {
        XCTAssertEqual(TempoMarking.prestissimo, TempoMarking.forTempo(200))
    }

    func testPrestissimoAtMaxTempo() {
        XCTAssertEqual(TempoMarking.prestissimo, TempoMarking.forTempo(Tempo.MAX_VALUE))
    }

    func testDisplayLabels() {
        XCTAssertEqual("Largo", TempoMarking.largo.label)
        XCTAssertEqual("Larghetto", TempoMarking.larghetto.label)
        XCTAssertEqual("Adagio", TempoMarking.adagio.label)
        XCTAssertEqual("Andante", TempoMarking.andante.label)
        XCTAssertEqual("Moderato", TempoMarking.moderato.label)
        XCTAssertEqual("Allegro", TempoMarking.allegro.label)
        XCTAssertEqual("Presto", TempoMarking.presto.label)
        XCTAssertEqual("Prestissimo", TempoMarking.prestissimo.label)
    }
}
