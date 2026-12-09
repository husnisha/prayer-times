# Prayer Times for iPhone

The prayer times page from the `gh-pages` branch, wrapped as an iPhone app with Capacitor.

- `www/` holds the page itself (one HTML file).
- `resources/` holds the app icon and the launch image.
- `.github/workflows/ios.yml` builds the app on a Mac runner and publishes `PrayerTimes.ipa`
  under the release tagged `ios-latest`.

The build is not signed. Install it with Sideloadly or AltStore, which sign it with your own Apple ID.
With a free Apple ID the app must be re-installed every 7 days.

Inside the app the page also schedules a notification for each adhan over the coming twelve days,
so the call arrives while the app is closed. Opening the app renews the schedule.
