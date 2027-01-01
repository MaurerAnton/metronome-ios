// SPDX-License-Identifier: GPL-3.0-only
// models.ts - Domain models ported from MetronomeCore/Data/*.swift & MetronomeCalculations.swift

export const SAMPLE_RATE_IN_HZ = 48_000;
export const SILENCE_CHUNK_SIZE = 2400; // 50ms at 48kHz

export enum TickType {
  Strong = 'strong',
  Weak = 'weak',
  Sub = 'sub',
}

export enum SoundId {
  SquareWave = 'square_wave',
  SineWave = 'sine_wave',
  RissetDrum = 'risset_drum',
  Pluck = 'pluck',
}

export interface SoundOption {
  id: SoundId;
  label: string;
}

export const SOUND_OPTIONS: SoundOption[] = [
  { id: SoundId.SquareWave, label: 'Hard beep' },
  { id: SoundId.SineWave, label: 'Soft beep' },
  { id: SoundId.RissetDrum, label: 'Synth drum' },
  { id: SoundId.Pluck, label: 'Pluck' },
];

export function soundFilename(sound: SoundId, tickType: TickType): string {
  return `${sound}_${tickType}.wav`;
}

export type TempoMarking =
  | 'largo'
  | 'larghetto'
  | 'adagio'
  | 'andante'
  | 'moderato'
  | 'allegro'
  | 'presto'
  | 'prestissimo';

const TEMPO_LABELS: Record<TempoMarking, string> = {
  largo: 'Largo',
  larghetto: 'Larghetto',
  adagio: 'Adagio',
  andante: 'Andante',
  moderato: 'Moderato',
  allegro: 'Allegro',
  presto: 'Presto',
  prestissimo: 'Prestissimo',
};

export function tempoMarkingFor(tempo: number): TempoMarking {
  if (tempo < 60) return 'largo';
  if (tempo < 66) return 'larghetto';
  if (tempo < 76) return 'adagio';
  if (tempo < 108) return 'andante';
  if (tempo < 120) return 'moderato';
  if (tempo < 168) return 'allegro';
  if (tempo < 200) return 'presto';
  return 'prestissimo';
}

export function tempoMarkingLabel(marking: TempoMarking): string {
  return TEMPO_LABELS[marking];
}

export const TEMPO_MIN = 30;
export const TEMPO_MAX = 252;
export const TEMPO_DEFAULT = 80;
export const BEATS_MIN = 1;
export const BEATS_MAX = 8;
export const BEATS_DEFAULT = 4;
export const SUBDIVISIONS_MIN = 1;
export const SUBDIVISIONS_MAX = 4;
export const SUBDIVISIONS_DEFAULT = 1;

export function clampTempo(value: number): number {
  if (value < TEMPO_MIN) return TEMPO_MIN;
  if (value > TEMPO_MAX) return TEMPO_MAX;
  return Math.round(value);
}

export function isValidTempo(value: number): boolean {
  return Number.isInteger(value) && value >= TEMPO_MIN && value <= TEMPO_MAX;
}

export function isValidBeats(value: number): boolean {
  return Number.isInteger(value) && value >= BEATS_MIN && value <= BEATS_MAX;
}

export function isValidSubdivisions(value: number): boolean {
  return Number.isInteger(value) && value >= SUBDIVISIONS_MIN && value <= SUBDIVISIONS_MAX;
}

export function serializeGaps(gaps: number[]): string {
  return Array.from(new Set(gaps.filter((g) => g >= BEATS_MIN && g <= BEATS_MAX)))
    .sort((a, b) => a - b)
    .join(',');
}

export function deserializeGaps(raw: string): number[] {
  return raw
    .split(',')
    .map((s) => Number.parseInt(s.trim(), 10))
    .filter((n) => Number.isInteger(n) && n >= BEATS_MIN && n <= BEATS_MAX)
    .sort((a, b) => a - b)
    .filter((v, i, arr) => i === 0 || arr[i - 1] !== v);
}

export function toggleGap(gaps: number[], beat: number): number[] {
  const set = new Set(gaps);
  if (set.has(beat)) set.delete(beat);
  else set.add(beat);
  return Array.from(set).sort((a, b) => a - b);
}

export interface TickPosition {
  beatInBar: number; // 0-based
  subdivisionIndex: number;
  tickStartInBeat: number;
}

export interface Tick {
  tickType: TickType;
  beatInBar: number;
  subdivisionIndex: number;
  isGap: boolean;
  isFirstBeatOfBar: boolean;
}

export function getCurrentBeat(pos: TickPosition): number {
  return pos.beatInBar + 1; // 1-based
}

export function getCurrentTickType(pos: TickPosition, emphasizeFirstBeat: boolean): TickType {
  if (pos.subdivisionIndex !== 0) return TickType.Sub;
  if (emphasizeFirstBeat && pos.beatInBar === 0) return TickType.Strong;
  return TickType.Weak;
}

export function calculateBeatSize(tempo: number): number {
  return Math.floor((60 * SAMPLE_RATE_IN_HZ) / tempo);
}

export function calculateSubdivisionOffset(
  subdivisionIndex: number,
  beatSize: number,
  subdivisions: number,
): number {
  return Math.floor((subdivisionIndex * beatSize) / subdivisions);
}

export function getNextSubdivisionIndex(
  tickStartInBeat: number,
  framesWritten: number,
  beatSize: number,
  subdivisions: number,
): number {
  const earliestNextTickStart = tickStartInBeat + Math.max(framesWritten, 1);
  if (subdivisions > 1) {
    for (let index = 1; index < subdivisions; index++) {
      if (calculateSubdivisionOffset(index, beatSize, subdivisions) >= earliestNextTickStart) {
        return index;
      }
    }
  }
  return subdivisions;
}

export function calculateFramesUntilNextTick(
  position: TickPosition,
  framesWritten: number,
  beatSize: number,
  subdivisions: number,
): number {
  const nextIndex = getNextSubdivisionIndex(
    position.tickStartInBeat,
    framesWritten,
    beatSize,
    subdivisions,
  );
  const nextOffset = calculateSubdivisionOffset(nextIndex, beatSize, subdivisions);
  return Math.max(nextOffset - position.tickStartInBeat, 0);
}

export function getNextBeatInBar(beatInBar: number, beats: number): number {
  return beatInBar + 1 >= beats ? 0 : beatInBar + 1;
}

export function getNextTickPosition(
  position: TickPosition,
  framesWritten: number,
  beats: number,
  beatSize: number,
  subdivisions: number,
): TickPosition {
  const nextIndex = getNextSubdivisionIndex(
    position.tickStartInBeat,
    framesWritten,
    beatSize,
    subdivisions,
  );
  if (nextIndex < subdivisions) {
    return {
      beatInBar: position.beatInBar,
      subdivisionIndex: nextIndex,
      tickStartInBeat: position.tickStartInBeat + framesWritten,
    };
  }
  return {
    beatInBar: getNextBeatInBar(position.beatInBar, beats),
    subdivisionIndex: 0,
    tickStartInBeat: 0,
  };
}

/** Rolling 5-second tap-tempo window matching upstream TapTempoCalculator.swift. */
export class TapTempoCalculator {
  static readonly tapWindowSeconds = 5.0;
  private taps: number[] = [];
  private readonly nowSeconds: () => number;

  constructor(nowSeconds: () => number = () => Date.now() / 1000) {
    this.nowSeconds = nowSeconds;
  }

  reset(): void {
    this.taps = [];
  }

  registerTap(): number | null {
    const elapsed = this.nowSeconds();
    this.taps = this.taps.filter((t) => elapsed - t <= TapTempoCalculator.tapWindowSeconds);
    this.taps.push(elapsed);
    if (this.taps.length < 2) return null;
    let total = 0;
    for (let i = 1; i < this.taps.length; i++) {
      total += this.taps[i] - this.taps[i - 1];
    }
    const avg = total / (this.taps.length - 1);
    if (avg <= 0) return null;
    return clampTempo(Math.floor(60.0 / avg));
  }
}
