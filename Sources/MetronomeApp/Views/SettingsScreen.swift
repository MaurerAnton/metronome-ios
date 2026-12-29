// SPDX-License-Identifier: GPL-3.0-only
//
// SettingsScreen.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.settings.SettingsScreen.kt and SingleChoiceDialog.kt.

import SwiftUI
import MetronomeCore

struct SettingsScreen: View {
    @ObservedObject var appViewModel: AppViewModel
    @ObservedObject var metronomeViewModel: MetronomeViewModel
    let colorScheme: AppColorScheme

    @State private var showSoundDialog = false
    @State private var showNightModeDialog = false

    private let appVersion: String = {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }()

    var body: some View {
        ZStack {
            colorScheme.background.ignoresSafeArea()

            List {
                // Metronome Section
                Section {
                    Toggle(isOn: Binding(
                        get: { metronomeViewModel.emphasizeFirstBeat },
                        set: { metronomeViewModel.setEmphasizeFirstBeat($0) }
                    )) {
                        Text("Emphasize first beat")
                    }
                    .accessibilityIdentifier("emphasize_first_beat_toggle")

                    Button(action: { showSoundDialog = true }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Sound")
                                    .foregroundColor(colorScheme.onSurface)
                                Text(metronomeViewModel.sound.label)
                                    .font(.subheadline)
                                    .foregroundColor(colorScheme.onSurfaceVariant)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(colorScheme.onSurfaceVariant)
                        }
                    }
                    .accessibilityIdentifier("sound_setting_row")
                } header: {
                    Label {
                        Text("Metronome")
                    } icon: {
                        MetronomeGlyphIcon(color: colorScheme.primary)
                            .frame(width: 18, height: 18)
                    }
                    .foregroundColor(colorScheme.primary)
                }

                // Display Section
                Section {
                    Button(action: { showNightModeDialog = true }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Theme")
                                    .foregroundColor(colorScheme.onSurface)
                                Text(appViewModel.nightMode.label)
                                    .font(.subheadline)
                                    .foregroundColor(colorScheme.onSurfaceVariant)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(colorScheme.onSurfaceVariant)
                        }
                    }
                    .accessibilityIdentifier("night_mode_setting_row")
                } header: {
                    Label("Display", systemImage: "display")
                        .foregroundColor(colorScheme.primary)
                }

                // About Section
                Section {
                    HStack {
                        Text("Author")
                        Spacer()
                        Text("Philipp Bobek")
                            .foregroundColor(colorScheme.onSurfaceVariant)
                    }

                    NavigationLink(value: AppRoute.appLicense) {
                        HStack {
                            Text("License")
                            Spacer()
                            Text("GNU GPLv3")
                                .foregroundColor(colorScheme.onSurfaceVariant)
                        }
                    }
                    .accessibilityIdentifier("app_license_row")

                    NavigationLink(value: AppRoute.thirdPartyLicenses) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Third-party licenses")
                            Text("Licenses of the open-source libraries used in this app.")
                                .font(.subheadline)
                                .foregroundColor(colorScheme.onSurfaceVariant)
                        }
                    }
                    .accessibilityIdentifier("third_party_licenses_row")

                    Link(destination: URL(string: "https://github.com/Kr0oked/Metronome")!) {
                        HStack {
                            Text("Source code")
                                .foregroundColor(colorScheme.onSurface)
                            Spacer()
                            Text("GitHub")
                                .foregroundColor(colorScheme.onSurfaceVariant)
                        }
                    }

                    HStack {
                        Text("Version")
                        Spacer()
                        Text(appVersion)
                            .foregroundColor(colorScheme.onSurfaceVariant)
                    }
                } header: {
                    Label("About", systemImage: "questionmark.circle")
                        .foregroundColor(colorScheme.primary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(colorScheme.background)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showSoundDialog) {
            SingleChoiceDialogView(
                title: "Sound",
                entries: Sound.allCases,
                currentValue: metronomeViewModel.sound.preferenceValue,
                colorScheme: colorScheme,
                onValueSelected: { sound in
                    metronomeViewModel.setSound(sound)
                    showSoundDialog = false
                },
                onDismiss: { showSoundDialog = false }
            )
        }
        .sheet(isPresented: $showNightModeDialog) {
            SingleChoiceDialogView(
                title: "Theme",
                entries: AppNightMode.allCases,
                currentValue: appViewModel.nightMode.preferenceValue,
                colorScheme: colorScheme,
                onValueSelected: { mode in
                    appViewModel.setNightMode(mode)
                    showNightModeDialog = false
                },
                onDismiss: { showNightModeDialog = false }
            )
        }
    }
}

/// Generic single-choice radio dialog matching upstream `SingleChoiceDialog.kt`.
struct SingleChoiceDialogView<T: PreferenceChoice & Hashable & Identifiable>: View {
    let title: String
    let entries: [T]
    let currentValue: String
    let colorScheme: AppColorScheme
    let onValueSelected: (T) -> Void
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                colorScheme.background.ignoresSafeArea()

                List(entries) { entry in
                    let selected = entry.preferenceValue == currentValue
                    Button(action: { onValueSelected(entry) }) {
                        HStack(spacing: 12) {
                            Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                                .foregroundColor(selected ? colorScheme.primary : colorScheme.onSurfaceVariant)
                            Text(entry.label)
                                .font(selected ? .body.weight(.semibold) : .body)
                                .foregroundColor(colorScheme.onSurface)
                            Spacer()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("choice_\(entry.preferenceValue)")
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel", action: onDismiss)
                        .foregroundColor(colorScheme.primary)
                }
            }
        }
    }
}
