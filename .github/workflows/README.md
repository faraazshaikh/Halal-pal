# Workflows

Halal Pal has one workflow, `halal-debug-apk.yml`. It tests, builds, signs and publishes the app. How that works is in [docs/RELEASING.md](../../docs/RELEASING.md).

Do not rename the file: the app's build number comes from its run count.

The workflows of the original Open Food Facts project were removed from this branch. They published to Open Food Facts' own store accounts or looked after its issues and translations, and some ran outside tools on every push.
