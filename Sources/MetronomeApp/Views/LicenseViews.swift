// SPDX-License-Identifier: GPL-3.0-only
//
// LicenseViews.swift
// Metronome
//
// Port of upstream com.bobek.metronome.ui.licenses.ThirdPartyLicensesScreen.kt and LicenseScreen.kt.

import SwiftUI
import MetronomeCore

struct ThirdPartyLicensesView: View {
    let libraryNames: [String]
    let licenseRepository: LicenseRepository
    let colorScheme: AppColorScheme

    var body: some View {
        ZStack {
            colorScheme.background.ignoresSafeArea()

            List(libraryNames, id: \.self) { libraryName in
                NavigationLink(value: AppRoute.thirdPartyLicenseDetail(libraryName)) {
                    Text(libraryName)
                        .foregroundColor(colorScheme.onSurface)
                }
                .accessibilityIdentifier("third_party_library_\(libraryName)")
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Third-party licenses")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct LicenseView: View {
    let title: String
    let licenseContent: String
    let colorScheme: AppColorScheme

    var body: some View {
        ZStack {
            colorScheme.background.ignoresSafeArea()

            ScrollView {
                Text(licenseContent)
                    .font(.footnote.monospaced())
                    .foregroundColor(colorScheme.onSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .textSelection(.enabled)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
