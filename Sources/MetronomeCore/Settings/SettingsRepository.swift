// SPDX-License-Identifier: GPL-3.0-only
//
// SettingsRepository.swift
// Metronome
//
// Port of upstream com.bobek.metronome.settings.SettingsRepository.

import Foundation
import Combine

/// Abstract repository for persistent metronome and app settings.
public protocol SettingsRepository: AnyObject {
    func getBeats() -> AnyPublisher<Beats, Never>
    func getBeatsValue() -> Beats
    func setBeats(_ beats: Beats)

    func getSubdivisions() -> AnyPublisher<Subdivisions, Never>
    func getSubdivisionsValue() -> Subdivisions
    func setSubdivisions(_ subdivisions: Subdivisions)

    func getGaps() -> AnyPublisher<Gaps, Never>
    func getGapsValue() -> Gaps
    func setGaps(_ gaps: Gaps)

    func getTempo() -> AnyPublisher<Tempo, Never>
    func getTempoValue() -> Tempo
    func setTempo(_ tempo: Tempo)

    func getEmphasizeFirstBeat() -> AnyPublisher<Bool, Never>
    func getEmphasizeFirstBeatValue() -> Bool
    func setEmphasizeFirstBeat(_ emphasizeFirstBeat: Bool)

    func getSound() -> AnyPublisher<Sound, Never>
    func getSoundValue() -> Sound
    func setSound(_ sound: Sound)

    func getNightMode() -> AnyPublisher<AppNightMode, Never>
    func getNightModeValue() -> AppNightMode
    func setNightMode(_ nightMode: AppNightMode)

    func getPostNotificationsPermissionRequested() -> AnyPublisher<Bool, Never>
    func getPostNotificationsPermissionRequestedValue() -> Bool
    func setPostNotificationsPermissionRequested(_ requested: Bool)
}
