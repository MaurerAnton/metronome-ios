// SPDX-License-Identifier: GPL-3.0-only
import { expect, test } from '@playwright/test';

test('controls tempo, beats, subdivisions, gaps, sound, and persists settings', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByTestId('tempo-display')).toHaveText('80');
  await expect(page.getByTestId('tempo-marking')).toHaveText('Andante');

  // Increase tempo +10 twice -> 100 BPM, then +1 -> 101
  await page.getByTestId('btn-step-up').click();
  await page.getByTestId('btn-step-up').click();
  await expect(page.getByTestId('tempo-display')).toHaveText('100');
  await expect(page.getByTestId('tempo-marking')).toHaveText('Andante');

  // Tap tempo at 120 BPM using mocked clock? Simpler: adjust via buttons up to 120
  await page.getByTestId('btn-step-up').click();
  await page.getByTestId('btn-step-up').click();
  await expect(page.getByTestId('tempo-display')).toHaveText('120');
  await expect(page.getByTestId('tempo-marking')).toHaveText('Allegro');

  // Adjust beats to 6 and subdivisions to 2
  await page.getByTestId('beats-opt-6').click();
  await page.getByTestId('sub-opt-2').click();
  await expect(page.getByTestId('beats-card').locator('.beat-dot')).toHaveCount(6);
  await expect(page.getByTestId('sub-opt-2')).toHaveClass(/active/);

  // Toggle silent gap on beat 2
  await page.getByTestId('beat-dot-1').click();
  await expect(page.getByTestId('beat-dot-1')).toHaveClass(/gap/);

  // Switch sound bank to Pluck and start/stop playback
  await page.getByTestId('sound-opt-pluck').click();
  await expect(page.getByTestId('sound-opt-pluck')).toHaveClass(/active/);
  await page.getByTestId('btn-start-stop').click();
  await expect(page.getByTestId('btn-start-stop')).toHaveText('Stop');
  await page.getByTestId('btn-start-stop').click();
  await expect(page.getByTestId('btn-start-stop')).toHaveText('Start');

  // Open Settings -> Dark theme + Licenses modal
  await page.getByTestId('btn-settings').click();
  await page.getByTestId('setting-theme').selectOption('dark');
  await page.getByTestId('btn-licenses').click();
  await expect(page.getByTestId('gpl-license')).toContainText('GNU GENERAL PUBLIC LICENSE');
  await page.getByTestId('modal-close').last().click();
  await page.getByTestId('modal-close').first().click();

  // Verify settings persisted after reload
  await page.reload();
  await expect(page.getByTestId('tempo-display')).toHaveText('120');
  await expect(page.getByTestId('beats-card').locator('.beat-dot')).toHaveCount(6);
  const theme = await page.evaluate(() => document.documentElement.getAttribute('data-theme'));
  expect(theme).toBe('dark');

  const manifestHref = await page.locator('link[rel="manifest"]').getAttribute('href');
  expect(manifestHref).toContain('manifest');
});
