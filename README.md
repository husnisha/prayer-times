# Awwab for iPhone

The prayer times page (`www/index.html`, version 3.9.1) wrapped as an iPhone app with Capacitor 8, with Home Screen and Lock Screen widgets.

- `www/` the page. It is the same page as the web version; `native-mobile.js` inside it adds what only the app can do: adhan notifications while the app is closed (with the opening of the adhan as their sound), haptic taps and the system share sheet.
- `ios/App/project.yml` describes the Xcode project; the workflows generate it with XcodeGen. `ios/App/App` is the app, `ios/App/AwwabWidget` the widgets (iOS 17 and later), `ios/App/Shared` the code both use.
- `tools/render/` draws the widgets to PNG files on the build machine, so their look can be checked without an iPhone.
- `resources/` the icon, the launch image and the two notification sounds.
- `.github/workflows/ios.yml` builds an unsigned `.ipa` on every push and publishes it as a release, for trying the app with Sideloadly or AltStore.
- `.github/workflows/appstore.yml` signs the app for the App Store and uploads it to App Store Connect. It starts when the number in `appstore-build.txt` is changed and committed, and needs the four repository secrets named at the top of that file.

Rights: the Quran font (KFGQPC Hafs) may not be sold or modified, so the app must stay free. The adhan recordings need the permission of their owners before the app is offered to the public.
