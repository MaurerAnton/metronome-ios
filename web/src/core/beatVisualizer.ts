// SPDX-License-Identifier: GPL-3.0-only
// beatVisualizer.ts - Beat-dot state & layout helpers + WAV sample bank verification

import {
  BEATS_MAX,
  BEATS_MIN,
  SAMPLE_RATE_IN_HZ,
  SOUND_OPTIONS,
  SoundId,
  TickType,
  deserializeGaps,
  getCurrentBeat,
  getCurrentTickType,
  serializeGaps,
} from './models';
export { SAMPLE_RATE_IN_HZ };

export interface BeatDotModel {
  index: number;
  beatNumber: number;
  isGap: boolean;
  isFirstBeat: boolean;
  isActive: boolean;
  ariaLabel: string;
}

export function buildBeatDots(
  beats: number,
  gaps: number[],
  activeBeatIndex: number,
  emphasizeFirstBeat: boolean,
): BeatDotModel[] {
  const count = Math.max(BEATS_MIN, Math.min(BEATS_MAX, beats));
  const gapSet = new Set(gaps);
  const dots: BeatDotModel[] = [];
  for (let i = 0; i < count; i++) {
    const beatNumber = i + 1;
    const isGap = gapSet.has(beatNumber);
    const isFirstBeat = i === 0 && emphasizeFirstBeat;
    const isActive = activeBeatIndex === i;
    const kind = isFirstBeat ? 'strong' : 'weak';
    dots.push({
      index: i,
      beatNumber,
      isGap,
      isFirstBeat,
      isActive,
      ariaLabel: `Beat ${beatNumber} (${kind}${isGap ? ', silent gap' : ''})`,
    });
  }
  return dots;
}

export interface TempoStepperSpec {
  label: string;
  delta: number;
  title: string;
}

export const TEMPO_STEPPERS: TempoStepperSpec[] = [
  { label: '−10', delta: -10, title: 'Decrease tempo by 10 BPM' },
  { label: '−1', delta: -1, title: 'Decrease tempo by 1 BPM' },
  { label: '+1', delta: 1, title: 'Increase tempo by 1 BPM' },
  { label: '+10', delta: 10, title: 'Increase tempo by 10 BPM' },
];

export interface SoundBankDescription {
  id: SoundId;
  label: string;
  files: [string, string, string];
}

export function describeSoundBanks(): SoundBankDescription[] {
  return SOUND_OPTIONS.map((opt) => ({
    id: opt.id,
    label: opt.label,
    files: [
      `${opt.id}_strong.wav`,
      `${opt.id}_weak.wav`,
      `${opt.id}_sub.wav`,
    ],
  }));
}

export interface BeatGridSummary {
  beatCount: number;
  gapCount: number;
  gapList: number[];
  serializedGaps: string;
  activeBeat1Based: number;
  firstBeatTickType: TickType;
  hasSubdivisions: boolean;
}

export function summarizeBeatGrid(
  beats: number,
  subdivisions: number,
  gaps: number[],
  beatInBar: number,
  emphasizeFirstBeat: boolean,
): BeatGridSummary {
  const sorted = deserializeGaps(serializeGaps(gaps));
  return {
    beatCount: beats,
    gapCount: sorted.length,
    gapList: sorted,
    serializedGaps: serializeGaps(sorted),
    activeBeat1Based: getCurrentBeat({
      beatInBar,
      subdivisionIndex: 0,
      tickStartInBeat: 0,
    }),
    firstBeatTickType: getCurrentTickType(
      { beatInBar: 0, subdivisionIndex: 0, tickStartInBeat: 0 },
      emphasizeFirstBeat,
    ),
    hasSubdivisions: subdivisions > 1,
  };
}

export function formatBpmDisplay(tempo: number): string {
  return `${tempo} BPM`;
}

export function formatSubdivisionRatio(subdivisions: number): string {
  switch (subdivisions) {
    case 1:
      return 'Quarter notes (1x)';
    case 2:
      return 'Eighth notes (2x)';
    case 3:
      return 'Triplets (3x)';
    case 4:
      return 'Sixteenth notes (4x)';
    default:
      return `1/${subdivisions}x`;
  }
}

export function formatBeatCountLabel(beats: number): string {
  return beats === 1 ? '1 beat per bar' : `${beats} beats per bar`;
}

export const _SAMPLE_RATE = SAMPLE_RATE_IN_HZ;
