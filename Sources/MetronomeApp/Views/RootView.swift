// SPDX-License-Identifier: GPL-3.0-only
//
// RootView.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.MainContent (NavHost routes & theme wiring).

import SwiftUI
import MetronomeCore

enum AppRoute: Hashable {
    case settings
    case appLicense
    case thirdPartyLicenses
    case thirdPartyLicenseDetail(String)
}

struct RootView: View {
    @ObservedObject var appViewModel: AppViewModel
    @ObservedObject var metronomeViewModel: MetronomeViewModel
    let licenseRepository: LicenseRepository

    @Environment(\.colorScheme) private var systemColorScheme

    private var resolvedDarkMode: Bool {
        switch appViewModel.nightMode {
        case .no:
            return false
        case .yes:
            return true
        case .followSystem:
            return systemColorScheme == .dark
        }
    }

    var body: some View {
        let scheme = AppColorScheme.scheme(for: resolvedDarkMode)

        NavigationStack {
            MetronomeScreen(
                viewModel: metronomeViewModel,
                colorScheme: scheme
            )
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .settings:
                    SettingsScreen(
                        appViewModel: appViewModel,
                        metronomeViewModel: metronomeViewModel,
                        colorScheme: scheme
                    )
                case .appLicense:
                    LicenseView(
                        title: "GNU GPLv3",
                        licenseContent: licenseRepository.getAppLicenseContent(),
                        colorScheme: scheme
                    )
                case .thirdPartyLicenses:
                    ThirdPartyLicensesView(
                        libraryNames: licenseRepository.getThirdPartyLibraryNames(),
                        licenseRepository: licenseRepository,
                        colorScheme: scheme
                    )
                case .thirdPartyLicenseDetail(let libraryName):
                    LicenseView(
                        title: libraryName,
                        licenseContent: licenseRepository.getThirdPartyLicenseContent(libraryName: libraryName),
                        colorScheme: scheme
                    )
                }
            }
        }
        .tint(scheme.primary)
        .preferredColorScheme(resolvedDarkMode ? .dark : .light)
    }
}

/// Extension helper to allow programmatic route navigation from screens.
struct NavigationRouteLink<Label: View>: View {
    let route: AppRoute
    @ViewBuilder let label: () -> Label

    var body: some View {
        NavigationLink(value: route, label: label)
    }
}
