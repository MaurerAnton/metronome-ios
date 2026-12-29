// SPDX-License-Identifier: GPL-3.0-only
//
// LicenseRepositoryTest.swift
// MetronomeTests
//
// Port of upstream LicenseRepositoryTest.kt.

import XCTest
@testable import MetronomeCore

final class LicenseRepositoryTest: XCTestCase {

    private func thirdPartyLicenseFixture(libraries: [(name: String, content: String)]) -> (metadata: Data, licenses: Data) {
        var licensesString = ""
        var metadataLines: [String] = []
        for lib in libraries {
            let offset = licensesString.utf8.count
            licensesString += lib.content
            let length = lib.content.utf8.count
            metadataLines.append("\(offset):\(length) \(lib.name)")
        }
        return (
            Data(metadataLines.joined(separator: "\n").utf8),
            Data(licensesString.utf8)
        )
    }

    func testGetAppLicenseContentReadsGplRawResource() {
        let repo = LicenseRepository(rawResources: [
            "license_gpl_3_0.txt": Data("GPL v3 license text".utf8)
        ])
        XCTAssertEqual("GPL v3 license text", repo.getAppLicenseContent())
    }

    func testGetThirdPartyLibraryNamesCombinesParsedAndManualLibrariesSortedAlphabetically() {
        let (metadata, licenses) = thirdPartyLicenseFixture(libraries: [
            ("Zeta", "zeta license"),
            ("Alpha", "alpha license")
        ])
        let repo = LicenseRepository(rawResources: [
            "third_party_license_metadata": metadata,
            "third_party_licenses": licenses
        ])

        XCTAssertEqual(
            ["Alpha", "Material Symbols", "Zeta"],
            repo.getThirdPartyLibraryNames()
        )
    }

    func testGetThirdPartyLicenseContentReturnsManualResourceForMaterialSymbols() {
        let repo = LicenseRepository(rawResources: [
            "license_apache_2_0.txt": Data("Apache 2.0 text".utf8)
        ])
        XCTAssertEqual("Apache 2.0 text", repo.getThirdPartyLicenseContent(libraryName: "Material Symbols"))
    }

    func testGetThirdPartyLicenseContentMapsKnownLicenseUrlToBundledLicenseText() {
        let (metadata, licenses) = thirdPartyLicenseFixture(libraries: [
            ("SomeLib", "https://opensource.org/licenses/BSD-3-Clause")
        ])
        let repo = LicenseRepository(rawResources: [
            "third_party_license_metadata": metadata,
            "third_party_licenses": licenses,
            "license_bsd_3_clause.txt": Data("BSD 3-Clause text".utf8)
        ])

        XCTAssertEqual("BSD 3-Clause text", repo.getThirdPartyLicenseContent(libraryName: "SomeLib"))
    }

    func testGetThirdPartyLicenseContentReturnsRawLicenseTextForUnknownUrl() {
        let licenseContent = "Some custom license text that is not a known URL"
        let (metadata, licenses) = thirdPartyLicenseFixture(libraries: [
            ("CustomLib", licenseContent)
        ])
        let repo = LicenseRepository(rawResources: [
            "third_party_license_metadata": metadata,
            "third_party_licenses": licenses
        ])

        XCTAssertEqual(licenseContent, repo.getThirdPartyLicenseContent(libraryName: "CustomLib"))
    }

    func testGetThirdPartyLicenseContentReturnsEmptyStringForUnknownLibrary() {
        let (metadata, licenses) = thirdPartyLicenseFixture(libraries: [])
        let repo = LicenseRepository(rawResources: [
            "third_party_license_metadata": metadata,
            "third_party_licenses": licenses
        ])

        XCTAssertEqual("", repo.getThirdPartyLicenseContent(libraryName: "DoesNotExist"))
    }

    func testBundledLicensesLoadFromAppBundle() {
        let repoMain = LicenseRepository(bundle: Bundle.main, subdirectory: "Licenses")
        let repoTest = LicenseRepository(bundle: Bundle(for: LicenseRepositoryTestBundleMarker.self), subdirectory: "Licenses")
        let repo = repoMain.getAppLicenseContent().isEmpty ? repoTest : repoMain
        let gplText = repo.getAppLicenseContent()
        XCTAssertTrue(gplText.contains("GNU GENERAL PUBLIC LICENSE"))
        let names = repo.getThirdPartyLibraryNames()
        XCTAssertTrue(names.contains("Material Symbols"))
        let apache = repo.getThirdPartyLicenseContent(libraryName: "Material Symbols")
        XCTAssertTrue(apache.contains("Apache License"))
    }
}

private final class LicenseRepositoryTestBundleMarker {}
