// SPDX-License-Identifier: GPL-3.0-only
// appViewModel.ts - App-level night mode & debounced settings persistence ported from MetronomeCore/ViewModels/AppViewModel.swift

import { MetronomePreferences, SettingsRepository, ThemeMode } from './metronomeEngine';

export interface TimerLike {
  set(cb: () => void, ms: number): number;
  clear(id: number): void;
}

export class AppViewModel {
  static readonly settingsDebounceIntervalMs = 1000;

  theme: ThemeMode;
  private readonly settingsRepo: SettingsRepository;
  private readonly timers: TimerLike;
  private readonly debounceMs: number;
  private pendingTimerId: number | null = null;
  private pendingPrefs: MetronomePreferences | null = null;

  constructor(
    settingsRepo: SettingsRepository,
    timers?: TimerLike,
    debounceMs = AppViewModel.settingsDebounceIntervalMs,
  ) {
    this.settingsRepo = settingsRepo;
    this.theme = settingsRepo.load().theme;
    this.debounceMs = debounceMs;
    this.timers = timers ?? {
      set: (cb, ms) => window.setTimeout(cb, ms),
      clear: (id) => window.clearTimeout(id),
    };
  }

  setTheme(theme: ThemeMode): void {
    if (theme === this.theme) return;
    this.theme = theme;
    const prefs = this.settingsRepo.load();
    this.pendingPrefs = { ...prefs, theme };
    if (this.pendingTimerId !== null) {
      this.timers.clear(this.pendingTimerId);
    }
    this.pendingTimerId = this.timers.set(() => {
      if (this.pendingPrefs) {
        this.settingsRepo.save(this.pendingPrefs);
        this.pendingPrefs = null;
      }
      this.pendingTimerId = null;
    }, this.debounceMs);
  }

  flushPendingWrites(): void {
    if (this.pendingTimerId !== null) {
      this.timers.clear(this.pendingTimerId);
      this.pendingTimerId = null;
    }
    if (this.pendingPrefs) {
      this.settingsRepo.save(this.pendingPrefs);
      this.pendingPrefs = null;
    } else {
      const prefs = this.settingsRepo.load();
      this.settingsRepo.save({ ...prefs, theme: this.theme });
    }
  }
}
