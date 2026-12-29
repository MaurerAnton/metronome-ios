// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeViewModel.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.metronome.MetronomeViewModel.

import Foundation
import Combine

public protocol IMetronomeViewModel: AnyObject {
    func getBeatsFlow() -> AnyPublisher<Beats, Never>
    var beats: Beats { get }
    func setBeats(_ beats: Beats)

    func getSubdivisionsFlow() -> AnyPublisher<Subdivisions, Never>
    var subdivisions: Subdivisions { get }
    func setSubdivisions(_ subdivisions: Subdivisions)

    func getGapsFlow() -> AnyPublisher<Gaps, Never>
    var gaps: Gaps { get }
    func setGaps(_ gaps: Gaps)

    func getTempoFlow() -> AnyPublisher<Tempo, Never>
    var tempo: Tempo { get }
    func setTempo(_ tempo: Tempo)
    func changeTempo(delta: Int)
    func tapTempo()

    func getEmphasizeFirstBeatFlow() -> AnyPublisher<Bool, Never>
    var emphasizeFirstBeat: Bool { get }
    func setEmphasizeFirstBeat(_ emphasizeFirstBeat: Bool)

    func getSoundFlow() -> AnyPublisher<Sound, Never>
    var sound: Sound { get }
    func setSound(_ sound: Sound)

    func getPlayingFlow() -> AnyPublisher<Bool, Never>
    var playing: Bool { get }
    func setPlaying(_ playing: Bool)
    func startStop()

    func getConnectedFlow() -> AnyPublisher<Bool, Never>
    var connected: Bool { get }

    var tickPublisher: AnyPublisher<Tick, Never> { get }

    func setMetronomeService(_ metronomeService: MetronomeServiceProtocol?)
    func flushPendingSettings()
}

/// Main screen view model coordinating state, settings persistence (1s debounce), tap tempo,
/// and bidirectional synchronization with `MetronomeServiceProtocol`.
public final class MetronomeViewModel: ObservableObject, IMetronomeViewModel {
    public static let settingsDebounceInterval: TimeInterval = 1.0

    @Published public private(set) var beats: Beats = Beats()
    @Published public private(set) var subdivisions: Subdivisions = Subdivisions()
    @Published public private(set) var gaps: Gaps = Gaps()
    @Published public private(set) var tempo: Tempo = Tempo()
    @Published public private(set) var emphasizeFirstBeat: Bool = true
    @Published public private(set) var sound: Sound = .squareWave
    @Published public private(set) var playing: Bool = false
    @Published public private(set) var connected: Bool = false

    private let settingsRepository: SettingsRepository
    private let timeSource: MonotonicTimeSource
    private let tapCalculator: TapTempoCalculator
    private let debounceQueue: DispatchQueue
    private let debounceInterval: TimeInterval

    private var metronomeService: MetronomeServiceProtocol?
    private var cancellables = Set<AnyCancellable>()
    private var serviceFlowCancellables = Set<AnyCancellable>()
    private var pendingWorkItems: [String: DispatchWorkItem] = [:]
    private let tickSubject = PassthroughSubject<Tick, Never>()

    public var tickPublisher: AnyPublisher<Tick, Never> {
        tickSubject.eraseToAnyPublisher()
    }

    public init(
        settingsRepository: SettingsRepository,
        timeSource: MonotonicTimeSource = SystemMonotonicTimeSource(),
        debounceInterval: TimeInterval = MetronomeViewModel.settingsDebounceInterval,
        debounceQueue: DispatchQueue = .main
    ) {
        self.settingsRepository = settingsRepository
        self.timeSource = timeSource
        self.tapCalculator = TapTempoCalculator(timeSource: timeSource)
        self.debounceInterval = debounceInterval
        self.debounceQueue = debounceQueue

        initFromSettings()
    }

    private func initFromSettings() {
        beats = settingsRepository.getBeatsValue()
        subdivisions = settingsRepository.getSubdivisionsValue()
        gaps = settingsRepository.getGapsValue()
        tempo = settingsRepository.getTempoValue()
        emphasizeFirstBeat = settingsRepository.getEmphasizeFirstBeatValue()
        sound = settingsRepository.getSoundValue()
    }

    // MARK: - Flows

    public func getBeatsFlow() -> AnyPublisher<Beats, Never> { $beats.eraseToAnyPublisher() }
    public func getSubdivisionsFlow() -> AnyPublisher<Subdivisions, Never> { $subdivisions.eraseToAnyPublisher() }
    public func getGapsFlow() -> AnyPublisher<Gaps, Never> { $gaps.eraseToAnyPublisher() }
    public func getTempoFlow() -> AnyPublisher<Tempo, Never> { $tempo.eraseToAnyPublisher() }
    public func getEmphasizeFirstBeatFlow() -> AnyPublisher<Bool, Never> { $emphasizeFirstBeat.eraseToAnyPublisher() }
    public func getSoundFlow() -> AnyPublisher<Sound, Never> { $sound.eraseToAnyPublisher() }
    public func getPlayingFlow() -> AnyPublisher<Bool, Never> { $playing.eraseToAnyPublisher() }
    public func getConnectedFlow() -> AnyPublisher<Bool, Never> { $connected.eraseToAnyPublisher() }

    // MARK: - Setters

    public func setBeats(_ beats: Beats) {
        guard beats != self.beats else { return }
        self.beats = beats
        metronomeService?.beats = beats
        schedulePersist(key: "beats") { [weak self] in self?.settingsRepository.setBeats(beats) }
    }

    public func setSubdivisions(_ subdivisions: Subdivisions) {
        guard subdivisions != self.subdivisions else { return }
        self.subdivisions = subdivisions
        metronomeService?.subdivisions = subdivisions
        schedulePersist(key: "subdivisions") { [weak self] in self?.settingsRepository.setSubdivisions(subdivisions) }
    }

    public func setGaps(_ gaps: Gaps) {
        guard gaps != self.gaps else { return }
        self.gaps = gaps
        metronomeService?.gaps = gaps
        schedulePersist(key: "gaps") { [weak self] in self?.settingsRepository.setGaps(gaps) }
    }

    public func setTempo(_ tempo: Tempo) {
        guard tempo != self.tempo else { return }
        self.tempo = tempo
        metronomeService?.tempo = tempo
        schedulePersist(key: "tempo") { [weak self] in self?.settingsRepository.setTempo(tempo) }
    }

    public func changeTempo(delta: Int) {
        let targetValue = tempo.value + delta
        setTempo(Tempo.clamped(targetValue))
    }

    public func tapTempo() {
        if let estimated = tapCalculator.registerTap() {
            setTempo(estimated)
        }
    }

    public func setEmphasizeFirstBeat(_ emphasizeFirstBeat: Bool) {
        guard emphasizeFirstBeat != self.emphasizeFirstBeat else { return }
        self.emphasizeFirstBeat = emphasizeFirstBeat
        metronomeService?.emphasizeFirstBeat = emphasizeFirstBeat
        schedulePersist(key: "emphasizeFirstBeat") { [weak self] in
            self?.settingsRepository.setEmphasizeFirstBeat(emphasizeFirstBeat)
        }
    }

    public func setSound(_ sound: Sound) {
        guard sound != self.sound else { return }
        self.sound = sound
        metronomeService?.sound = sound
        schedulePersist(key: "sound") { [weak self] in self?.settingsRepository.setSound(sound) }
    }

    public func setPlaying(_ playing: Bool) {
        self.playing = playing
        metronomeService?.playing = playing
    }

    public func startStop() {
        setPlaying(!playing)
    }

    // MARK: - Service binding

    public func setMetronomeService(_ metronomeService: MetronomeServiceProtocol?) {
        self.metronomeService = metronomeService
        self.connected = metronomeService != nil

        serviceFlowCancellables.removeAll()

        guard let service = metronomeService else { return }

        service.tickPublisher
            .sink { [weak self] tick in
                self?.tickSubject.send(tick)
            }
            .store(in: &serviceFlowCancellables)

        service.refreshPublisher
            .sink { [weak self] in
                self?.updateViewModelFromService()
            }
            .store(in: &serviceFlowCancellables)

        if service.playing {
            updateViewModelFromService()
        } else {
            initServiceValues(service)
        }
    }

    private func updateViewModelFromService() {
        guard let service = metronomeService else { return }
        self.beats = service.beats
        self.subdivisions = service.subdivisions
        self.gaps = service.gaps
        self.tempo = service.tempo
        self.emphasizeFirstBeat = service.emphasizeFirstBeat
        self.sound = service.sound
        self.playing = service.playing
    }

    private func initServiceValues(_ service: MetronomeServiceProtocol) {
        service.beats = beats
        service.subdivisions = subdivisions
        service.gaps = gaps
        service.tempo = tempo
        service.emphasizeFirstBeat = emphasizeFirstBeat
        service.sound = sound
        service.playing = playing
    }

    // MARK: - Debounced persistence

    private func schedulePersist(key: String, action: @escaping () -> Void) {
        pendingWorkItems[key]?.cancel()
        let item = DispatchWorkItem(block: action)
        pendingWorkItems[key] = item
        debounceQueue.asyncAfter(deadline: .now() + debounceInterval, execute: item)
    }

    public func flushPendingSettings() {
        let items = pendingWorkItems
        pendingWorkItems.removeAll()
        for (_, item) in items {
            item.cancel()
        }
        settingsRepository.setBeats(beats)
        settingsRepository.setSubdivisions(subdivisions)
        settingsRepository.setGaps(gaps)
        settingsRepository.setTempo(tempo)
        settingsRepository.setEmphasizeFirstBeat(emphasizeFirstBeat)
        settingsRepository.setSound(sound)
    }
}

/// Snapshot view model matching upstream `ComposeMetronomeViewModel` for previews and UI tests.
public final class PreviewMetronomeViewModel: IMetronomeViewModel, ObservableObject {
    @Published public var beats: Beats
    @Published public var subdivisions: Subdivisions
    @Published public var gaps: Gaps
    @Published public var tempo: Tempo
    @Published public var emphasizeFirstBeat: Bool
    @Published public var sound: Sound
    @Published public var playing: Bool
    @Published public var connected: Bool

    private let tickSubject = PassthroughSubject<Tick, Never>()

    public var tickPublisher: AnyPublisher<Tick, Never> {
        tickSubject.eraseToAnyPublisher()
    }

    public init(
        beats: Beats = Beats(7),
        subdivisions: Subdivisions = Subdivisions(2),
        gaps: Gaps = Gaps(sortedSet: [3, 6]),
        tempo: Tempo = Tempo(90),
        emphasizeFirstBeat: Bool = true,
        sound: Sound = .squareWave,
        playing: Bool = true,
        connected: Bool = true
    ) {
        self.beats = beats
        self.subdivisions = subdivisions
        self.gaps = gaps
        self.tempo = tempo
        self.emphasizeFirstBeat = emphasizeFirstBeat
        self.sound = sound
        self.playing = playing
        self.connected = connected
    }

    public func getBeatsFlow() -> AnyPublisher<Beats, Never> { $beats.eraseToAnyPublisher() }
    public func setBeats(_ beats: Beats) { self.beats = beats }
    public func getSubdivisionsFlow() -> AnyPublisher<Subdivisions, Never> { $subdivisions.eraseToAnyPublisher() }
    public func setSubdivisions(_ subdivisions: Subdivisions) { self.subdivisions = subdivisions }
    public func getGapsFlow() -> AnyPublisher<Gaps, Never> { $gaps.eraseToAnyPublisher() }
    public func setGaps(_ gaps: Gaps) { self.gaps = gaps }
    public func getTempoFlow() -> AnyPublisher<Tempo, Never> { $tempo.eraseToAnyPublisher() }
    public func setTempo(_ tempo: Tempo) { self.tempo = tempo }
    public func changeTempo(delta: Int) { self.tempo = Tempo.clamped(tempo.value + delta) }
    public func tapTempo() {}
    public func getEmphasizeFirstBeatFlow() -> AnyPublisher<Bool, Never> { $emphasizeFirstBeat.eraseToAnyPublisher() }
    public func setEmphasizeFirstBeat(_ emphasizeFirstBeat: Bool) { self.emphasizeFirstBeat = emphasizeFirstBeat }
    public func getSoundFlow() -> AnyPublisher<Sound, Never> { $sound.eraseToAnyPublisher() }
    public func setSound(_ sound: Sound) { self.sound = sound }
    public func getPlayingFlow() -> AnyPublisher<Bool, Never> { $playing.eraseToAnyPublisher() }
    public func setPlaying(_ playing: Bool) { self.playing = playing }
    public func startStop() { playing.toggle() }
    public func getConnectedFlow() -> AnyPublisher<Bool, Never> { $connected.eraseToAnyPublisher() }
    public func setMetronomeService(_ metronomeService: MetronomeServiceProtocol?) {}
    public func flushPendingSettings() {}
}
