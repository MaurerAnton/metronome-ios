// SPDX-License-Identifier: GPL-3.0-only
//
// AVAudioEngineMetronomeService.swift
// Metronome
//
// Port of upstream com.bobek.metronome.MetronomeService and com.bobek.metronome.MetronomePlayer
// implemented with sample-accurate AVAudioEngine + AVAudioSourceNode, AVAudioSession, and MPRemoteCommandCenter.

import Foundation
import AVFoundation
import Combine
import MediaPlayer

public extension Notification.Name {
    static let metronomeServiceRefresh = Notification.Name("com.maureranton.metronome.serviceRefresh")
}

/// Production real-time metronome service using AVAudioEngine `AVAudioSourceNode` sharing the exact
/// 48 kHz mono DSP state machine from `MetronomeRenderState`.
public final class AVAudioEngineMetronomeService: NSObject, MetronomeServiceProtocol, @unchecked Sendable {
    private let soundProvider: SoundProvider
    private let engine = AVAudioEngine()

    private var sourceNode: AVAudioSourceNode?

    // Protected by renderLock to coordinate real-time audio thread and UI thread updates safely.
    private let renderLock = NSLock()
    private var renderParams = MetronomeRenderParameters()
    private var renderState = MetronomeRenderState()
    private var isPlayingAtomic = false
    private var engineRunning = false

    // Latest UI metadata updated on render thread for delayed tick notifications
    private let tickSubject = PassthroughSubject<Tick, Never>()
    private let refreshSubject = PassthroughSubject<Void, Never>()

    public var tickPublisher: AnyPublisher<Tick, Never> {
        tickSubject.eraseToAnyPublisher()
    }

    public var refreshPublisher: AnyPublisher<Void, Never> {
        refreshSubject.eraseToAnyPublisher()
    }

    // MARK: - Metronome properties

    public var beats: Beats {
        get { lockedGet { renderParams.beats } }
        set { lockedSet { renderParams.beats = newValue } }
    }

    public var subdivisions: Subdivisions {
        get { lockedGet { renderParams.subdivisions } }
        set { lockedSet { renderParams.subdivisions = newValue } }
    }

    public var gaps: Gaps {
        get { lockedGet { renderParams.gaps } }
        set { lockedSet { renderParams.gaps = newValue } }
    }

    public var tempo: Tempo {
        get { lockedGet { renderParams.tempo } }
        set { lockedSet { renderParams.tempo = newValue } }
    }

    public var emphasizeFirstBeat: Bool {
        get { lockedGet { renderParams.emphasizeFirstBeat } }
        set { lockedSet { renderParams.emphasizeFirstBeat = newValue } }
    }

    public var sound: Sound {
        get { lockedGet { renderParams.sound } }
        set { lockedSet { renderParams.sound = newValue } }
    }

    public var playing: Bool {
        get {
            renderLock.lock()
            defer { renderLock.unlock() }
            return isPlayingAtomic
        }
        set {
            let currentlyPlaying: Bool = {
                renderLock.lock()
                defer { renderLock.unlock() }
                return isPlayingAtomic
            }()
            if currentlyPlaying != newValue {
                if newValue {
                    startMetronome()
                } else {
                    stopMetronome()
                }
            }
        }
    }

    public init(soundProvider: SoundProvider = SoundProvider()) {
        self.soundProvider = soundProvider
        super.init()
        setupAudioSessionObservers()
        configureAudioSession()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        stopMetronome()
    }

    // MARK: - Thread-safe helpers

    private func lockedGet<T>(_ body: () -> T) -> T {
        renderLock.lock()
        defer { renderLock.unlock() }
        return body()
    }

    private func lockedSet(_ body: () -> Void) {
        renderLock.lock()
        body()
        renderLock.unlock()
    }

    // MARK: - Audio session & remote commands

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setPreferredIOBufferDuration(0.005)
        } catch {
            // Simulator or headless environments may restrict category changes; engine still runs cleanly.
        }
    }

    private func setupAudioSessionObservers() {
        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(handleInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
        center.addObserver(
            self,
            selector: #selector(handleRouteChange(_:)),
            name: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance()
        )
    }

    @objc private func handleInterruption(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }
        switch type {
        case .began:
            DispatchQueue.main.async { [weak self] in
                self?.performStopAndRefresh()
            }
        case .ended:
            configureAudioSession()
        @unknown default:
            break
        }
    }

    @objc private func handleRouteChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }
        if reason == .oldDeviceUnavailable {
            DispatchQueue.main.async { [weak self] in
                self?.performStopAndRefresh()
            }
        }
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.pauseCommand.isEnabled = true
        center.stopCommand.isEnabled = true
        center.togglePlayPauseCommand.isEnabled = true

        center.pauseCommand.removeTarget(nil)
        center.stopCommand.removeTarget(nil)
        center.togglePlayPauseCommand.removeTarget(nil)

        center.pauseCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.performStopAndRefresh() }
            return .success
        }
        center.stopCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.performStopAndRefresh() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.performStopAndRefresh() }
            return .success
        }
    }

    private func clearRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.pauseCommand.removeTarget(nil)
        center.stopCommand.removeTarget(nil)
        center.togglePlayPauseCommand.removeTarget(nil)
        center.pauseCommand.isEnabled = false
        center.stopCommand.isEnabled = false
        center.togglePlayPauseCommand.isEnabled = false
    }

    private func updateNowPlayingInfo(isPlaying: Bool) {
        if isPlaying {
            configureRemoteCommands()
            MPNowPlayingInfoCenter.default().nowPlayingInfo = [
                MPMediaItemPropertyTitle: "Metronome is playing",
                MPMediaItemPropertyArtist: "Metronome",
                MPNowPlayingInfoPropertyPlaybackRate: 1.0,
                MPNowPlayingInfoPropertyElapsedPlaybackTime: 0
            ]
        } else {
            clearRemoteCommands()
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        }
    }

    // MARK: - Start / stop lifecycle

    private func startMetronome() {
        configureAudioSession()

        renderLock.lock()
        renderState.reset()
        renderParams = MetronomeRenderParameters(
            beats: renderParams.beats,
            subdivisions: renderParams.subdivisions,
            gaps: renderParams.gaps,
            tempo: renderParams.tempo,
            emphasizeFirstBeat: renderParams.emphasizeFirstBeat,
            sound: renderParams.sound
        )
        isPlayingAtomic = true
        renderLock.unlock()

        ensureEngineStarted()
        updateNowPlayingInfo(isPlaying: true)
    }

    private func ensureEngineStarted() {
        if sourceNode == nil {
            buildAudioGraph()
        }
        guard !engine.isRunning else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            engine.prepare()
            try engine.start()
            engineRunning = true
        } catch {
            // If audio hardware is unavailable (e.g., CI simulator), keep logical playback state
            // and emit ticks through a lightweight fallback timer so UI/state stay functional.
            engineRunning = false
            startFallbackTimerIfNeeded()
        }
    }

    private func buildAudioGraph() {
        let format = AVAudioFormat(standardFormatWithSampleRate: Double(SAMPLE_RATE_IN_HZ), channels: 1)!
        let provider = soundProvider

        let node = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let self = self else { return noErr }

            self.renderLock.lock()
            guard self.isPlayingAtomic else {
                self.renderLock.unlock()
                for buffer in ablPointer {
                    if let data = buffer.mData {
                        memset(data, 0, Int(buffer.mDataByteSize))
                    }
                }
                return noErr
            }
            let params = self.renderParams
            let count = Int(frameCount)
            var collectedTicks: [Tick] = []
            var offset = 0
            while offset < count {
                let chunk = min(count - offset, self.scratchMonoCapacity)
                let ticks = self.renderState.renderMono(
                    into: self.scratchMonoBuffer.withUnsafeMutableBufferPointer { $0.baseAddress! },
                    frameCount: chunk,
                    parameters: params
                ) { type, sound in
                    provider.getTickSound(tickType: type, sound: sound)
                }
                if !ticks.isEmpty {
                    collectedTicks.append(contentsOf: ticks)
                }
                self.copyScratchToABL(ablPointer: ablPointer, count: chunk, frameOffset: offset)
                offset += chunk
            }
            let ticks = collectedTicks
            self.renderLock.unlock()

            if !ticks.isEmpty {
                DispatchQueue.main.async {
                    for tick in ticks {
                        self.tickSubject.send(tick)
                    }
                }
            }
            return noErr
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        self.sourceNode = node
    }

    private let scratchMonoCapacity = 8192
    private lazy var scratchMonoBuffer: [Float] = {
        [Float](repeating: 0, count: scratchMonoCapacity)
    }()

    private func copyScratchToABL(ablPointer: UnsafeMutableAudioBufferListPointer, count: Int, frameOffset: Int) {
        scratchMonoBuffer.withUnsafeBufferPointer { src in
            guard let base = src.baseAddress else { return }
            for buffer in ablPointer {
                guard let dstStart = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                let dstFrames = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
                let framesToCopy = max(0, min(count, min(scratchMonoCapacity, dstFrames - frameOffset)))
                if framesToCopy > 0 {
                    memcpy(dstStart.advanced(by: frameOffset), base, framesToCopy * MemoryLayout<Float>.size)
                }
            }
        }
    }

    private var fallbackTimer: DispatchSourceTimer?

    private func startFallbackTimerIfNeeded() {
        guard fallbackTimer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .userInteractive))
        timer.schedule(deadline: .now(), repeating: .milliseconds(10))
        timer.setEventHandler { [weak self] in
            guard let self = self else { return }
            self.renderLock.lock()
            guard self.isPlayingAtomic else {
                self.renderLock.unlock()
                return
            }
            let params = self.renderParams
            let ticks = self.renderState.renderMono(
                into: self.scratchMonoBuffer.withUnsafeMutableBufferPointer { $0.baseAddress! },
                frameCount: 480,
                parameters: params
            ) { type, sound in
                self.soundProvider.getTickSound(tickType: type, sound: sound)
            }
            self.renderLock.unlock()

            if !ticks.isEmpty {
                DispatchQueue.main.async {
                    for tick in ticks {
                        self.tickSubject.send(tick)
                    }
                }
            }
        }
        fallbackTimer = timer
        timer.resume()
    }

    private func stopFallbackTimer() {
        fallbackTimer?.cancel()
        fallbackTimer = nil
    }

    private func stopMetronome() {
        renderLock.lock()
        isPlayingAtomic = false
        renderLock.unlock()

        stopFallbackTimer()
        if engine.isRunning {
            engine.pause()
            try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        }
        updateNowPlayingInfo(isPlaying: false)
    }

    private func performStopAndRefresh() {
        stopMetronome()
        refreshSubject.send(())
    }
}
