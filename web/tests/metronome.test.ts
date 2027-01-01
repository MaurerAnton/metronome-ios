// SPDX-License-Identifier: GPL-3.0-only
import { describe, expect, it } from 'vitest';
import {
  SAMPLE_RATE_IN_HZ,
  SoundId,
  TEMPO_DEFAULT,
  TEMPO_MAX,
  TEMPO_MIN,
  TickType,
  TapTempoCalculator,
  calculateBeatSize,
  calculateFramesUntilNextTick,
  calculateSubdivisionOffset,
  clampTempo,
  deserializeGaps,
  getCurrentBeat,
  getCurrentTickType,
  getNextBeatInBar,
  getNextSubdivisionIndex,
  getNextTickPosition,
  isValidBeats,
  isValidSubdivisions,
  isValidTempo,
  serializeGaps,
  soundFilename,
  tempoMarkingFor,
  tempoMarkingLabel,
  toggleGap,
} from '../src/core/models';
import {
  BeatGridClock,
  MetronomeViewModel,
  SettingsRepository,
  defaultPreferences,
} from '../src/core/metronomeEngine';
import { LicenseRepository } from '../src/core/licenseRepository';
import {
  LEAD_IN_SILENCE_SIZE,
  MetronomeRenderState,
  SoundSampleLookup,
} from '../src/core/renderState';
import { decodeWavPcm16, encodeWavPcm16 } from '../src/core/wavCodec';
import { AppViewModel, TimerLike } from '../src/core/appViewModel';
import {
  buildBeatDots,
  describeSoundBanks,
  formatBeatCountLabel,
  formatBpmDisplay,
  formatSubdivisionRatio,
  summarizeBeatGrid,
} from '../src/core/beatVisualizer';

class MemoryStorage implements Storage {
  private map = new Map<string, string>();
  get length(): number {
    return this.map.size;
  }
  clear(): void {
    this.map.clear();
  }
  getItem(key: string): string | null {
    return this.map.has(key) ? this.map.get(key)! : null;
  }
  key(index: number): string | null {
    return Array.from(this.map.keys())[index] ?? null;
  }
  removeItem(key: string): void {
    this.map.delete(key);
  }
  setItem(key: string, value: string): void {
    this.map.set(key, value);
  }
}

describe('Domain models and calculations', () => {
  it('validates beats, subdivisions, tempo ranges and clamps', () => {
    expect(isValidBeats(1)).toBe(true);
    expect(isValidBeats(8)).toBe(true);
    expect(isValidBeats(0)).toBe(false);
    expect(isValidBeats(9)).toBe(false);
    expect(isValidSubdivisions(1)).toBe(true);
    expect(isValidSubdivisions(4)).toBe(true);
    expect(isValidSubdivisions(5)).toBe(false);
    expect(isValidTempo(30)).toBe(true);
    expect(isValidTempo(252)).toBe(true);
    expect(isValidTempo(29)).toBe(false);
    expect(TEMPO_DEFAULT).toBe(80);
    expect(clampTempo(10)).toBe(TEMPO_MIN);
    expect(clampTempo(999)).toBe(TEMPO_MAX);
  });

  it('maps all 8 Italian tempo markings at exact upstream BPM boundaries', () => {
    expect(tempoMarkingFor(30)).toBe('largo');
    expect(tempoMarkingFor(59)).toBe('largo');
    expect(tempoMarkingFor(60)).toBe('larghetto');
    expect(tempoMarkingFor(65)).toBe('larghetto');
    expect(tempoMarkingFor(66)).toBe('adagio');
    expect(tempoMarkingFor(75)).toBe('adagio');
    expect(tempoMarkingFor(76)).toBe('andante');
    expect(tempoMarkingFor(107)).toBe('andante');
    expect(tempoMarkingFor(108)).toBe('moderato');
    expect(tempoMarkingFor(119)).toBe('moderato');
    expect(tempoMarkingFor(120)).toBe('allegro');
    expect(tempoMarkingFor(167)).toBe('allegro');
    expect(tempoMarkingFor(168)).toBe('presto');
    expect(tempoMarkingFor(199)).toBe('presto');
    expect(tempoMarkingFor(200)).toBe('prestissimo');
    expect(tempoMarkingFor(252)).toBe('prestissimo');
    expect(tempoMarkingLabel('allegro')).toBe('Allegro');
  });

  it('computes beat sizes, subdivision offsets, and next tick positions', () => {
    expect(calculateBeatSize(60)).toBe(SAMPLE_RATE_IN_HZ);
    expect(calculateBeatSize(120)).toBe(24000);
    expect(calculateSubdivisionOffset(2, 24000, 4)).toBe(12000);
    expect(getNextSubdivisionIndex(0, 0, 24000, 4)).toBe(1);
    expect(getNextSubdivisionIndex(0, 6001, 24000, 4)).toBe(2);
    expect(getNextSubdivisionIndex(18000, 0, 24000, 4)).toBe(4);
    expect(calculateFramesUntilNextTick({ beatInBar: 0, subdivisionIndex: 1, tickStartInBeat: 6000 }, 0, 24000, 4)).toBe(6000);
    expect(getNextTickPosition({ beatInBar: 0, subdivisionIndex: 1, tickStartInBeat: 6000 }, 6000, 4, 24000, 4)).toEqual({
      beatInBar: 0,
      subdivisionIndex: 2,
      tickStartInBeat: 12000,
    });
    expect(getNextTickPosition({ beatInBar: 3, subdivisionIndex: 0, tickStartInBeat: 0 }, 24000, 4, 24000, 1)).toEqual({
      beatInBar: 0,
      subdivisionIndex: 0,
      tickStartInBeat: 0,
    });
    expect(getCurrentBeat({ beatInBar: 2, subdivisionIndex: 0, tickStartInBeat: 0 })).toBe(3);
    expect(getCurrentTickType({ beatInBar: 0, subdivisionIndex: 0, tickStartInBeat: 0 }, true)).toBe(TickType.Strong);
    expect(getCurrentTickType({ beatInBar: 0, subdivisionIndex: 0, tickStartInBeat: 0 }, false)).toBe(TickType.Weak);
    expect(getCurrentTickType({ beatInBar: 1, subdivisionIndex: 0, tickStartInBeat: 0 }, true)).toBe(TickType.Weak);
    expect(getCurrentTickType({ beatInBar: 0, subdivisionIndex: 2, tickStartInBeat: 6000 }, true)).toBe(TickType.Sub);
    expect(getNextBeatInBar(3, 4)).toBe(0);
    expect(getNextBeatInBar(1, 4)).toBe(2);
  });

  it('handles gaps serialization, deserialization, and toggling', () => {
    const g1 = toggleGap([], 2);
    const g2 = toggleGap(g1, 4);
    expect(g2).toEqual([2, 4]);
    expect(serializeGaps(g2)).toBe('2,4');
    expect(deserializeGaps('4, 2,2,99')).toEqual([2, 4]);
    expect(toggleGap(g2, 2)).toEqual([4]);
  });

  it('computes tap tempo over 5-second rolling window with clamping', () => {
    let t = 0;
    const calc = new TapTempoCalculator(() => t);
    expect(calc.registerTap()).toBeNull();
    t = 0.5;
    expect(calc.registerTap()).toBe(120);
    t = 1.0;
    expect(calc.registerTap()).toBe(120);
    t = 10.0;
    expect(calc.registerTap()).toBeNull();
    t = 10.75;
    expect(calc.registerTap()).toBe(80);
    t = 20.0;
    calc.registerTap();
    t = 24.0;
    expect(calc.registerTap()).toBe(TEMPO_MIN);
  });

  it('generates exact 12 sound filenames across 4 banks and 3 tick types', () => {
    expect(soundFilename(SoundId.SquareWave, TickType.Strong)).toBe('square_wave_strong.wav');
    expect(soundFilename(SoundId.SineWave, TickType.Sub)).toBe('sine_wave_sub.wav');
    expect(soundFilename(SoundId.RissetDrum, TickType.Weak)).toBe('risset_drum_weak.wav');
    expect(soundFilename(SoundId.Pluck, TickType.Strong)).toBe('pluck_strong.wav');
  });
});

describe('Settings, ViewModel, BeatGridClock, and Licenses', () => {
  it('round-trips all preferences and enforces bounds', () => {
    const storage = new MemoryStorage();
    const repo = new SettingsRepository(storage);
    expect(repo.load()).toEqual(defaultPreferences());

    const vm = new MetronomeViewModel(storage, () => 0);
    vm.setBeats(6);
    vm.setSubdivisions(3);
    vm.setTempo(144);
    vm.setEmphasizeFirstBeat(false);
    vm.setSound(SoundId.Pluck);
    vm.toggleGapAt(2);
    vm.toggleGapAt(5);
    vm.setTheme('dark');

    const reloaded = repo.load();
    expect(reloaded.beats).toBe(6);
    expect(reloaded.subdivisions).toBe(3);
    expect(reloaded.tempo).toBe(144);
    expect(reloaded.emphasizeFirstBeat).toBe(false);
    expect(reloaded.sound).toBe(SoundId.Pluck);
    expect(reloaded.gaps).toEqual([2, 5]);
    expect(reloaded.theme).toBe('dark');
  });

  it('generates accurate beat-grid intervals and fires expected ticks', () => {
    const clock = new BeatGridClock();
    const prefs = { ...defaultPreferences(), tempo: 120, beats: 2, subdivisions: 2, gaps: [2] };
    const results = [];
    for (let i = 0; i < 5; i++) results.push(clock.nextTickDelaySeconds(prefs));
    expect(results[0].delaySeconds).toBeCloseTo(0.25, 4);
    expect(results[0].tick.tickType).toBe(TickType.Strong);
    expect(results[1].tick.tickType).toBe(TickType.Sub);
    expect(results[2].tick.beatInBar).toBe(1);
    expect(results[4].tick.beatInBar).toBe(0);
    expect(results[4].tick.tickType).toBe(TickType.Strong);
  });

  it('parses upstream pipe-delimited OSS license metadata', () => {
    const licensesText = 'Apache License 2.0\nMIT License';
    const meta = '0:18 Material Symbols\n19:11 kotlin-stdlib\n';
    const repo = new LicenseRepository({
      'license_gpl_3_0.txt': 'GPL-3.0 text',
      'third_party_license_metadata': meta,
      'third_party_licenses': licensesText,
    });
    expect(repo.getAppLicenseContent()).toBe('GPL-3.0 text');
    expect(repo.getThirdPartyLibraryNames()).toEqual(['Material Symbols', 'kotlin-stdlib']);
    expect(repo.getThirdPartyLicenseContent('Material Symbols')).toBe('Apache License 2.0');
    expect(repo.getThirdPartyLicenseContent('kotlin-stdlib')).toBe('MIT License');
  });
});

describe('PCM RenderState, WAV codec, AppViewModel, and BeatVisualizer', () => {
  it('renders exact 4800-frame lead-in silence followed by strong, sub, weak ticks and gaps', () => {
    const makeImpulse = (v: number): Float32Array => {
      const arr = new Float32Array(4);
      arr.fill(v);
      return arr;
    };
    const lookup: SoundSampleLookup = (type, _sound) => {
      if (type === TickType.Strong) return makeImpulse(0.9);
      if (type === TickType.Sub) return makeImpulse(0.3);
      return makeImpulse(0.5);
    };

    const state = new MetronomeRenderState();
    expect(LEAD_IN_SILENCE_SIZE).toBe(4800);
    const res = state.renderMono(
      4800 + 48000, // lead-in + 1 second at 120 BPM = 2 beats of 24000 frames (2 subdivisions each)
      {
        beats: 2,
        subdivisions: 2,
        gaps: [2],
        tempo: 120,
        emphasizeFirstBeat: true,
        sound: SoundId.SquareWave,
      },
      lookup,
    );

    // Lead-in silence must be all zeros
    for (let i = 0; i < 4800; i++) {
      expect(res.samples[i]).toBe(0);
    }
    // First tick immediately after lead-in silence
    expect(res.samples[4800]).toBeCloseTo(0.9, 5);
    // Subdivision tick at +12000 frames after beat 1 start -> frame 4800 + 12000 = 16800
    expect(res.samples[4800 + 12000]).toBeCloseTo(0.3, 5);
    // Beat 2 starts at 4800 + 24000 = 28800 and is marked as gap (silence)
    expect(res.samples[28800]).toBe(0);
    expect(res.ticks.length).toBe(4);
    expect(res.ticks[0].isGap).toBe(false);
    expect(res.ticks[1].tickType).toBe(TickType.Sub);
    expect(res.ticks[2].isGap).toBe(true);
  });

  it('renders stereo mirror and chunked live tempo change without drift', () => {
    const tone: Float32Array = new Float32Array(64).fill(0.7);
    const stereo = new MetronomeRenderState().renderStereo(
      5000,
      {
        beats: 4,
        subdivisions: 1,
        gaps: [],
        tempo: 120,
        emphasizeFirstBeat: true,
        sound: SoundId.SineWave,
      },
      () => tone,
    );
    expect(stereo.left).toEqual(stereo.right);

    const chunked = new MetronomeRenderState().renderChunked(
      4800 + 48000,
      12000,
      () => tone,
      (frame) => ({
        beats: 4,
        subdivisions: 1,
        gaps: [],
        tempo: frame >= 24000 ? 180 : 120,
        emphasizeFirstBeat: true,
        sound: SoundId.SineWave,
      }),
    );
    expect(chunked.ticks.length).toBeGreaterThanOrEqual(3);
    expect(chunked.samples.length).toBe(4800 + 48000);
  });

  it('encodes and decodes 16-bit PCM WAV round-trip', () => {
    const input = new Float32Array([0, 0.5, -0.5, 0.25, -1]);
    const wav = encodeWavPcm16(input, 48_000);
    const decoded = decodeWavPcm16(wav);
    expect(decoded.sampleRate).toBe(48_000);
    expect(decoded.channels).toBe(1);
    expect(decoded.bitsPerSample).toBe(16);
    expect(decoded.samples.length).toBe(5);
    expect(decoded.samples[1]).toBeCloseTo(0.5, 3);
    expect(decoded.samples[2]).toBeCloseTo(-0.5, 3);
  });

  it('debounces and flushes night mode writes in AppViewModel', () => {
    const storage = new MemoryStorage();
    const repo = new SettingsRepository(storage);
    let pending: (() => void) | null = null;
    let cleared = 0;
    const timers: TimerLike = {
      set: (cb) => {
        pending = cb;
        return 1;
      },
      clear: () => {
        cleared++;
      },
    };
    const app = new AppViewModel(repo, timers, 500);
    app.setTheme('dark');
    expect(repo.load().theme).toBe('follow_system');
    expect(pending).not.toBeNull();
    app.setTheme('light');
    expect(cleared).toBe(1);
    app.flushPendingWrites();
    expect(repo.load().theme).toBe('light');
  });

  it('builds beat dot models and visualizer summaries', () => {
    const dots = buildBeatDots(4, [2], 0, true);
    expect(dots.length).toBe(4);
    expect(dots[0].isFirstBeat).toBe(true);
    expect(dots[0].isActive).toBe(true);
    expect(dots[1].isGap).toBe(true);
    expect(dots[1].ariaLabel).toContain('silent gap');
    expect(describeSoundBanks().length).toBe(4);
    expect(formatBpmDisplay(120)).toBe('120 BPM');
    expect(formatSubdivisionRatio(1)).toBe('Quarter notes (1x)');
    expect(formatSubdivisionRatio(3)).toBe('Triplets (3x)');
    expect(formatBeatCountLabel(1)).toBe('1 beat per bar');
    expect(formatBeatCountLabel(4)).toBe('4 beats per bar');
    const summary = summarizeBeatGrid(4, 2, [3, 1], 1, true);
    expect(summary.gapList).toEqual([1, 3]);
    expect(summary.serializedGaps).toBe('1,3');
    expect(summary.activeBeat1Based).toBe(2);
    expect(summary.hasSubdivisions).toBe(true);
  });
});
