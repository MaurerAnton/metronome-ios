// SPDX-License-Identifier: GPL-3.0-only
// tempoPresets.ts - Musical tempo catalog, quick presets, keyboard bindings & offline WAV rendering

import {
  SAMPLE_RATE_IN_HZ,
  SoundId,
  TEMPO_MAX,
  TEMPO_MIN,
  TickType,
  tempoMarkingFor,
  tempoMarkingLabel,
  type TempoMarking,
} from './models';
import { MetronomeRenderState, SoundSampleLookup } from './renderState';
import { encodeWavPcm16 } from './wavCodec';

export interface TempoPreset {
  id: string;
  bpm: number;
  marking: TempoMarking;
  label: string;
  description: string;
}

export const QUICK_TEMPO_PRESETS: TempoPreset[] = [
  { id: 'lento', bpm: 60, marking: 'larghetto', label: '60 BPM', description: 'Slow practice' },
  { id: 'andante', bpm: 80, marking: 'andante', label: '80 BPM', description: 'Walking pace' },
  { id: 'moderato', bpm: 108, marking: 'moderato', label: '108 BPM', description: 'Moderate' },
  { id: 'allegro', bpm: 120, marking: 'allegro', label: '120 BPM', description: 'Standard Allegro' },
  { id: 'vivace', bpm: 144, marking: 'allegro', label: '144 BPM', description: 'Brisk Allegro' },
  { id: 'presto', bpm: 180, marking: 'presto', label: '180 BPM', description: 'Fast Presto' },
];

export interface TempoBandInfo {
  marking: TempoMarking;
  label: string;
  minBpm: number;
  maxBpm: number;
  typicalBpm: number;
}

export const TEMPO_BANDS: TempoBandInfo[] = [
  { marking: 'largo', label: tempoMarkingLabel('largo'), minBpm: TEMPO_MIN, maxBpm: 59, typicalBpm: 48 },
  { marking: 'larghetto', label: tempoMarkingLabel('larghetto'), minBpm: 60, maxBpm: 65, typicalBpm: 62 },
  { marking: 'adagio', label: tempoMarkingLabel('adagio'), minBpm: 66, maxBpm: 75, typicalBpm: 70 },
  { marking: 'andante', label: tempoMarkingLabel('andante'), minBpm: 76, maxBpm: 107, typicalBpm: 84 },
  { marking: 'moderato', label: tempoMarkingLabel('moderato'), minBpm: 108, maxBpm: 119, typicalBpm: 112 },
  { marking: 'allegro', label: tempoMarkingLabel('allegro'), minBpm: 120, maxBpm: 167, typicalBpm: 132 },
  { marking: 'presto', label: tempoMarkingLabel('presto'), minBpm: 168, maxBpm: 199, typicalBpm: 184 },
  { marking: 'prestissimo', label: tempoMarkingLabel('prestissimo'), minBpm: 200, maxBpm: TEMPO_MAX, typicalBpm: 216 },
];

export function tempoBandFor(bpm: number): TempoBandInfo {
  const marking = tempoMarkingFor(bpm);
  return TEMPO_BANDS.find((b) => b.marking === marking) ?? TEMPO_BANDS[3];
}

export interface TempoSummary {
  bpm: number;
  marking: TempoMarking;
  bandLabel: string;
  beatDurationMs: number;
  barDurationSeconds: number;
  percentOfRange: number;
}

export function summarizeTempo(
  bpm: number,
  beatsPerBar: number,
  subdivisions: number,
): TempoSummary {
  const marking = tempoMarkingFor(bpm);
  const beatDurationMs = (60_000 / bpm) * 1000;
  const barDurationSeconds = (60 / bpm) * beatsPerBar;
  const percentOfRange =
    ((bpm - TEMPO_MIN) / Math.max(1, TEMPO_MAX - TEMPO_MIN)) * 100;
  void subdivisions;
  return {
    bpm,
    marking,
    bandLabel: tempoMarkingLabel(marking),
    beatDurationMs,
    barDurationSeconds,
    percentOfRange,
  };
}

export type MetronomeKeyboardAction =
  | 'toggle_play'
  | 'tap_tempo'
  | 'tempo_up'
  | 'tempo_down'
  | 'tempo_up_10'
  | 'tempo_down_10'
  | 'beats_inc'
  | 'beats_dec'
  | 'subdivisions_inc'
  | 'subdivisions_dec'
  | 'theme_cycle'
  | null;

export function mapKeyToAction(key: string): MetronomeKeyboardAction {
  switch (key) {
    case ' ':
    case 'Spacebar':
      return 'toggle_play';
    case 't':
    case 'T':
      return 'tap_tempo';
    case 'ArrowUp':
      return 'tempo_up';
    case 'ArrowDown':
      return 'tempo_down';
    case 'PageUp':
      return 'tempo_up_10';
    case 'PageDown':
      return 'tempo_down_10';
    case ']':
      return 'beats_inc';
    case '[':
      return 'beats_dec';
    case '.':
      return 'subdivisions_inc';
    case ',':
      return 'subdivisions_dec';
    case 'd':
    case 'D':
      return 'theme_cycle';
    default:
      return null;
  }
}

export function makeSyntheticClickBank(): Record<string, Float32Array> {
  const make = (freq: number, amp: number): Float32Array => {
    const len = 1024;
    const arr = new Float32Array(len);
    for (let i = 0; i < len; i++) {
      const env = Math.exp(-i / 180);
      arr[i] = Math.sin((2 * Math.PI * freq * i) / SAMPLE_RATE_IN_HZ) * env * amp;
    }
    return arr;
  };
  const bank: Record<string, Float32Array> = {};
  for (const sound of Object.values(SoundId)) {
    bank[`${sound}:${TickType.Strong}`] = make(1480, 0.8);
    bank[`${sound}:${TickType.Weak}`] = make(1080, 0.65);
    bank[`${sound}:${TickType.Sub}`] = make(820, 0.45);
  }
  return bank;
}

export interface OfflineRenderOptions {
  bpm: number;
  beats: number;
  subdivisions: number;
  gaps: number[];
  bars: number;
  emphasizeFirstBeat: boolean;
  sound: SoundId;
}

/** Renders `bars` full measures using `MetronomeRenderState` into a 16-bit PCM WAV ArrayBuffer. */
export function renderMetronomeLoopToWav(
  options: OfflineRenderOptions,
  customLookup?: SoundSampleLookup,
): ArrayBuffer {
  const bank = makeSyntheticClickBank();
  const lookup: SoundSampleLookup =
    customLookup ?? ((type, sound) => bank[`${sound}:${type}`] ?? new Float32Array(0));
  const totalFrames = Math.max(
    1,
    Math.round((options.bars * options.beats * 60 * SAMPLE_RATE_IN_HZ) / options.bpm),
  );
  const state = new MetronomeRenderState();
  const rendered = state.renderChunked(
    totalFrames,
    2400,
    lookup,
    () => ({
      beats: options.beats,
      subdivisions: options.subdivisions,
      gaps: options.gaps,
      tempo: options.bpm,
      emphasizeFirstBeat: options.emphasizeFirstBeat,
      sound: options.sound,
    }),
  );
  return encodeWavPcm16(rendered.samples, SAMPLE_RATE_IN_HZ);
}
