// SPDX-License-Identifier: GPL-3.0-only
// metronomeEngine.ts - Sample-accurate beat-grid renderer & scheduler ported from MetronomeCalculations / MetronomeViewModel

import {
  SAMPLE_RATE_IN_HZ,
  SoundId,
  TempoMarking,
  Tick,
  TickPosition,
  TickType,
  BEATS_DEFAULT,
  TEMPO_DEFAULT,
  tempoMarkingFor,
  clampTempo,
  isValidBeats,
  isValidSubdivisions,
  toggleGap,
  serializeGaps,
  deserializeGaps,
  calculateBeatSize,
  calculateFramesUntilNextTick,
  getCurrentTickType,
  getNextTickPosition,
  TapTempoCalculator,
} from './models';

export interface KeyValueStorage {
  getItem(key: string): string | null;
  setItem(key: string, value: string): void;
  removeItem(key: string): void;
}

export const PREF_KEYS = {
  beats: 'pref_beats',
  subdivisions: 'pref_subdivisions',
  tempo: 'pref_tempo',
  gaps: 'pref_gaps',
  emphasizeFirstBeat: 'pref_emphasize_first_beat',
  sound: 'pref_sound',
  theme: 'pref_theme',
} as const;

export type ThemeMode = 'follow_system' | 'light' | 'dark';

export interface MetronomePreferences {
  beats: number;
  subdivisions: number;
  tempo: number;
  gaps: number[];
  emphasizeFirstBeat: boolean;
  sound: SoundId;
  theme: ThemeMode;
}

export function defaultPreferences(): MetronomePreferences {
  return {
    beats: BEATS_DEFAULT,
    subdivisions: 1,
    tempo: TEMPO_DEFAULT,
    gaps: [],
    emphasizeFirstBeat: true,
    sound: SoundId.SquareWave,
    theme: 'follow_system',
  };
}

export class SettingsRepository {
  private readonly storage: KeyValueStorage;

  constructor(storage: KeyValueStorage) {
    this.storage = storage;
  }

  load(): MetronomePreferences {
    const def = defaultPreferences();
    const beats = Number(this.storage.getItem(PREF_KEYS.beats));
    const subdivisions = Number(this.storage.getItem(PREF_KEYS.subdivisions));
    const tempo = Number(this.storage.getItem(PREF_KEYS.tempo));
    const gapsRaw = this.storage.getItem(PREF_KEYS.gaps);
    const emphRaw = this.storage.getItem(PREF_KEYS.emphasizeFirstBeat);
    const soundRaw = this.storage.getItem(PREF_KEYS.sound) as SoundId | null;
    const themeRaw = this.storage.getItem(PREF_KEYS.theme) as ThemeMode | null;
    return {
      beats: isValidBeats(beats) ? beats : def.beats,
      subdivisions: isValidSubdivisions(subdivisions) ? subdivisions : def.subdivisions,
      tempo: Number.isInteger(tempo) && tempo >= 30 && tempo <= 252 ? tempo : def.tempo,
      gaps: gapsRaw ? deserializeGaps(gapsRaw) : def.gaps,
      emphasizeFirstBeat: emphRaw === null ? def.emphasizeFirstBeat : emphRaw === 'true',
      sound:
        soundRaw && Object.values(SoundId).includes(soundRaw) ? soundRaw : def.sound,
      theme:
        themeRaw === 'light' || themeRaw === 'dark' || themeRaw === 'follow_system'
          ? themeRaw
          : def.theme,
    };
  }

  save(prefs: MetronomePreferences): void {
    this.storage.setItem(PREF_KEYS.beats, String(prefs.beats));
    this.storage.setItem(PREF_KEYS.subdivisions, String(prefs.subdivisions));
    this.storage.setItem(PREF_KEYS.tempo, String(prefs.tempo));
    this.storage.setItem(PREF_KEYS.gaps, serializeGaps(prefs.gaps));
    this.storage.setItem(PREF_KEYS.emphasizeFirstBeat, String(prefs.emphasizeFirstBeat));
    this.storage.setItem(PREF_KEYS.sound, prefs.sound);
    this.storage.setItem(PREF_KEYS.theme, prefs.theme);
  }
}

export type TickCallback = (tick: Tick) => void;

/** Sample-accurate beat-grid step calculator usable both offline (tests/export) and with WebAudio. */
export class BeatGridClock {
  private position: TickPosition = { beatInBar: 0, subdivisionIndex: 0, tickStartInBeat: 0 };

  reset(): void {
    this.position = { beatInBar: 0, subdivisionIndex: 0, tickStartInBeat: 0 };
  }

  get currentPosition(): TickPosition {
    return { ...this.position };
  }

  /** Computes the next scheduled tick timestamps (in seconds from start) and advances the grid. */
  nextTickDelaySeconds(prefs: MetronomePreferences): { tick: Tick; delaySeconds: number } {
    const beatSize = calculateBeatSize(prefs.tempo);
    const tickType = getCurrentTickType(this.position, prefs.emphasizeFirstBeat);
    const beatNumber = this.position.beatInBar + 1;
    const isGap = prefs.subdivisions <= 1 && prefs.gaps.includes(beatNumber);
    const isFirstBeatOfBar = this.position.beatInBar === 0 && this.position.subdivisionIndex === 0;
    const tick: Tick = {
      tickType,
      beatInBar: this.position.beatInBar,
      subdivisionIndex: this.position.subdivisionIndex,
      isGap,
      isFirstBeatOfBar,
    };

    const framesUntilNext = calculateFramesUntilNextTick(
      this.position,
      0,
      beatSize,
      prefs.subdivisions,
    );
    // Advance by full span of current tick to next grid position
    const framesWritten =
      this.position.subdivisionIndex < prefs.subdivisions - 1
        ? Math.max(
            1,
            Math.floor(beatSize / prefs.subdivisions),
          )
        : 0;
    if (framesWritten === 0 || this.position.tickStartInBeat + framesWritten >= beatSize) {
      this.position = {
        beatInBar: this.position.beatInBar + 1 >= prefs.beats ? 0 : this.position.beatInBar + 1,
        subdivisionIndex: 0,
        tickStartInBeat: 0,
      };
    } else {
      this.position = getNextTickPosition(
        this.position,
        framesWritten,
        prefs.beats,
        beatSize,
        prefs.subdivisions,
      );
    }

    const delaySeconds =
      framesUntilNext > 0
        ? framesUntilNext / SAMPLE_RATE_IN_HZ
        : 60.0 / prefs.tempo / prefs.subdivisions;
    return { tick, delaySeconds };
  }
}

export interface MetronomeAudioAdapter {
  loadBuffers(sound: SoundId): Promise<void>;
  start(): void;
  stop(): void;
  updatePreferences(prefs: MetronomePreferences): void;
}

export class MetronomeViewModel {
  prefs: MetronomePreferences;
  playing = false;
  lastTick: Tick | null = null;
  tickCount = 0;
  currentBeat = 1;
  marking: TempoMarking;
  private readonly repo: SettingsRepository;
  private readonly tapCalculator: TapTempoCalculator;
  private audioAdapter: MetronomeAudioAdapter | null = null;
  private readonly onTick?: TickCallback;

  constructor(storage: KeyValueStorage, nowSeconds?: () => number, onTick?: TickCallback) {
    this.repo = new SettingsRepository(storage);
    this.prefs = this.repo.load();
    this.tapCalculator = new TapTempoCalculator(nowSeconds);
    this.marking = tempoMarkingFor(this.prefs.tempo);
    this.onTick = onTick;
  }

  attachAudio(adapter: MetronomeAudioAdapter): void {
    this.audioAdapter = adapter;
    adapter.updatePreferences(this.prefs);
  }

  private persist(): void {
    this.repo.save(this.prefs);
  }

  setBeats(value: number): void {
    if (!isValidBeats(value)) return;
    this.prefs = { ...this.prefs, beats: value, gaps: this.prefs.gaps.filter((g) => g <= value) };
    this.persist();
    this.audioAdapter?.updatePreferences(this.prefs);
  }

  setSubdivisions(value: number): void {
    if (!isValidSubdivisions(value)) return;
    this.prefs = { ...this.prefs, subdivisions: value };
    this.persist();
    this.audioAdapter?.updatePreferences(this.prefs);
  }

  setTempo(value: number): void {
    const clamped = clampTempo(value);
    this.prefs = { ...this.prefs, tempo: clamped };
    this.marking = tempoMarkingFor(clamped);
    this.persist();
    this.audioAdapter?.updatePreferences(this.prefs);
  }

  changeTempo(delta: number): void {
    this.setTempo(this.prefs.tempo + delta);
  }

  tapTempo(): void {
    const est = this.tapCalculator.registerTap();
    if (est !== null) this.setTempo(est);
  }

  toggleGapAt(beatNumber: number): void {
    if (beatNumber < 1 || beatNumber > this.prefs.beats) return;
    this.prefs = { ...this.prefs, gaps: toggleGap(this.prefs.gaps, beatNumber) };
    this.persist();
    this.audioAdapter?.updatePreferences(this.prefs);
  }

  setEmphasizeFirstBeat(enabled: boolean): void {
    this.prefs = { ...this.prefs, emphasizeFirstBeat: enabled };
    this.persist();
    this.audioAdapter?.updatePreferences(this.prefs);
  }

  setSound(sound: SoundId): void {
    this.prefs = { ...this.prefs, sound };
    this.persist();
    this.audioAdapter?.updatePreferences(this.prefs);
  }

  setTheme(theme: ThemeMode): void {
    this.prefs = { ...this.prefs, theme };
    this.persist();
  }

  async start(): Promise<void> {
    if (this.playing) return;
    this.playing = true;
    if (this.audioAdapter) {
      await this.audioAdapter.loadBuffers(this.prefs.sound);
      if (!this.playing) return;
      this.audioAdapter.updatePreferences(this.prefs);
      this.audioAdapter.start();
    }
  }

  stop(): void {
    if (!this.playing) return;
    this.audioAdapter?.stop();
    this.playing = false;
  }

  togglePlay(): void {
    if (this.playing) this.stop();
    else void this.start();
  }

  /** Called by audio adapter or test harness whenever a tick fires. */
  dispatchTick(tick: Tick): void {
    this.lastTick = tick;
    this.currentBeat = tick.beatInBar + 1;
    this.tickCount++;
    this.onTick?.(tick);
  }

  isBeatGap(beatNumber: number): boolean {
    return this.prefs.gaps.includes(beatNumber);
  }
}

export { TickType };
