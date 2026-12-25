# What Halal Pal takes from the original project

Halal Pal started as a copy of Open Food Facts' [smooth-app](https://github.com/openfoodfacts/smooth-app), at commit `252c64cfc`. The two have grown apart too far to merge everything, so useful fixes are brought over one at a time.

**Reviewed up to `635a98237` (24 December 2026).** That is 105 changes since the start.

## Brought over (13)

| Original | What it fixes |
|---|---|
| `3973c3506` | A product that is scanned again stays in the list after the app restarts |
| `9d68f7f3d` | Tables with rows of different lengths no longer break the product page |
| `f1ea62f46` | Words no longer stick together when formatting is taken out of a text |
| `926359852`, `268ac1b2f`, `5791fdfa3` | Memory that was never given back, and errors when a page is closed while it still loads |
| `6e8a3f4b8` | Screen readers can open the Nutrition facts card |
| `26bfb6296` | Links to Open Food Facts open on phones without Chrome |
| `a9dc21fd2`, `81afc02db` | Icons on the product page can be seen, in dark mode too |
| `6bb8ca977` | A crash when questions about a product are compared |
| `d1f6b7d3c` | The settings title changes with the language at once |
| `a72d3db78` | The drawing on error messages no longer covers the close button |

## Worth another look

| Original | Why it was left out for now |
|---|---|
| `e72cfbba0`, `62638a293`, `ec4561264` | The move to Flutter 3.50. A job of its own: every test has to pass again afterwards. |
| `d97b47b15` | Reads the new QR codes that will replace barcodes (GS1). It needs a new outside package and was only one day old. |
| `0819f0c12`, `0bf010ab0`, `2744a285b`, `743880694`, `1213c2292` | Fixes for adding and editing products. Useful once people do that in Halal Pal. |
| `27c32e229` | Fewer screen updates. No difference that people would notice. |

## Left out on purpose

- Parts that Halal Pal does not have: prices, donations, cosmetics and pet food, folksonomy, the "For me" score, food preferences, the original tour for new users
- iPhone builds, their own GitHub workflows, and updates of outside packages without a reason
- New designs of dialogs that work
- Translations: Halal Pal's own texts are in English

## Review the next changes

```bash
git remote add upstream https://github.com/openfoodfacts/smooth-app   # once
git fetch upstream develop
git log --oneline --reverse 635a98237..upstream/develop
```

For each useful fix, on `halalpal-next`:

```bash
git cherry-pick -x <commit>
```

`-x` keeps the link to the original. Then push, wait until every check is green, and write the new "Reviewed up to" commit in this file.

Do not merge `upstream/develop`: it would bring back everything that was taken out.
