// SPDX-License-Identifier: GPL-3.0-only
// app.ts - Complete responsive Metronome PWA UI

import '../styles.css';
import {
  BEATS_MAX,
  BEATS_MIN,
  SOUND_OPTIONS,
  SUBDIVISIONS_MAX,
  SUBDIVISIONS_MIN,
  SoundId,
  TEMPO_MAX,
  TEMPO_MIN,
  tempoMarkingLabel,
} from '../core/models';
import { MetronomeViewModel, ThemeMode } from '../core/metronomeEngine';
import { WebAudioAdapter } from '../core/webAudioAdapter';
import { LicenseRepository } from '../core/licenseRepository';
import { buildBeatDots, TEMPO_STEPPERS } from '../core/beatVisualizer';
import {
  QUICK_TEMPO_PRESETS,
  mapKeyToAction,
  renderMetronomeLoopToWav,
  summarizeTempo,
} from '../core/tempoPresets';

function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  attrs: Record<string, string> = {},
  text?: string,
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k === 'class') node.className = v;
    else node.setAttribute(k, v);
  }
  if (text !== undefined) node.textContent = text;
  return node;
}

let licenseRepo: LicenseRepository | null = null;

async function ensureLicenses(): Promise<LicenseRepository> {
  if (licenseRepo) return licenseRepo;
  try {
    const res = await fetch('./licenses.json');
    const json = (await res.json()) as Record<string, string>;
    licenseRepo = new LicenseRepository(json);
  } catch {
    licenseRepo = new LicenseRepository({});
  }
  return licenseRepo;
}

function applyTheme(theme: ThemeMode): void {
  const root = document.documentElement;
  if (theme === 'dark') {
    root.setAttribute('data-theme', 'dark');
  } else if (theme === 'light') {
    root.setAttribute('data-theme', 'light');
  } else {
    const prefersDark =
      typeof window !== 'undefined' &&
      window.matchMedia &&
      window.matchMedia('(prefers-color-scheme: dark)').matches;
    root.setAttribute('data-theme', prefersDark ? 'dark' : 'light');
  }
}

function openModal(
  title: string,
  closeLabel: string,
  buildBody: (body: HTMLElement, close: () => void) => void,
): void {
  const backdrop = el('div', { class: 'modal-backdrop', role: 'dialog', 'aria-modal': 'true' });
  const card = el('div', { class: 'modal-card' });
  const header = el('div', { class: 'modal-header' });
  header.appendChild(el('h2', {}, title));
  const closeBtn = el('button', { class: 'btn', 'data-testid': 'modal-close' }, closeLabel);
  const close = (): void => backdrop.remove();
  closeBtn.addEventListener('click', close);
  header.appendChild(closeBtn);
  const body = el('div', { class: 'modal-body' });
  buildBody(body, close);
  card.append(header, body);
  backdrop.appendChild(card);
  backdrop.addEventListener('click', (e) => {
    if (e.target === backdrop) close();
  });
  document.body.appendChild(backdrop);
}

function createApp(root: HTMLElement): void {
  let audio: WebAudioAdapter | null = null;
  let lastActiveBeat = 0;

  const vm = new MetronomeViewModel(window.localStorage, undefined, (tick) => {
    lastActiveBeat = tick.beatInBar;
    if (tick.isGap) return;
    // Highlight active beat dot briefly when playing
    const dot = document.querySelector(`[data-testid="beat-dot-${tick.beatInBar}"]`);
    if (dot) {
      dot.classList.add('active');
      window.setTimeout(() => dot.classList.remove('active'), 140);
    }
  });

  audio = new WebAudioAdapter((ev) => {
    if (!ev.isGap) {
      vm.dispatchTick({
        tickType: ev.tickType,
        beatInBar: ev.beatInBar,
        subdivisionIndex: 0,
        isGap: ev.isGap,
        isFirstBeatOfBar: ev.beatInBar === 0,
      });
    }
  });
  vm.attachAudio(audio);

  const render = (): void => {
    applyTheme(vm.prefs.theme);
    root.innerHTML = '';

    // Top bar
    const bar = el('header', { class: 'app-bar' });
    bar.appendChild(el('h1', {}, 'Metronome'));
    const actions = el('div', { class: 'app-bar-actions' });

    const startBtn = el(
      'button',
      {
        class: `btn pill ${vm.playing ? 'active' : 'primary'}`,
        'data-testid': 'btn-start-stop',
      },
      vm.playing ? 'Stop' : 'Start',
    );
    startBtn.addEventListener('click', () => {
      if (vm.playing) {
        vm.stop();
        render();
      } else {
        void vm.start().then(() => render());
        render();
      }
    });
    actions.appendChild(startBtn);

    const settingsBtn = el(
      'button',
      { class: 'icon-btn', 'data-testid': 'btn-settings', 'aria-label': 'Settings', title: 'Settings' },
      '⚙',
    );
    settingsBtn.addEventListener('click', () => openSettingsModal(vm, render));
    actions.appendChild(settingsBtn);
    bar.appendChild(actions);
    root.appendChild(bar);

    // Tempo card
    const tempoCard = el('section', { class: 'tempo-card' });
    tempoCard.appendChild(el('div', { class: 'marking', 'data-testid': 'tempo-marking' }, tempoMarkingLabel(vm.marking)));
    tempoCard.appendChild(el('div', { class: 'tempo-display', 'data-testid': 'tempo-display' }, String(vm.prefs.tempo)));

    const controls = el('div', { class: 'tempo-controls' });
    const down10 = TEMPO_STEPPERS[0];
    const down1 = TEMPO_STEPPERS[1];
    const up1 = TEMPO_STEPPERS[2];
    const up10 = TEMPO_STEPPERS[3];
    const minusBtn = el('button', { class: 'btn', 'data-testid': 'btn-step-down', title: down10.title }, down10.label);
    minusBtn.addEventListener('click', () => {
      vm.changeTempo(down10.delta);
      render();
    });
    const minus1Btn = el('button', { class: 'btn', 'data-testid': 'btn-step-down-1' }, down1.label);
    minus1Btn.addEventListener('click', () => {
      vm.changeTempo(down1.delta);
      render();
    });
    const tapBtn = el('button', { class: 'btn primary', 'data-testid': 'btn-tap-tempo' }, 'Tap Tempo');
    tapBtn.addEventListener('click', () => {
      vm.tapTempo();
      render();
    });
    const plus1Btn = el('button', { class: 'btn', 'data-testid': 'btn-step-up-1' }, up1.label);
    plus1Btn.addEventListener('click', () => {
      vm.changeTempo(up1.delta);
      render();
    });
    const plusBtn = el('button', { class: 'btn', 'data-testid': 'btn-step-up', title: up10.title }, up10.label);
    plusBtn.addEventListener('click', () => {
      vm.changeTempo(up10.delta);
      render();
    });
    controls.append(minusBtn, minus1Btn, tapBtn, plus1Btn, plusBtn);
    tempoCard.appendChild(controls);

    const sliderRow = el('div', { class: 'tempo-slider-row' });
    sliderRow.appendChild(el('span', { style: 'font-size:12px;color:var(--muted);' }, String(TEMPO_MIN)));
    const slider = el('input', {
      type: 'range',
      min: String(TEMPO_MIN),
      max: String(TEMPO_MAX),
      value: String(vm.prefs.tempo),
      'data-testid': 'tempo-slider',
      'aria-label': 'Tempo BPM',
    }) as HTMLInputElement;
    slider.addEventListener('input', () => {
      vm.setTempo(Number(slider.value));
      const disp = root.querySelector('[data-testid="tempo-display"]');
      if (disp) disp.textContent = String(vm.prefs.tempo);
      const mark = root.querySelector('[data-testid="tempo-marking"]');
      if (mark) mark.textContent = tempoMarkingLabel(vm.marking);
    });
    sliderRow.appendChild(slider);
    sliderRow.appendChild(el('span', { style: 'font-size:12px;color:var(--muted);' }, String(TEMPO_MAX)));
    tempoCard.appendChild(sliderRow);
    // Quick tempo presets strip
    const presetsRow = el('div', { class: 'segmented', 'data-testid': 'tempo-presets' });
    for (const preset of QUICK_TEMPO_PRESETS) {
      const pBtn = el(
        'button',
        {
          class: `btn${vm.prefs.tempo === preset.bpm ? ' active' : ''}`,
          'data-testid': `preset-${preset.bpm}`,
          title: preset.description,
        },
        preset.label,
      );
      pBtn.addEventListener('click', () => {
        vm.setTempo(preset.bpm);
        render();
      });
      presetsRow.appendChild(pBtn);
    }
    tempoCard.appendChild(presetsRow);

    const tempoSummary = summarizeTempo(vm.prefs.tempo, vm.prefs.beats, vm.prefs.subdivisions);
    tempoCard.appendChild(
      el(
        'div',
        { style: 'font-size:12px;color:var(--muted);', 'data-testid': 'tempo-summary' },
        `${Math.round(tempoSummary.beatDurationMs)} ms/beat · ${tempoSummary.barDurationSeconds.toFixed(2)} s/bar`,
      ),
    );

    root.appendChild(tempoCard);

    // Beat dots visualization
    const beatsCard = el('section', { class: 'beats-card', 'data-testid': 'beats-card' });
    const dots = buildBeatDots(vm.prefs.beats, vm.prefs.gaps, lastActiveBeat, vm.prefs.emphasizeFirstBeat);
    for (const dotModel of dots) {
      const cls = `beat-dot${dotModel.isGap ? ' gap' : ''}${dotModel.isActive ? ' active' : ''}`;
      const dot = el(
        'button',
        {
          class: cls,
          'data-testid': `beat-dot-${dotModel.index}`,
          title: 'Toggle silent gap',
          'aria-label': dotModel.ariaLabel,
        },
        String(dotModel.beatNumber),
      );
      dot.addEventListener('click', () => {
        vm.toggleGapAt(dotModel.beatNumber);
        render();
      });
      beatsCard.appendChild(dot);
    }
    root.appendChild(beatsCard);

    // Control panels
    const grid = el('section', { class: 'panel-grid' });

    // Beats panel (1..8)
    const beatsPanel = el('div', { class: 'panel' });
    beatsPanel.appendChild(el('label', {}, `Beats per bar: ${vm.prefs.beats}`));
    const beatsSeg = el('div', { class: 'segmented' });
    for (let b = BEATS_MIN; b <= BEATS_MAX; b++) {
      const btn = el(
        'button',
        { class: `btn${vm.prefs.beats === b ? ' active' : ''}`, 'data-testid': `beats-opt-${b}` },
        String(b),
      );
      btn.addEventListener('click', () => {
        vm.setBeats(b);
        render();
      });
      beatsSeg.appendChild(btn);
    }
    beatsPanel.appendChild(beatsSeg);
    grid.appendChild(beatsPanel);

    // Subdivisions panel (1..4)
    const subPanel = el('div', { class: 'panel' });
    subPanel.appendChild(el('label', {}, `Subdivisions: ${vm.prefs.subdivisions}`));
    const subSeg = el('div', { class: 'segmented' });
    for (let s = SUBDIVISIONS_MIN; s <= SUBDIVISIONS_MAX; s++) {
      const btn = el(
        'button',
        { class: `btn${vm.prefs.subdivisions === s ? ' active' : ''}`, 'data-testid': `sub-opt-${s}` },
        String(s),
      );
      btn.addEventListener('click', () => {
        vm.setSubdivisions(s);
        render();
      });
      subSeg.appendChild(btn);
    }
    subPanel.appendChild(subSeg);
    grid.appendChild(subPanel);

    // Sound panel
    const soundPanel = el('div', { class: 'panel' });
    soundPanel.appendChild(el('label', {}, `Sound: ${SOUND_OPTIONS.find((s) => s.id === vm.prefs.sound)?.label ?? ''}`));
    const soundSeg = el('div', { class: 'segmented' });
    for (const opt of SOUND_OPTIONS) {
      const btn = el(
        'button',
        { class: `btn${vm.prefs.sound === opt.id ? ' active' : ''}`, 'data-testid': `sound-opt-${opt.id}` },
        opt.label,
      );
      btn.addEventListener('click', () => {
        vm.setSound(opt.id);
        render();
      });
      soundSeg.appendChild(btn);
    }
    soundPanel.appendChild(soundSeg);
    grid.appendChild(soundPanel);

    root.appendChild(grid);
  };

  render();

  window.addEventListener('keydown', (ev) => {
    if (document.querySelector('.modal-backdrop')) return;
    const action = mapKeyToAction(ev.key);
    if (!action) return;
    if (action === 'toggle_play') {
      ev.preventDefault();
      if (vm.playing) {
        vm.stop();
        render();
      } else {
        void vm.start().then(() => render());
        render();
      }
    } else if (action === 'tap_tempo') {
      vm.tapTempo();
      render();
    } else if (action === 'tempo_up') {
      vm.changeTempo(1);
      render();
    } else if (action === 'tempo_down') {
      vm.changeTempo(-1);
      render();
    } else if (action === 'tempo_up_10') {
      vm.changeTempo(10);
      render();
    } else if (action === 'tempo_down_10') {
      vm.changeTempo(-10);
      render();
    } else if (action === 'beats_inc') {
      vm.setBeats(Math.min(BEATS_MAX, vm.prefs.beats + 1));
      render();
    } else if (action === 'beats_dec') {
      vm.setBeats(Math.max(BEATS_MIN, vm.prefs.beats - 1));
      render();
    } else if (action === 'subdivisions_inc') {
      vm.setSubdivisions(Math.min(SUBDIVISIONS_MAX, vm.prefs.subdivisions + 1));
      render();
    } else if (action === 'subdivisions_dec') {
      vm.setSubdivisions(Math.max(SUBDIVISIONS_MIN, vm.prefs.subdivisions - 1));
      render();
    } else if (action === 'theme_cycle') {
      const order: ThemeMode[] = ['follow_system', 'light', 'dark'];
      const next = order[(order.indexOf(vm.prefs.theme) + 1) % order.length];
      vm.setTheme(next);
      render();
    }
  });
}

function openSettingsModal(vm: MetronomeViewModel, render: () => void): void {
  openModal('Settings', 'Done', (body) => {
    const emphRow = el('label', { class: 'setting-row' });
    emphRow.appendChild(el('span', {}, 'Emphasize first beat'));
    const emphCheck = el('input', { type: 'checkbox', 'data-testid': 'setting-emphasize' }) as HTMLInputElement;
    emphCheck.checked = vm.prefs.emphasizeFirstBeat;
    emphCheck.addEventListener('change', () => {
      vm.setEmphasizeFirstBeat(emphCheck.checked);
      render();
    });
    emphRow.appendChild(emphCheck);
    body.appendChild(emphRow);

    const soundRow = el('label', { class: 'setting-row' });
    soundRow.appendChild(el('span', {}, 'Sound'));
    const soundSel = el('select', { 'data-testid': 'setting-sound' }) as HTMLSelectElement;
    for (const opt of SOUND_OPTIONS) {
      const o = el('option', { value: opt.id }, opt.label) as HTMLOptionElement;
      if (opt.id === vm.prefs.sound) o.selected = true;
      soundSel.appendChild(o);
    }
    soundSel.addEventListener('change', () => {
      vm.setSound(soundSel.value as SoundId);
      render();
    });
    soundRow.appendChild(soundSel);
    body.appendChild(soundRow);

    const themeRow = el('label', { class: 'setting-row' });
    themeRow.appendChild(el('span', {}, 'Theme'));
    const themeSel = el('select', { 'data-testid': 'setting-theme' }) as HTMLSelectElement;
    for (const [val, label] of [
      ['follow_system', 'Follow system'],
      ['light', 'Light'],
      ['dark', 'Dark'],
    ]) {
      const o = el('option', { value: val }, label) as HTMLOptionElement;
      if (val === vm.prefs.theme) o.selected = true;
      themeSel.appendChild(o);
    }
    themeSel.addEventListener('change', () => {
      vm.setTheme(themeSel.value as ThemeMode);
      render();
    });
    themeRow.appendChild(themeSel);
    body.appendChild(themeRow);

    const licRow = el('label', { class: 'setting-row' });
    licRow.appendChild(el('span', {}, 'Licenses & About'));
    const licBtn = el('button', { class: 'btn', 'data-testid': 'btn-licenses' }, 'View');
    licBtn.addEventListener('click', () => openLicensesModal());
    licRow.appendChild(licBtn);
    body.appendChild(licRow);

    const exportRow = el('label', { class: 'setting-row' });
    exportRow.appendChild(el('span', {}, 'Export 4-bar practice WAV'));
    const exportBtn = el('button', { class: 'btn', 'data-testid': 'btn-export-wav' }, 'Download');
    exportBtn.addEventListener('click', () => {
      const wav = renderMetronomeLoopToWav({
        bpm: vm.prefs.tempo,
        beats: vm.prefs.beats,
        subdivisions: vm.prefs.subdivisions,
        gaps: vm.prefs.gaps,
        bars: 4,
        emphasizeFirstBeat: vm.prefs.emphasizeFirstBeat,
        sound: vm.prefs.sound,
      });
      const blob = new Blob([wav], { type: 'audio/wav' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `metronome-${vm.prefs.tempo}bpm-${vm.prefs.beats}4.wav`;
      document.body.appendChild(a);
      a.click();
      a.remove();
      window.setTimeout(() => URL.revokeObjectURL(url), 1000);
    });
    exportRow.appendChild(exportBtn);
    body.appendChild(exportRow);
  });
}

function openLicensesModal(): void {
  openModal('Licenses', 'Close', (body) => {
    const loading = el('p', {}, 'Loading licenses...');
    body.appendChild(loading);
    void ensureLicenses().then((repo) => {
      loading.remove();
      const appTitle = el('strong', {}, 'Metronome (GNU GPLv3)');
      const appPre = el('pre', { class: 'license-pre', 'data-testid': 'gpl-license' }, repo.getAppLicenseContent());
      body.append(appTitle, appPre);

      const libNames = repo.getThirdPartyLibraryNames();
      const libSection = el('div', { class: 'panel' });
      libSection.appendChild(el('strong', {}, `Third-party libraries (${libNames.length})`));
      const libSelect = el('select', { 'data-testid': 'third-party-select' });
      for (const name of libNames) {
        libSelect.appendChild(el('option', { value: name }, name));
      }
      const libPre = el('pre', { class: 'license-pre', 'data-testid': 'third-party-license' }, '');
      const updateLib = (): void => {
        libPre.textContent = repo.getThirdPartyLicenseContent(libSelect.value);
      };
      libSelect.addEventListener('change', updateLib);
      if (libNames.length > 0) updateLib();
      libSection.append(libSelect, libPre);
      body.appendChild(libSection);
    });
  });
}

const mount = document.getElementById('app');
if (mount) createApp(mount);

if ('serviceWorker' in navigator) {
  window.addEventListener('load', () => {
    void navigator.serviceWorker.register('./sw.js').catch(() => {});
  });
}
