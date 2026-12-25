# Halal Pal

A personal halal food scanner for Android. Scan a barcode and see **No haram found**, **Haram** (with the reason) or **Mushbooh** (doubtful, with the reason) first, with product details below.

Verdicts come from a keyword-based ingredient checker (`halal_rules.dart`, `halal_checker.dart`). It reads English lists, and lists in other languages when Open Food Facts recognised every ingredient; anything else is shown as "Can't read this list", never as fine. It is a helper, not a religious ruling: check the pack yourself when in doubt.

## Build and release

The app code lives in `packages/smooth_app` (Flutter, version in `flutter-version.txt`). GitHub Actions builds and tests every push to `halalpal-rebrand` (released) and `halalpal-next` (tried first): all tests, the code analysis, and a real run on an Android emulator that compares the verdicts on the screen with the expected ones. Nothing is published unless everything passed.

- [How Halal Pal is released](docs/RELEASING.md)
- [What it takes from the original project](docs/UPSTREAM.md)
- [The workflow that receives crash reports and usage counts](n8n/README.md)

## Credits and licences

- Product data: [Open Food Facts](https://world.openfoodfacts.org/legal) contributors, shared under the [ODbL licence](https://opendatacommons.org/licenses/odbl/1-0/).
- The app is a fork of the Open Food Facts [smooth-app](https://github.com/openfoodfacts/smooth-app), released under the Apache-2.0 licence (see `LICENSE`).
- Halal Pal is an independent project and is not affiliated with or endorsed by Open Food Facts.
- Crash reports (on by default) and anonymous usage counts (off by default) go to Halal Pal's own server. Both have a switch in Settings, and neither holds a name, account, location or barcode. See the [privacy section](https://halalpal.intellisenselabs.com/#privacy).
