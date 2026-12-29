// SPDX-License-Identifier: GPL-3.0-only
//
// AppViewModel.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.AppViewModel.

import Foundation
import Combine

public protocol IAppViewModel: AnyObject {
    func getNightModeFlow() -> AnyPublisher<AppNightMode, Never>
    var nightMode: AppNightMode { get }
    func setNightMode(_ nightMode: AppNightMode)
}

/// Manages app-level night mode state with 1-second debounced persistence to `SettingsRepository`.
public final class AppViewModel: ObservableObject, IAppViewModel {
    public static let settingsDebounceInterval: TimeInterval = 1.0

    @Published public private(set) var nightMode: AppNightMode = .followSystem

    private let settingsRepository: SettingsRepository
    private let debounceQueue: DispatchQueue
    private let debounceInterval: TimeInterval
    private var cancellables = Set<AnyCancellable>()
    private var pendingNightModeWorkItem: DispatchWorkItem?
    private var isInitialized = false

    public init(
        settingsRepository: SettingsRepository,
        debounceInterval: TimeInterval = AppViewModel.settingsDebounceInterval,
        debounceQueue: DispatchQueue = .main
    ) {
        self.settingsRepository = settingsRepository
        self.debounceInterval = debounceInterval
        self.debounceQueue = debounceQueue

        self.nightMode = settingsRepository.getNightModeValue()
        self.isInitialized = true
    }

    public func getNightModeFlow() -> AnyPublisher<AppNightMode, Never> {
        $nightMode.eraseToAnyPublisher()
    }

    public func setNightMode(_ nightMode: AppNightMode) {
        guard nightMode != self.nightMode else { return }
        self.nightMode = nightMode
        guard isInitialized else { return }

        pendingNightModeWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.settingsRepository.setNightMode(nightMode)
        }
        pendingNightModeWorkItem = workItem
        debounceQueue.asyncAfter(deadline: .now() + debounceInterval, execute: workItem)
    }

    /// Forces immediate flush of any pending debounced write (useful on app backgrounding or tests).
    public func flushPendingWrites() {
        pendingNightModeWorkItem?.cancel()
        pendingNightModeWorkItem = nil
        settingsRepository.setNightMode(nightMode)
    }
}

/// Preview/stub snapshot view model matching upstream `ComposeAppViewModel`.
public final class PreviewAppViewModel: IAppViewModel, ObservableObject {
    @Published public private(set) var nightMode: AppNightMode

    public init(nightMode: AppNightMode = .followSystem) {
        self.nightMode = nightMode
    }

    public func getNightModeFlow() -> AnyPublisher<AppNightMode, Never> {
        $nightMode.eraseToAnyPublisher()
    }

    public func setNightMode(_ nightMode: AppNightMode) {
        self.nightMode = nightMode
    }
}
