// SPDX-License-Identifier: GPL-3.0-only
const CACHE_NAME = 'metronome-web-v1';
const PRECACHE_URLS = [
  './',
  './index.html',
  './manifest.webmanifest',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './licenses.json',
  './sounds/square_wave_strong.wav',
  './sounds/square_wave_weak.wav',
  './sounds/square_wave_sub.wav',
  './sounds/sine_wave_strong.wav',
  './sounds/sine_wave_weak.wav',
  './sounds/sine_wave_sub.wav',
  './sounds/risset_drum_strong.wav',
  './sounds/risset_drum_weak.wav',
  './sounds/risset_drum_sub.wav',
  './sounds/pluck_strong.wav',
  './sounds/pluck_weak.wav',
  './sounds/pluck_sub.wav',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(PRECACHE_URLS)).then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  event.respondWith(
    caches.match(req).then((cached) => {
      if (cached) return cached;
      return fetch(req)
        .then((response) => {
          if (response && response.status === 200 && response.type === 'basic') {
            const clone = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(req, clone));
          }
          return response;
        })
        .catch(() => caches.match('./index.html'));
    }),
  );
});
