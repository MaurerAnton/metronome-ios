// SPDX-License-Identifier: GPL-3.0-only
//
// MetronomeApp.swift
// Metronome
//
// Port of upstream com.bobek.metronome.MetronomeApplication and MainActivity.

import SwiftUI
import UIKit
import Combine
import MetronomeCore

@main
struct MetronomeApp: App {
    @StateObject private var appViewModel: AppViewModel
    @StateObject private var metronomeViewModel: MetronomeViewModel
    private let licenseRepository: LicenseRepository
    private let metronomeService: AVAudioEngineMetronomeService

    @Environment(\.scenePhase) private var scenePhase

    init() {
        let isUITesting = ProcessInfo.processInfo.arguments.contains("-UITesting")
        let suiteName = isUITesting ? "com.maureranton.metronome.uitests" : nil
        if isUITesting {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName!)
        }

        let settingsRepository = UserDefaultsSettingsRepository(suiteName: suiteName)
        let appVM = AppViewModel(settingsRepository: settingsRepository)
        let service = AVAudioEngineMetronomeService()
        let metroVM = MetronomeViewModel(settingsRepository: settingsRepository)
        metroVM.setMetronomeService(service)

        self.metronomeService = service
        self.licenseRepository = LicenseRepository()
        self._appViewModel = StateObject(wrappedValue: appVM)
        self._metronomeViewModel = StateObject(wrappedValue: metroVM)
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                appViewModel: appViewModel,
                metronomeViewModel: metronomeViewModel,
                licenseRepository: licenseRepository
            )
            .onChange(of: metronomeViewModel.playing) { isPlaying in
                // Port of MainActivity/MainContent FLAG_KEEP_SCREEN_ON while playing
                UIApplication.shared.isIdleTimerDisabled = isPlaying
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
                metronomeViewModel.flushPendingSettings()
                appViewModel.flushPendingWrites()
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                metronomeViewModel.flushPendingSettings()
                appViewModel.flushPendingWrites()
            }
        }
    }
}
