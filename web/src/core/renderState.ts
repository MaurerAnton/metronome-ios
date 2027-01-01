// SPDX-License-Identifier: GPL-3.0-only
// renderState.ts - Exact PCM float renderer ported from MetronomeCore/Audio/MetronomeRenderState.swift

import {
  SAMPLE_RATE_IN_HZ,
  SoundId,
  Tick,
  TickPosition,
  TickType,
  calculateBeatSize,
  calculateFramesUntilNextTick,
  getCurrentBeat,
  getCurrentTickType,
  getNextTickPosition,
} from './models';

export const SILENCE_CHUNK_SIZE = 8_000;
export const LEAD_IN_SILENCE_SIZE = SAMPLE_RATE_IN_HZ / 10; // 4800 frames (100 ms)

export interface MetronomeRenderParameters {
  beats: number;
  subdivisions: number;
  gaps: number[];
  tempo: number;
  emphasizeFirstBeat: boolean;
  sound: SoundId;
}

export type SoundSampleLookup = (type: TickType, sound: SoundId) => Float32Array;

export interface RenderedChunk {
  samples: Float32Array;
  ticks: Tick[];
}

export interface RecordedTick {
  frame: number;
  tick: Tick;
}

/** Pure 48 kHz mono PCM float renderer implementing exact tick period accounting from upstream Metronome.kt. */
export class MetronomeRenderState {
  position: TickPosition = { beatInBar: 0, subdivisionIndex: 0, tickStartInBeat: 0 };
  framesWrittenInPeriod = 0;
  leadInRemaining = LEAD_IN_SILENCE_SIZE;
  hasStartedFirstTick = false;
  isInTickSound = false;
  tickSoundOffset = 0;
  tickSoundEnd = 0;
  totalFramesRendered = 0;

  private cachedSound: Float32Array = new Float32Array(0);
  private cachedSoundKey = '';

  reset(): void {
    this.position = { beatInBar: 0, subdivisionIndex: 0, tickStartInBeat: 0 };
    this.framesWrittenInPeriod = 0;
    this.leadInRemaining = LEAD_IN_SILENCE_SIZE;
    this.hasStartedFirstTick = false;
    this.isInTickSound = false;
    this.tickSoundOffset = 0;
    this.tickSoundEnd = 0;
    this.totalFramesRendered = 0;
    this.cachedSound = new Float32Array(0);
    this.cachedSoundKey = '';
  }

  private lookupSample(
    type: TickType,
    sound: SoundId,
    lookup: SoundSampleLookup,
  ): Float32Array {
    const key = `${sound}:${type}`;
    if (key !== this.cachedSoundKey) {
      this.cachedSound = lookup(type, sound);
      this.cachedSoundKey = key;
    }
    return this.cachedSound;
  }

  renderMono(
    frameCount: number,
    params: MetronomeRenderParameters,
    soundLookup: SoundSampleLookup,
  ): RenderedChunk {
    const output = new Float32Array(frameCount);
    const startedTicks: Tick[] = [];
    let framesToFill = frameCount;
    let outOffset = 0;

    let iterations = 0;
    const maxIterations = Math.max(frameCount * 8, 512);

    while (framesToFill > 0 && iterations < maxIterations) {
      iterations++;

      // 1. Lead-in silence before first tick (100 ms = 4800 frames)
      if (this.leadInRemaining > 0) {
        const n = Math.min(this.leadInRemaining, framesToFill);
        this.leadInRemaining -= n;
        outOffset += n;
        framesToFill -= n;
        this.totalFramesRendered += n;
        continue;
      }

      // 2. Emit the very first tick (beat 1) immediately after lead-in silence
      if (!this.hasStartedFirstTick) {
        this.hasStartedFirstTick = true;
        const beat = getCurrentBeat(this.position);
        const tickType = getCurrentTickType(this.position, params.emphasizeFirstBeat);
        const gap = params.gaps.includes(beat);
        const tick: Tick = {
          tickType,
          beatInBar: this.position.beatInBar,
          subdivisionIndex: this.position.subdivisionIndex,
          isGap: gap,
          isFirstBeatOfBar: this.position.beatInBar === 0,
        };
        startedTicks.push(tick);

        if (!tick.isGap) {
          const beatSize = calculateBeatSize(params.tempo);
          const nextLimit = calculateFramesUntilNextTick(
            this.position,
            0,
            beatSize,
            params.subdivisions,
          );
          const sample = this.lookupSample(tickType, params.sound, soundLookup);
          const toPlay = Math.min(sample.length, Math.max(0, nextLimit));
          if (toPlay > 0) {
            this.isInTickSound = true;
            this.tickSoundOffset = 0;
            this.tickSoundEnd = toPlay;
          }
        }
        continue;
      }

      // 3. Write currently active tick sound slice if any
      if (this.isInTickSound) {
        const curType = getCurrentTickType(this.position, params.emphasizeFirstBeat);
        const activeSound = this.lookupSample(curType, params.sound, soundLookup);
        const remainingInSample = Math.max(0, this.tickSoundEnd - this.tickSoundOffset);
        const n = Math.min(remainingInSample, framesToFill);
        if (n > 0 && this.tickSoundOffset < activeSound.length) {
          const available = Math.min(n, activeSound.length - this.tickSoundOffset);
          for (let i = 0; i < available; i++) {
            output[outOffset + i] = activeSound[this.tickSoundOffset + i];
          }
          this.tickSoundOffset += n;
          this.framesWrittenInPeriod += n;
          outOffset += n;
          framesToFill -= n;
          this.totalFramesRendered += n;
        }
        if (this.tickSoundOffset >= this.tickSoundEnd || n === 0) {
          this.isInTickSound = false;
          this.tickSoundOffset = 0;
          this.tickSoundEnd = 0;
        }
        continue;
      }

      // 4. Period boundary: advance to next tick position and start next tick
      const beatSize = calculateBeatSize(params.tempo);
      const framesUntilNextTick = calculateFramesUntilNextTick(
        this.position,
        this.framesWrittenInPeriod,
        beatSize,
        params.subdivisions,
      );

      if (this.framesWrittenInPeriod >= framesUntilNextTick) {
        const nextPos = getNextTickPosition(
          this.position,
          this.framesWrittenInPeriod,
          params.beats,
          beatSize,
          params.subdivisions,
        );
        this.position = nextPos;
        this.framesWrittenInPeriod = 0;

        const beat = getCurrentBeat(this.position);
        const tickType = getCurrentTickType(this.position, params.emphasizeFirstBeat);
        const gap = params.gaps.includes(beat);
        const tick: Tick = {
          tickType,
          beatInBar: this.position.beatInBar,
          subdivisionIndex: this.position.subdivisionIndex,
          isGap: gap,
          isFirstBeatOfBar: this.position.beatInBar === 0,
        };
        startedTicks.push(tick);

        if (!tick.isGap) {
          const nextLimit = calculateFramesUntilNextTick(
            this.position,
            0,
            beatSize,
            params.subdivisions,
          );
          const sample = this.lookupSample(tickType, params.sound, soundLookup);
          const toPlay = Math.min(sample.length, Math.max(0, nextLimit));
          if (toPlay > 0) {
            this.isInTickSound = true;
            this.tickSoundOffset = 0;
            this.tickSoundEnd = toPlay;
          }
        }
        continue;
      }

      // 5. Pad remainder with silence up to next tick boundary
      const silenceFrames = Math.min(framesUntilNextTick - this.framesWrittenInPeriod, framesToFill);
      if (silenceFrames > 0) {
        this.framesWrittenInPeriod += silenceFrames;
        outOffset += silenceFrames;
        framesToFill -= silenceFrames;
        this.totalFramesRendered += silenceFrames;
      }
    }

    if (framesToFill > 0) {
      this.totalFramesRendered += framesToFill;
    }

    return { samples: output, ticks: startedTicks };
  }

  /** Renders stereo channels by mirroring mono PCM to both left and right buffers. */
  renderStereo(
    frameCount: number,
    params: MetronomeRenderParameters,
    soundLookup: SoundSampleLookup,
  ): { left: Float32Array; right: Float32Array; ticks: Tick[] } {
    const res = this.renderMono(frameCount, params, soundLookup);
    return { left: res.samples, right: new Float32Array(res.samples), ticks: res.ticks };
  }

  /** Renders an entire playback lifetime up to `totalFrames` with live settings changes every `chunkSize` frames. */
  renderChunked(
    totalFrames: number,
    chunkSize: number,
    soundLookup: SoundSampleLookup,
    settingsAtFrame: (renderedSoFar: number) => MetronomeRenderParameters,
  ): { samples: Float32Array; ticks: RecordedTick[] } {
    this.reset();
    const allSamples = new Float32Array(totalFrames);
    const recordedTicks: RecordedTick[] = [];
    let rendered = 0;

    while (rendered < totalFrames) {
      const params = settingsAtFrame(rendered);
      const n = Math.min(chunkSize, totalFrames - rendered);
      const startFrame = this.totalFramesRendered;
      const chunk = this.renderMono(n, params, soundLookup);
      allSamples.set(chunk.samples, rendered);
      for (const t of chunk.ticks) {
        recordedTicks.push({ frame: startFrame, tick: t });
      }
      rendered += n;
    }

    return { samples: allSamples, ticks: recordedTicks };
  }
}
