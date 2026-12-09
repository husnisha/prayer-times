// Keeps the page on the phone so it opens without a connection after the first visit.
// Only this site's own files are handled; recitations, radio and weather always come from the network.
var CACHE = 'prayer-times-1.4';
var FILES = ['./', 'manifest.webmanifest', 'icon-192.png', 'icon-512.png', 'icon-mask-512.png', 'apple-touch-icon.png'];

self.addEventListener('install', function (e) {
  e.waitUntil(caches.open(CACHE).then(function (c) { return c.addAll(FILES); }).then(function () { return self.skipWaiting(); }));
});
self.addEventListener('activate', function (e) {
  e.waitUntil(caches.keys().then(function (keys) {
    return Promise.all(keys.filter(function (k) { return k !== CACHE; }).map(function (k) { return caches.delete(k); }));
  }).then(function () { return self.clients.claim(); }));
});
self.addEventListener('fetch', function (e) {
  var req = e.request;
  if (req.method !== 'GET') { return; }
  var url = new URL(req.url);
  if (url.origin !== self.location.origin) { return; }
  var page = req.mode === 'navigate';
  e.respondWith(caches.open(CACHE).then(function (cache) {
    return cache.match(page ? './' : req, { ignoreSearch: true }).then(function (hit) {
      // Saved copy first; a fresh one is fetched behind it and used on the next opening.
      var fresh = fetch(page ? './' : req).then(function (res) {
        if (res && res.ok) { cache.put(page ? './' : req, res.clone()); }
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
