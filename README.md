# Awwab for Android

The prayer times page (`www/index.html`, version 4.4) wrapped as an Android app with Capacitor 8 (Android 7 and later), with two Home Screen widgets.

- `www/` the page, the same as the web version. `native-mobile.js` inside it adds what only the app can do: the whole adhan as a notification while the app is closed, reminders for a month ahead, the share sheet, and recitation with the screen off.
- `android/app/src/main/java/com/husnisha/awwab` the app's own code: the bridge to the page, the widgets, the service that keeps a recitation playing, and saving a file to the phone.
- `.github/workflows/android.yml` builds an unsigned `.apk` and `.aab` on every push, then runs a test build on two emulators (`tools/look.py`) and keeps its pictures and report.

The builds are not signed. The key that signs the app for Google Play must stay with its owner and never be committed here.

Rights: the Quran font (KFGQPC Hafs) may not be sold or modified, so the app must stay free. The adhan recordings need the permission of their owners before the app is offered to the public.
