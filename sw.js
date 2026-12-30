// Keeps the page on the phone so it opens without a connection after the first visit.
// Only this site's own files are handled; recitations, radio and weather always come from the network.
var CACHE = 'prayer-times-4.4.1';
var FILES = ['./', 'manifest.webmanifest', 'icon-192.png', 'icon-512.png', 'icon-mask-512.png', 'apple-touch-icon.png'];

self.addEventListener('install', function (e) {
  e.waitUntil(caches.open(CACHE).then(function (c) { return c.addAll(FILES); }).then(function () { return self.skipWaiting(); }));
});
self.addEventListener('activate', function (e) {
  e.waitUntil(caches.keys().then(function (keys) {
    return Promise.all(keys.filter(function (k) { return k !== CACHE; }).map(function (k) { return caches.delete(k); }));
  }).then(function () { return self.clients.claim(); }));
});
function timeout(ms) { return new Promise(function (resolve) { setTimeout(function () { resolve(null); }, ms); }); }
self.addEventListener('fetch', function (e) {
  var req = e.request;
  if (req.method !== 'GET') { return; }
  var url = new URL(req.url);
  if (url.origin !== self.location.origin) { return; }
  if (req.mode === 'navigate') {
    // The page: ask the server first so an update shows on the next opening (an unchanged page costs
    // only a short check), and fall back to the saved copy when offline or the network is slow.
    e.respondWith(caches.open(CACHE).then(function (cache) {
      var fresh = fetch('./', { cache: 'no-cache' }).then(function (res) {
        if (res && res.ok) { cache.put('./', res.clone()); return res; }
        return null;
      })['catch'](function () { return null; });
      e.waitUntil(fresh);
      return cache.match('./').then(function (hit) {
        if (!hit) { return fresh.then(function (res) { return res || Response.error(); }); }
        return Promise.race([fresh, timeout(3500)]).then(function (res) { return res || hit; });
      });
    }));
    return;
  }
  // Icons and the manifest: saved copy first, refreshed behind it.
  e.respondWith(caches.open(CACHE).then(function (cache) {
    return cache.match(req, { ignoreSearch: true }).then(function (hit) {
      var fresh = fetch(req).then(function (res) {
        if (res && res.ok) { cache.put(req, res.clone()); }
        return res;
      });
      if (hit) {
        e.waitUntil(fresh['catch'](function () { /* offline: the saved copy is enough */ }));
        return hit;
      }
      return fresh;
    });
  }));
});
