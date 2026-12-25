# How Halal Pal is released

## To release

1. Raise `version:` in `packages/smooth_app/pubspec.yaml`, for example from 1.3.0 to 1.3.1.
2. Put the same version on the download page, in `site/index.html`.
3. Push to `halalpal-rebrand`.
4. When the run is green, copy `site/index.html` to the server.

Try bigger changes on the branch `halalpal-next` first. It is tested in the same way, but never signed or published.

## What happens on a push

| Job | What it does | Access |
|---|---|---|
| plan | Reads the version. A new version number on `halalpal-rebrand` is a release, anything else is only tested. Also asks the crash report server whether it is there. | Read |
| analysis | Formatting, code analysis, and the tests of the release scripts | Read |
| tests | Every test of every package | Read |
| build | Builds the app for 64-bit phones, without the signing key and without cached files | Read |
| emulator-smoke | Opens the app on an emulator, visits every main screen, lets the camera scan a barcode, switches the internet off, and compares the verdicts on screen with the expected ones | Read |
| evidence | Puts the emulator's screenshots and logs on the `test-evidence` pre-release | Write |
| sign | Signs the app. The only job that sees the signing key. It runs GitHub's own steps and our script, nothing else | Read, key |
| publish | Replaces the file behind the download link, then announces it, then moves the `latest` tag | Write |

Nothing is signed or published unless all the jobs before it passed.

## Rules that keep updates working

- **Never rename `.github/workflows/halal-debug-apk.yml`.** The build number is its run count plus 1000. Android refuses an update with a lower number.
- **Never change the signing key.** Phones refuse an update signed with another key. `ci/release/sign.sh` stops if the key is not the usual one.
- **A build that is not newer than the published one is never published**, even if an old run is started again.
- **A new permission stops the release.** If the app really needs it, add it to `ci/release/check_apk.sh` and to the privacy section of the website.

## When a job fails

- **"A download server was busy"** is only a warning: the job waits and tries again by itself, up to three times. If it still fails, start the failed jobs again on the run's page.
- **A test failed.** Nothing was published. Screenshots and logs of the emulator are on the `test-evidence` pre-release. In `evidence/test.log`, look for `STAGE FAILED`. In `evidence/events.txt`, see whether Open Food Facts was up.
- **"The report server answered ..."** is only a warning, but crash reports of the app get lost until the workflow "Halal Pal - reports" in n8n runs again. Its code is in `n8n/`.
- **A picture test failed** ("Pixel test failed") after a deliberate change of the look. Make the new pictures with `flutter test --update-goldens <test file>` in `packages/smooth_app`, look at them, and commit them.

## Outside tools

They are locked to an exact commit, with the version in a comment. To update one, take the commit of the new version from its page on GitHub and change both.

## If the `latest` tag did not move

GitHub does not let a workflow move a tag to a commit that changes workflow files. The run then shows a warning, and the app is published all the same. Someone with write access can move the tag by hand:

```bash
gh api -X PATCH repos/faraazshaikh/halal-pal/git/refs/tags/latest -f sha=<commit> -F force=false
```

## Changes from the original project

Halal Pal is a fork of Open Food Facts' [smooth-app](https://github.com/openfoodfacts/smooth-app). Fixes are brought over one by one with `git cherry-pick -x`, which keeps the author and the original commit in the history. [UPSTREAM.md](UPSTREAM.md) says up to where the original project was reviewed.
