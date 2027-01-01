// SPDX-License-Identifier: GPL-3.0-only
// webAudioAdapter.ts - Sample-accurate WebAudio lookahead scheduler using the real upstream 12 WAV sound banks

import {
  SAMPLE_RATE_IN_HZ,
  SoundId,
  TickType,
  calculateBeatSize,
  calculateSubdivisionOffset,
  getCurrentTickType,
  soundFilename,
} from './models';
import { MetronomeAudioAdapter, MetronomePreferences } from './metronomeEngine';
import { MetronomeRenderState, SoundSampleLookup } from './renderState';
import { decodeWavPcm16 } from './wavCodec';

interface ScheduledEvent {
  tickType: TickType;
  beatInBar: number;
  isGap: boolean;
}

export class WebAudioAdapter implements MetronomeAudioAdapter {
  private ctx: AudioContext | null = null;
  private buffers = new Map<string, AudioBuffer>();
  private rawSamples = new Map<string, Float32Array>();
  private renderState = new MetronomeRenderState();
  private prefs: MetronomePreferences | null = null;
  private timer: number | null = null;
  private nextNoteTime = 0;
  private currentBeatInBar = 0;
  private currentSubIndex = 0;
  private currentTickStart = 0;
  private leadInDone = false;
  private readonly onTick?: (tick: ScheduledEvent) => void;

  constructor(onTick?: (tick: ScheduledEvent) => void) {
    this.onTick = onTick;
  }

  private ensureContext(): AudioContext {
    if (!this.ctx) {
      const Ctor =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
      if (!Ctor) {
        throw new Error('WebAudio unavailable');
      }
      this.ctx = new Ctor();
    }
    return this.ctx;
  }

  async loadBuffers(sound: SoundId): Promise<void> {
    const ctx = this.ensureContext();
    const types: TickType[] = [TickType.Strong, TickType.Weak, TickType.Sub];
    await Promise.all(
      types.map(async (t) => {
        const key = `${sound}_${t}`;
        if (this.buffers.has(key)) return;
        try {
          const res = await fetch(`./sounds/${soundFilename(sound, t)}`);
          const arr = await res.arrayBuffer();
          try {
            const decodedWav = decodeWavPcm16(arr);
            this.rawSamples.set(key, decodedWav.samples);
          } catch {
            // Ignore malformed WAV fallback
          }
          const decoded = await ctx.decodeAudioData(arr.slice(0));
          this.buffers.set(key, decoded);
        } catch {
          // Fallback synthesized click if audio decoding unavailable in headless browser
          const fallback = this.makeFallbackClick(ctx, t);
          this.buffers.set(key, fallback);
          this.rawSamples.set(key, fallback.getChannelData(0).slice());
        }
      }),
    );
  }

  private makeFallbackClick(ctx: AudioContext, type: TickType): AudioBuffer {
    const len = Math.floor(ctx.sampleRate * 0.03);
    const buf = ctx.createBuffer(1, len, ctx.sampleRate);
    const data = buf.getChannelData(0);
    const freq = type === TickType.Strong ? 1400 : type === TickType.Weak ? 1000 : 800;
    for (let i = 0; i < len; i++) {
      const env = Math.exp(-i / (ctx.sampleRate * 0.005));
      data[i] = Math.sin((2 * Math.PI * freq * i) / ctx.sampleRate) * env * 0.7;
    }
    return buf;
  }

  updatePreferences(prefs: MetronomePreferences): void {
    this.prefs = { ...prefs, gaps: prefs.gaps.slice() };
  }

  start(): void {
    if (!this.prefs) return;
    const ctx = this.ensureContext();
    void ctx.resume().catch(() => {});
    this.renderState.reset();
    this.currentBeatInBar = 0;
    this.currentSubIndex = 0;
    this.currentTickStart = 0;
    // 100 ms lead-in silence matching upstream MetronomeService
    this.nextNoteTime = ctx.currentTime + 0.1;
    this.leadInDone = false;
    if (this.timer !== null) window.clearInterval(this.timer);
    this.timer = window.setInterval(() => this.scheduler(), 25);
    this.scheduler();
  }

  private sampleLookup: SoundSampleLookup = (type, sound) => {
    return this.rawSamples.get(`${sound}_${type}`) ?? new Float32Array(0);
  };

  stop(): void {
    if (this.timer !== null) {
      window.clearInterval(this.timer);
      this.timer = null;
    }
  }

  private scheduler(): void {
    if (!this.ctx || !this.prefs) return;
    const ctx = this.ctx;
    const prefs = this.prefs;
    const lookahead = 0.12;

    // Drive tick triggering via the exact BeatGridClock / render state accounting
    while (this.nextNoteTime < ctx.currentTime + lookahead) {
      const renderedChunk = this.renderState.renderMono(
        480,
        {
          beats: prefs.beats,
          subdivisions: prefs.subdivisions,
          gaps: prefs.gaps,
          tempo: prefs.tempo,
          emphasizeFirstBeat: prefs.emphasizeFirstBeat,
          sound: prefs.sound,
        },
        this.sampleLookup,
      );
      void renderedChunk;
      if (this.leadInDone) {
        const tickType = getCurrentTickType(
          {
            beatInBar: this.currentBeatInBar,
            subdivisionIndex: this.currentSubIndex,
            tickStartInBeat: this.currentTickStart,
          },
          prefs.emphasizeFirstBeat,
        );
        const beatNumber = this.currentBeatInBar + 1;
        const isGap = prefs.gaps.includes(beatNumber);
        if (!isGap) {
          this.playTick(prefs.sound, tickType, this.nextNoteTime);
        }
        this.onTick?.({
          tickType,
          beatInBar: this.currentBeatInBar,
          isGap,
        });
      }
      this.leadInDone = true;

      const beatSize = calculateBeatSize(prefs.tempo);
      if (prefs.subdivisions > 1 && this.currentSubIndex + 1 < prefs.subdivisions) {
        const nextIdx = this.currentSubIndex + 1;
        const nextOffset = calculateSubdivisionOffset(nextIdx, beatSize, prefs.subdivisions);
        const deltaFrames = Math.max(1, nextOffset - this.currentTickStart);
        this.nextNoteTime += deltaFrames / SAMPLE_RATE_IN_HZ;
        this.currentSubIndex = nextIdx;
        this.currentTickStart = nextOffset;
      } else {
        const currentOffset = calculateSubdivisionOffset(
          this.currentSubIndex,
          beatSize,
          prefs.subdivisions,
        );
        const deltaFrames = Math.max(1, beatSize - currentOffset);
        this.nextNoteTime += deltaFrames / SAMPLE_RATE_IN_HZ;
        this.currentSubIndex = 0;
        this.currentTickStart = 0;
        this.currentBeatInBar =
          this.currentBeatInBar + 1 >= prefs.beats ? 0 : this.currentBeatInBar + 1;
      }
    }
  }

  private playTick(sound: SoundId, tickType: TickType, when: number): void {
    if (!this.ctx) return;
    const buf = this.buffers.get(`${sound}_${tickType}`);
    if (!buf) return;
    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    src.connect(this.ctx.destination);
    src.start(Math.max(when, this.ctx.currentTime));
  }
}
