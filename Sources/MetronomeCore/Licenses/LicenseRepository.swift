// SPDX-License-Identifier: GPL-3.0-only
//
// LicenseRepository.swift
// Metronome
//
// Port of upstream com.bobek.metronome.licenses.LicenseRepository.

import Foundation

/// Metadata record parsed from upstream Google OSS licenses pipe-delimited metadata format (`offset:length name`).
public struct ThirdPartyLicenseMetadata: Equatable, Sendable {
    public let libraryName: String
    public let offset: Int
    public let length: Int

    public init(libraryName: String, offset: Int, length: Int) {
        self.libraryName = libraryName
        self.offset = offset
        self.length = length
    }
}

public struct ThirdPartyLicenseEntry: Equatable, Sendable {
    public let metadata: ThirdPartyLicenseMetadata
    public let licenseUrlOrContent: String

    public init(metadata: ThirdPartyLicenseMetadata, licenseUrlOrContent: String) {
        self.metadata = metadata
        self.licenseUrlOrContent = licenseUrlOrContent
    }
}

/// Provides app license text and third-party library license metadata/content with bundled URL resolution.
public final class LicenseRepository: @unchecked Sendable {
    public static let manualLicenseResources: [String: String] = [
        "Material Symbols": "license_apache_2_0.txt"
    ]

    public static let licenseURLResources: [String: String] = [
        "http://www.apache.org/licenses/LICENSE-2.0.txt": "license_apache_2_0.txt",
        "https://www.apache.org/licenses/LICENSE-2.0.txt": "license_apache_2_0.txt",
        "https://opensource.org/licenses/BSD-3-Clause": "license_bsd_3_clause.txt",
        "https://www.gnu.org/licenses/lgpl+gpl-3.0.txt": "license_lgpl_gpl_3_0.txt"
    ]

    private let rawResources: [String: Data]

    public init(bundle: Bundle = .main, subdirectory: String = "Licenses") {
        var table: [String: Data] = [:]
        if let url = Self.resolveURL(name: "licenses.json", bundle: bundle, subdirectory: subdirectory),
           let data = try? Data(contentsOf: url),
           let parsed = try? JSONDecoder().decode([String: String].self, from: data) {
            for (key, value) in parsed {
                table[key] = Data(value.utf8)
            }
        }
        let filenames = [
            "license_gpl_3_0.txt",
            "license_apache_2_0.txt",
            "license_bsd_3_clause.txt",
            "license_lgpl_gpl_3_0.txt",
            "third_party_license_metadata",
            "third_party_licenses"
        ]
        for name in filenames where table[name] == nil {
            if let url = Self.resolveURL(name: name, bundle: bundle, subdirectory: subdirectory),
               let data = try? Data(contentsOf: url) {
                table[name] = data
            }
        }
        self.rawResources = table
    }

    /// Initializes from explicit raw resource data map keyed by resource name (used by tests).
    public init(rawResources: [String: Data]) {
        self.rawResources = rawResources
    }

    public func getAppLicenseContent() -> String {
        readRawText(named: "license_gpl_3_0.txt")
    }

    public func getThirdPartyLibraryNames() -> [String] {
        let metadataData = rawResources["third_party_license_metadata"] ?? Data()
        let parsedNames = parseMetadata(metadataData).map(\.libraryName)
        return (parsedNames + Self.manualLicenseResources.keys).sorted()
    }

    public func getThirdPartyLicenseContent(libraryName: String) -> String {
        if let manualFilename = Self.manualLicenseResources[libraryName] {
            return readRawText(named: manualFilename)
        }

        let metadataData = rawResources["third_party_license_metadata"] ?? Data()
        let licensesData = rawResources["third_party_licenses"] ?? Data()
        guard let metadata = parseMetadata(metadataData).first(where: { $0.libraryName == libraryName }) else {
            return ""
        }
        let licenseUrlOrContent = parseLicense(metadata: metadata, licensesData: licensesData).licenseUrlOrContent
        if let mappedFilename = Self.licenseURLResources[licenseUrlOrContent],
           rawResources[mappedFilename] != nil {
            return readRawText(named: mappedFilename)
        }
        return licenseUrlOrContent
    }

    public func parseMetadata(_ data: Data) -> [ThirdPartyLicenseMetadata] {
        guard let text = String(data: data, encoding: .utf8), !text.isEmpty else {
            return []
        }
        var results: [ThirdPartyLicenseMetadata] = []
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            guard parts.count == 2 else { continue }
            let rangeParts = parts[0].split(separator: ":", maxSplits: 1)
            guard rangeParts.count == 2,
                  let offset = Int(rangeParts[0]),
                  let length = Int(rangeParts[1]) else {
                continue
            }
            let libraryName = String(parts[1])
            results.append(ThirdPartyLicenseMetadata(libraryName: libraryName, offset: offset, length: length))
        }
        return results
    }

    public func parseLicense(metadata: ThirdPartyLicenseMetadata, licensesData: Data) -> ThirdPartyLicenseEntry {
        let start = max(0, min(metadata.offset, licensesData.count))
        let end = max(start, min(start + metadata.length, licensesData.count))
        let slice = licensesData.subdata(in: start..<end)
        let content = String(data: slice, encoding: .utf8) ?? ""
        return ThirdPartyLicenseEntry(metadata: metadata, licenseUrlOrContent: content)
    }

    private func readRawText(named name: String) -> String {
        guard let data = rawResources[name] else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    private static func resolveURL(name: String, bundle: Bundle, subdirectory: String) -> URL? {
        if let url = bundle.url(forResource: name, withExtension: nil, subdirectory: subdirectory) {
            return url
        }
        let ns = name as NSString
        let base = ns.deletingPathExtension
        let ext = ns.pathExtension
        if !ext.isEmpty {
            if let url = bundle.url(forResource: base, withExtension: ext, subdirectory: subdirectory) {
                return url
            }
            if let url = bundle.url(forResource: base, withExtension: ext) {
                return url
            }
        }
        return bundle.url(forResource: name, withExtension: nil)
    }
}
