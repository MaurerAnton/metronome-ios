// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeViewModelTest.swift
// MetronomeTests
//
// Port of upstream MetronomeViewModelTest.kt.

import XCTest
import Combine
@testable import MetronomeCore

final class MetronomeViewModelTest: XCTestCase {

    private let debounce: TimeInterval = 0.05

    private func createViewModel(
        settingsRepository: SettingsRepository = FakeSettingsRepository(),
        timeSource: MonotonicTimeSource = FakeTimeSource()
    ) -> MetronomeViewModel {
        MetronomeViewModel(
            settingsRepository: settingsRepository,
            timeSource: timeSource,
            debounceInterval: debounce,
            debounceQueue: .main
        )
    }

    // MARK: - Initial state

    func testInitialStateLoadsFromSettings() {
        let settings = FakeSettingsRepository(
            beats: Beats(6),
            subdivisions: Subdivisions(3),
            tempo: Tempo(120),
            emphasizeFirstBeat: false,
            sound: .sineWave
        )
        let viewModel = createViewModel(settingsRepository: settings)

        XCTAssertEqual(Beats(6), viewModel.beats)
        XCTAssertEqual(Subdivisions(3), viewModel.subdivisions)
        XCTAssertEqual(Tempo(120), viewModel.tempo)
        XCTAssertFalse(viewModel.emphasizeFirstBeat)
        XCTAssertEqual(.sineWave, viewModel.sound)
    }

    func testInitialGapsLoadedFromSettings() {
        let gaps = Gaps(sortedSet: [2, 4])
        let viewModel = createViewModel(settingsRepository: FakeSettingsRepository(gaps: gaps))
        XCTAssertEqual(gaps, viewModel.gaps)
    }

    func testInitialPlayingIsFalse() {
        let viewModel = createViewModel()
        XCTAssertFalse(viewModel.playing)
    }

    func testInitialConnectedIsFalse() {
        let viewModel = createViewModel()
        XCTAssertFalse(viewModel.connected)
    }

    // MARK: - Setters update state

    func testSetBeatsUpdatesState() {
        let viewModel = createViewModel()
        viewModel.setBeats(Beats(7))
        XCTAssertEqual(Beats(7), viewModel.beats)
    }

    func testSetSubdivisionsUpdatesState() {
        let viewModel = createViewModel()
        viewModel.setSubdivisions(Subdivisions(3))
        XCTAssertEqual(Subdivisions(3), viewModel.subdivisions)
    }

    func testSetGapsUpdatesState() {
        let viewModel = createViewModel()
        let gaps = Gaps(sortedSet: [1, 3])
        viewModel.setGaps(gaps)
        XCTAssertEqual(gaps, viewModel.gaps)
    }

    func testSetTempoUpdatesState() {
        let viewModel = createViewModel()
        viewModel.setTempo(Tempo(140))
        XCTAssertEqual(Tempo(140), viewModel.tempo)
    }

    func testSetEmphasizeFirstBeatUpdatesState() {
        let viewModel = createViewModel()
        viewModel.setEmphasizeFirstBeat(false)
        XCTAssertFalse(viewModel.emphasizeFirstBeat)
    }

    func testSetSoundUpdatesState() {
        let viewModel = createViewModel()
        viewModel.setSound(.pluck)
        XCTAssertEqual(.pluck, viewModel.sound)
    }

    func testSetPlayingUpdatesState() {
        let viewModel = createViewModel()
        viewModel.setPlaying(true)
        XCTAssertTrue(viewModel.playing)
    }

    // MARK: - changeTempo

    func testChangeTempoIncreases() {
        let viewModel = createViewModel()
        let initial = viewModel.tempo.value
        viewModel.changeTempo(delta: 10)
        XCTAssertEqual(initial + 10, viewModel.tempo.value)
    }

    func testChangeTempoDecreases() {
        let viewModel = createViewModel()
        let initial = viewModel.tempo.value
        viewModel.changeTempo(delta: -10)
        XCTAssertEqual(initial - 10, viewModel.tempo.value)
    }

    func testChangeTempoClampedAtMin() {
        let viewModel = createViewModel()
        viewModel.changeTempo(delta: -Tempo.MAX_VALUE)
        XCTAssertEqual(Tempo.MIN_VALUE, viewModel.tempo.value)
    }

    func testChangeTempoClampedAtMax() {
        let viewModel = createViewModel()
        viewModel.changeTempo(delta: Tempo.MAX_VALUE)
        XCTAssertEqual(Tempo.MAX_VALUE, viewModel.tempo.value)
    }

    // MARK: - tapTempo

    func testSingleTapDoesNotChangeTempo() {
        let viewModel = createViewModel()
        let initial = viewModel.tempo
        viewModel.tapTempo()
        XCTAssertEqual(initial, viewModel.tempo)
    }

    func testTwoTapsCalculateTempo() {
        let timeSource = FakeTimeSource()
        let viewModel = createViewModel(timeSource: timeSource)
        timeSource.millis = 0
        viewModel.tapTempo()
        timeSource.millis = 500
        viewModel.tapTempo()
        // 60_000 / 500 = 120 BPM
        XCTAssertEqual(Tempo(120), viewModel.tempo)
    }

    func testTapTempoClampedAtMax() {
        let timeSource = FakeTimeSource()
        let viewModel = createViewModel(timeSource: timeSource)
        timeSource.millis = 0
        viewModel.tapTempo()
        timeSource.millis = 1
        viewModel.tapTempo()
        XCTAssertEqual(Tempo.MAX_VALUE, viewModel.tempo.value)
    }

    func testTapTempoClampedAtMin() {
        let timeSource = FakeTimeSource()
        let viewModel = createViewModel(timeSource: timeSource)
        timeSource.millis = 0
        viewModel.tapTempo()
        timeSource.millis = 4_000
        viewModel.tapTempo()
        XCTAssertEqual(Tempo.MIN_VALUE, viewModel.tempo.value)
    }

    func testTapTempoIgnoresOldTapsOutsideWindow() {
        let timeSource = FakeTimeSource()
        let viewModel = createViewModel(timeSource: timeSource)
        timeSource.millis = 0
        viewModel.tapTempo()
        timeSource.millis = 6_000 // outside 5-second window
        viewModel.tapTempo()
        XCTAssertEqual(Tempo(), viewModel.tempo)
    }

    // MARK: - startStop

    func testStartStopTogglesPlayingToTrue() {
        let viewModel = createViewModel()
        viewModel.startStop()
        XCTAssertTrue(viewModel.playing)
    }

    func testStartStopTogglesPlayingToFalse() {
        let viewModel = createViewModel()
        viewModel.setPlaying(true)
        viewModel.startStop()
        XCTAssertFalse(viewModel.playing)
    }

    // MARK: - setMetronomeService

    func testConnectingServiceSetsConnectedTrue() {
        let viewModel = createViewModel()
        viewModel.setMetronomeService(FakeMetronomeService())
        XCTAssertTrue(viewModel.connected)
    }

    func testDisconnectingServiceSetsConnectedFalse() {
        let viewModel = createViewModel()
        viewModel.setMetronomeService(FakeMetronomeService())
        viewModel.setMetronomeService(nil)
        XCTAssertFalse(viewModel.connected)
    }

    func testConnectingNonPlayingServicePushesViewModelValuesToService() {
        let viewModel = createViewModel()
        viewModel.setBeats(Beats(6))
        viewModel.setTempo(Tempo(120))

        let service = FakeMetronomeService(playing: false)
        viewModel.setMetronomeService(service)

        XCTAssertEqual(Beats(6), service.beats)
        XCTAssertEqual(Tempo(120), service.tempo)
    }

    func testConnectingPlayingServicePullsServiceValuesToViewModel() {
        let viewModel = createViewModel()
        let service = FakeMetronomeService(
            beats: Beats(7),
            tempo: Tempo(150),
            sound: .rissetDrum,
            playing: true
        )
        viewModel.setMetronomeService(service)

        XCTAssertEqual(Beats(7), viewModel.beats)
        XCTAssertEqual(Tempo(150), viewModel.tempo)
        XCTAssertEqual(.rissetDrum, viewModel.sound)
        XCTAssertTrue(viewModel.playing)
    }

    func testReconnectingServiceDoesNotLeakSubscriptions() {
        let viewModel = createViewModel()
        let service1 = FakeMetronomeService()
        let service2 = FakeMetronomeService()

        viewModel.setMetronomeService(service1)
        viewModel.setMetronomeService(service2)

        service1.beats = Beats(8)
        service1.emitRefresh()

        XCTAssertEqual(service2.beats, viewModel.beats)
    }

    func testServicePropertyUpdatedWhenStateChanges() {
        let viewModel = createViewModel()
        let service = FakeMetronomeService()
        viewModel.setMetronomeService(service)

        viewModel.setBeats(Beats(7))
        XCTAssertEqual(Beats(7), service.beats)
    }

    func testTickForwardingFromService() {
        let viewModel = createViewModel()
        let service = FakeMetronomeService()
        viewModel.setMetronomeService(service)

        let exp = expectation(description: "Tick forwarded")
        var received: Tick?
        let cancellable = viewModel.tickPublisher.sink { tick in
            received = tick
            exp.fulfill()
        }
        defer { cancellable.cancel() }

        let expectedTick = Tick(beat: 1, type: .strong, gap: false)
        service.emitTick(expectedTick)

        wait(for: [exp], timeout: 1.0)
        XCTAssertEqual(expectedTick, received)
    }

    // MARK: - Settings persistence (debounced)

    func testBeatsPersistedToSettingsAfterDebounce() {
        let settings = FakeSettingsRepository()
        let viewModel = createViewModel(settingsRepository: settings)

        viewModel.setBeats(Beats(7))
        waitForDebounce()

        XCTAssertEqual(Beats(7), settings.writtenBeats)
    }

    func testTempoPersistedToSettingsAfterDebounce() {
        let settings = FakeSettingsRepository()
        let viewModel = createViewModel(settingsRepository: settings)

        viewModel.setTempo(Tempo(160))
        waitForDebounce()

        XCTAssertEqual(Tempo(160), settings.writtenTempo)
    }

    func testInitialValueNotPersistedToSettings() {
        let settings = FakeSettingsRepository()
        _ = createViewModel(settingsRepository: settings)

        waitForDebounce()

        XCTAssertFalse(settings.beatsWritten)
    }

    private func waitForDebounce() {
        let exp = expectation(description: "Debounce wait")
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce + 0.08) {
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1.0)
    }
}

// MARK: - Test Doubles

final class FakeSettingsRepository: SettingsRepository {
    private let beatsSubject: CurrentValueSubject<Beats, Never>
    private let subdivisionsSubject: CurrentValueSubject<Subdivisions, Never>
    private let gapsSubject: CurrentValueSubject<Gaps, Never>
    private let tempoSubject: CurrentValueSubject<Tempo, Never>
    private let emphasizeSubject: CurrentValueSubject<Bool, Never>
    private let soundSubject: CurrentValueSubject<Sound, Never>
    private let nightModeSubject: CurrentValueSubject<AppNightMode, Never>
    private let postNotificationsSubject = CurrentValueSubject<Bool, Never>(false)

    var beatsWritten = false
    var writtenBeats: Beats?
    var writtenTempo: Tempo?
    var nightModeWritten = false
    var writtenNightMode: AppNightMode?
    var nightModeWriteCount = 0

    init(
        beats: Beats = Beats(),
        subdivisions: Subdivisions = Subdivisions(),
        gaps: Gaps = Gaps(),
        tempo: Tempo = Tempo(),
        emphasizeFirstBeat: Bool = true,
        sound: Sound = .squareWave,
        nightMode: AppNightMode = .followSystem
    ) {
        self.beatsSubject = CurrentValueSubject(beats)
        self.subdivisionsSubject = CurrentValueSubject(subdivisions)
        self.gapsSubject = CurrentValueSubject(gaps)
        self.tempoSubject = CurrentValueSubject(tempo)
        self.emphasizeSubject = CurrentValueSubject(emphasizeFirstBeat)
        self.soundSubject = CurrentValueSubject(sound)
        self.nightModeSubject = CurrentValueSubject(nightMode)
    }

    func getBeats() -> AnyPublisher<Beats, Never> { beatsSubject.eraseToAnyPublisher() }
    func getBeatsValue() -> Beats { beatsSubject.value }
    func setBeats(_ beats: Beats) {
        beatsWritten = true
        writtenBeats = beats
    }

    func getSubdivisions() -> AnyPublisher<Subdivisions, Never> { subdivisionsSubject.eraseToAnyPublisher() }
    func getSubdivisionsValue() -> Subdivisions { subdivisionsSubject.value }
    func setSubdivisions(_ subdivisions: Subdivisions) {}

    func getGaps() -> AnyPublisher<Gaps, Never> { gapsSubject.eraseToAnyPublisher() }
    func getGapsValue() -> Gaps { gapsSubject.value }
    func setGaps(_ gaps: Gaps) {}

    func getTempo() -> AnyPublisher<Tempo, Never> { tempoSubject.eraseToAnyPublisher() }
    func getTempoValue() -> Tempo { tempoSubject.value }
    func setTempo(_ tempo: Tempo) {
        writtenTempo = tempo
    }

    func getEmphasizeFirstBeat() -> AnyPublisher<Bool, Never> { emphasizeSubject.eraseToAnyPublisher() }
    func getEmphasizeFirstBeatValue() -> Bool { emphasizeSubject.value }
    func setEmphasizeFirstBeat(_ emphasizeFirstBeat: Bool) {}

    func getSound() -> AnyPublisher<Sound, Never> { soundSubject.eraseToAnyPublisher() }
    func getSoundValue() -> Sound { soundSubject.value }
    func setSound(_ sound: Sound) {}

    func getNightMode() -> AnyPublisher<AppNightMode, Never> { nightModeSubject.eraseToAnyPublisher() }
    func getNightModeValue() -> AppNightMode { nightModeSubject.value }
    func setNightMode(_ nightMode: AppNightMode) {
        nightModeWritten = true
        writtenNightMode = nightMode
        nightModeWriteCount += 1
    }

    func getPostNotificationsPermissionRequested() -> AnyPublisher<Bool, Never> {
        postNotificationsSubject.eraseToAnyPublisher()
    }

    func getPostNotificationsPermissionRequestedValue() -> Bool {
        postNotificationsSubject.value
    }

    func setPostNotificationsPermissionRequested(_ requested: Bool) {}
}

final class FakeTimeSource: MonotonicTimeSource {
    var millis: Int64 = 0

    func elapsedSeconds() -> TimeInterval {
        Double(millis) / 1000.0
    }

    func markNow() -> TimeInterval {
        Double(millis) / 1000.0
    }
}

final class FakeMetronomeService: MetronomeServiceProtocol {
    var beats: Beats
    var subdivisions: Subdivisions
    var gaps: Gaps
    var tempo: Tempo
    var emphasizeFirstBeat: Bool
    var sound: Sound
    var playing: Bool

    private let tickSubject = PassthroughSubject<Tick, Never>()
    private let refreshSubject = PassthroughSubject<Void, Never>()

    var tickPublisher: AnyPublisher<Tick, Never> { tickSubject.eraseToAnyPublisher() }
    var refreshPublisher: AnyPublisher<Void, Never> { refreshSubject.eraseToAnyPublisher() }

    init(
        beats: Beats = Beats(),
        subdivisions: Subdivisions = Subdivisions(),
        gaps: Gaps = Gaps(),
        tempo: Tempo = Tempo(),
        emphasizeFirstBeat: Bool = true,
        sound: Sound = .squareWave,
        playing: Bool = false
    ) {
        self.beats = beats
        self.subdivisions = subdivisions
        self.gaps = gaps
        self.tempo = tempo
        self.emphasizeFirstBeat = emphasizeFirstBeat
        self.sound = sound
        self.playing = playing
    }

    func emitTick(_ tick: Tick) {
        tickSubject.send(tick)
    }

    func emitRefresh() {
        refreshSubject.send(())
    }
}
