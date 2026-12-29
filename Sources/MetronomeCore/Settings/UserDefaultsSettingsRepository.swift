// SPDX-License-Identifier: GPL-3.0-only
//
// UserDefaultsSettingsRepository.swift
// Metronome
//
// Port of upstream com.bobek.metronome.settings.DataStoreSettingsRepository.

import Foundation
import Combine

/// Persistent settings repository backed by `UserDefaults` (and optional `UserDefaults` suite for isolated testing).
/// Preserves exact preference keys, defaults, serialization formats, and fallback rules from upstream
/// `DataStoreSettingsRepository`.
public final class UserDefaultsSettingsRepository: SettingsRepository, @unchecked Sendable {
    private let defaults: UserDefaults
    private let lock = NSLock()

    private let beatsSubject = CurrentValueSubject<Beats, Never>(Beats.defaultValue)
    private let subdivisionsSubject = CurrentValueSubject<Subdivisions, Never>(Subdivisions.defaultValue)
    private let gapsSubject = CurrentValueSubject<Gaps, Never>(Gaps())
    private let tempoSubject = CurrentValueSubject<Tempo, Never>(Tempo.defaultValue)
    private let emphasizeFirstBeatSubject = CurrentValueSubject<Bool, Never>(true)
    private let soundSubject = CurrentValueSubject<Sound, Never>(Sound.squareWave)
    private let nightModeSubject = CurrentValueSubject<AppNightMode, Never>(AppNightMode.followSystem)
    private let postNotificationsSubject = CurrentValueSubject<Bool, Never>(false)

    public init(suiteName: String? = nil) {
        if let suiteName = suiteName, let customDefaults = UserDefaults(suiteName: suiteName) {
            self.defaults = customDefaults
        } else {
            self.defaults = .standard
        }
        loadInitialValues()
    }

    private func loadInitialValues() {
        // Beats
        let rawBeats: Int
        if defaults.object(forKey: PreferenceConstants.beats) != nil {
            rawBeats = defaults.integer(forKey: PreferenceConstants.beats)
        } else {
            rawBeats = Beats.DEFAULT_VALUE
        }
        beatsSubject.value = Beats.isValid(rawBeats) ? Beats(rawBeats) : Beats.defaultValue

        // Subdivisions
        let rawSubdivisions: Int
        if defaults.object(forKey: PreferenceConstants.subdivisions) != nil {
            rawSubdivisions = defaults.integer(forKey: PreferenceConstants.subdivisions)
        } else {
            rawSubdivisions = Subdivisions.DEFAULT_VALUE
        }
        subdivisionsSubject.value = Subdivisions.isValid(rawSubdivisions) ? Subdivisions(rawSubdivisions) : Subdivisions.defaultValue

        // Gaps
        let rawGaps = defaults.string(forKey: PreferenceConstants.gaps) ?? ""
        gapsSubject.value = Gaps.deserialize(rawGaps)

        // Tempo
        let rawTempo: Int
        if defaults.object(forKey: PreferenceConstants.tempo) != nil {
            rawTempo = defaults.integer(forKey: PreferenceConstants.tempo)
        } else {
            rawTempo = Tempo.DEFAULT_VALUE
        }
        tempoSubject.value = Tempo.isValid(rawTempo) ? Tempo(rawTempo) : Tempo.defaultValue

        // EmphasizeFirstBeat
        if defaults.object(forKey: PreferenceConstants.emphasizeFirstBeat) != nil {
            emphasizeFirstBeatSubject.value = defaults.bool(forKey: PreferenceConstants.emphasizeFirstBeat)
        } else {
            emphasizeFirstBeatSubject.value = true
        }

        // Sound
        let rawSound = defaults.string(forKey: PreferenceConstants.sound) ?? Sound.squareWave.preferenceValue
        soundSubject.value = Sound.forPreferenceValue(rawSound)

        // NightMode
        let rawNightMode = defaults.string(forKey: PreferenceConstants.nightMode) ?? AppNightMode.followSystem.preferenceValue
        nightModeSubject.value = AppNightMode.forPreferenceValue(rawNightMode)

        // PostNotificationsPermissionRequested
        postNotificationsSubject.value = defaults.bool(forKey: PreferenceConstants.postNotificationsPermissionRequested)
    }

    // MARK: - Beats

    public func getBeats() -> AnyPublisher<Beats, Never> {
        beatsSubject.eraseToAnyPublisher()
    }

    public func getBeatsValue() -> Beats {
        lock.lock()
        defer { lock.unlock() }
        return beatsSubject.value
    }

    public func setBeats(_ beats: Beats) {
        lock.lock()
        beatsSubject.value = beats
        defaults.set(beats.value, forKey: PreferenceConstants.beats)
        lock.unlock()
    }

    // MARK: - Subdivisions

    public func getSubdivisions() -> AnyPublisher<Subdivisions, Never> {
        subdivisionsSubject.eraseToAnyPublisher()
    }

    public func getSubdivisionsValue() -> Subdivisions {
        lock.lock()
        defer { lock.unlock() }
        return subdivisionsSubject.value
    }

    public func setSubdivisions(_ subdivisions: Subdivisions) {
        lock.lock()
        subdivisionsSubject.value = subdivisions
        defaults.set(subdivisions.value, forKey: PreferenceConstants.subdivisions)
        lock.unlock()
    }

    // MARK: - Gaps

    public func getGaps() -> AnyPublisher<Gaps, Never> {
        gapsSubject.eraseToAnyPublisher()
    }

    public func getGapsValue() -> Gaps {
        lock.lock()
        defer { lock.unlock() }
        return gapsSubject.value
    }

    public func setGaps(_ gaps: Gaps) {
        lock.lock()
        gapsSubject.value = gaps
        defaults.set(gaps.serialized(), forKey: PreferenceConstants.gaps)
        lock.unlock()
    }

    // MARK: - Tempo

    public func getTempo() -> AnyPublisher<Tempo, Never> {
        tempoSubject.eraseToAnyPublisher()
    }

    public func getTempoValue() -> Tempo {
        lock.lock()
        defer { lock.unlock() }
        return tempoSubject.value
    }

    public func setTempo(_ tempo: Tempo) {
        lock.lock()
        tempoSubject.value = tempo
        defaults.set(tempo.value, forKey: PreferenceConstants.tempo)
        lock.unlock()
    }

    // MARK: - EmphasizeFirstBeat

    public func getEmphasizeFirstBeat() -> AnyPublisher<Bool, Never> {
        emphasizeFirstBeatSubject.eraseToAnyPublisher()
    }

    public func getEmphasizeFirstBeatValue() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return emphasizeFirstBeatSubject.value
    }

    public func setEmphasizeFirstBeat(_ emphasizeFirstBeat: Bool) {
        lock.lock()
        emphasizeFirstBeatSubject.value = emphasizeFirstBeat
        defaults.set(emphasizeFirstBeat, forKey: PreferenceConstants.emphasizeFirstBeat)
        lock.unlock()
    }

    // MARK: - Sound

    public func getSound() -> AnyPublisher<Sound, Never> {
        soundSubject.eraseToAnyPublisher()
    }

    public func getSoundValue() -> Sound {
        lock.lock()
        defer { lock.unlock() }
        return soundSubject.value
    }

    public func setSound(_ sound: Sound) {
        lock.lock()
        soundSubject.value = sound
        defaults.set(sound.preferenceValue, forKey: PreferenceConstants.sound)
        lock.unlock()
    }

    // MARK: - NightMode

    public func getNightMode() -> AnyPublisher<AppNightMode, Never> {
        nightModeSubject.eraseToAnyPublisher()
    }

    public func getNightModeValue() -> AppNightMode {
        lock.lock()
        defer { lock.unlock() }
        return nightModeSubject.value
    }

    public func setNightMode(_ nightMode: AppNightMode) {
        lock.lock()
        nightModeSubject.value = nightMode
        defaults.set(nightMode.preferenceValue, forKey: PreferenceConstants.nightMode)
        lock.unlock()
    }

    // MARK: - PostNotifications

    public func getPostNotificationsPermissionRequested() -> AnyPublisher<Bool, Never> {
        postNotificationsSubject.eraseToAnyPublisher()
    }

    public func getPostNotificationsPermissionRequestedValue() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return postNotificationsSubject.value
    }

    public func setPostNotificationsPermissionRequested(_ requested: Bool) {
        lock.lock()
        postNotificationsSubject.value = requested
        defaults.set(requested, forKey: PreferenceConstants.postNotificationsPermissionRequested)
        lock.unlock()
    }
}
