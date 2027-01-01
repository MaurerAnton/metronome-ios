// SPDX-License-Identifier: GPL-3.0-only
// licenseRepository.ts - Ported from MetronomeCore/Licenses/LicenseRepository.swift

export interface ThirdPartyLicenseMetadata {
  libraryName: string;
  offset: number;
  length: number;
}

export interface ThirdPartyLicenseEntry {
  metadata: ThirdPartyLicenseMetadata;
  licenseUrlOrContent: string;
}

export class LicenseRepository {
  static readonly manualLibraries = ['Material Symbols'];
  private readonly rawResources: Record<string, string>;

  constructor(rawResources: Record<string, string> = {}) {
    this.rawResources = rawResources;
  }

  getAppLicenseContent(): string {
    return this.rawResources['license_gpl_3_0.txt'] ?? 'GNU General Public License v3.0';
  }

  parseMetadata(raw: string): ThirdPartyLicenseMetadata[] {
    if (!raw) return [];
    const out: ThirdPartyLicenseMetadata[] = [];
    for (const line of raw.split(/\r?\n/)) {
      const spaceIdx = line.indexOf(' ');
      if (spaceIdx <= 0) continue;
      const range = line.slice(0, spaceIdx);
      const libraryName = line.slice(spaceIdx + 1).trim();
      const colonIdx = range.indexOf(':');
      if (colonIdx <= 0) continue;
      const offset = Number.parseInt(range.slice(0, colonIdx), 10);
      const length = Number.parseInt(range.slice(colonIdx + 1), 10);
      if (Number.isFinite(offset) && Number.isFinite(length) && libraryName) {
        out.push({ libraryName, offset, length });
      }
    }
    return out;
  }

  getThirdPartyLibraryNames(): string[] {
    const parsed = this.parseMetadata(this.rawResources['third_party_license_metadata'] ?? '').map(
      (m) => m.libraryName,
    );
    return Array.from(new Set([...parsed, ...LicenseRepository.manualLibraries])).sort();
  }

  getThirdPartyLicenseContent(libraryName: string): string {
    if (libraryName === 'Material Symbols') {
      return this.rawResources['license_apache_2_0.txt'] ?? 'Apache License 2.0';
    }
    const metadata = this.parseMetadata(
      this.rawResources['third_party_license_metadata'] ?? '',
    ).find((m) => m.libraryName === libraryName);
    if (!metadata) return '';
    const data = this.rawResources['third_party_licenses'] ?? '';
    const start = Math.max(0, Math.min(metadata.offset, data.length));
    const end = Math.max(start, Math.min(start + metadata.length, data.length));
    return data.slice(start, end);
  }
}

export { SAMPLE_RATE_IN_HZ } from './models';
export { calculateSubdivisionOffset };
import { calculateSubdivisionOffset } from './models';
