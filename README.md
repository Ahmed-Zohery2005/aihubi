# Aihubi

A ranking guide for developers choosing an AI model. Pick what you need
(video, image, text or audio, then the exact task), and Aihubi lists the
models numbered from strongest to weakest, with price, release date, open
weights and API availability. Compare up to three side by side, then build
with the one you choose. Aihubi does not run models or call model APIs.

## What is ranked

| Modality | Task | Source | Score |
|---|---|---|---|
| Video | Text to video | Artificial Analysis Video Arena | Elo |
| Video | Image to video | Artificial Analysis Video Arena | Elo |
| Image | Text to image | Artificial Analysis Image Arena | Elo |
| Text | Overall intelligence | Artificial Analysis Intelligence Index | Index |
| Text | Open-weights models | Artificial Analysis Intelligence Index | Index |
| Audio | Text to speech | Artificial Analysis Speech Arena | Elo |
| Audio | Speech to text | Artificial Analysis AA-WER | Word error rate |

Every leaderboard shows its source, metric and verification date in the app.

Next to each leaderboard, **Trending open models** is a live list from the
Hugging Face Hub (no key needed). It shows what developers are adopting right
now, which is a different signal from measured quality.

## Keeping rankings current

The rankings live in one file: `assets/data/catalog.json`. The app ships with
that snapshot and works offline. To update every installed app without a new
release:

1. Edit `assets/data/catalog.json` (bump `updatedOn` and each `verifiedOn`).
2. Push it to a public URL, for example the raw file in your repository.
3. Build with that address:

   ```bash
   flutter run --dart-define=AIHUBI_CATALOG_URL=https://raw.githubusercontent.com/<you>/aihubi/main/assets/data/catalog.json
   ```

At launch the app downloads the file, uses it if it is newer than what it
has, and caches it for offline use. If the data is older than 30 days, the
app says so.

File format, per leaderboard: `task`, `source`, `sourceUrl`, `metric`
(`elo`, `index` or `wer`), `priceUnit`, `verifiedOn`, and `entries` with
`name`, `creator`, `score`, `released` (`YYYY-MM`), `price`, `openWeights`,
`api` and `note`. Unknown tasks are skipped, so older app versions keep
working when you add new leaderboards.

## Requirements

- Flutter 3.47 or newer (built against 3.50), Dart 3.13 or newer.
- Linux desktop: `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev`.

## Run

```bash
flutter create --org com.yourdomain --project-name aihubi \
  --platforms=android,ios,linux --empty .   # first time only
flutter pub get
flutter analyze
flutter test
flutter run -d linux
```

Before publishing to a store, replace `com.yourdomain` with your own reverse
domain.

## Architecture

```
lib/
  app/                  MaterialApp, GoRouter, routes
  core/
    catalog/
      domain/           Catalog, Leaderboard, RankingTask, ranking rules,
                        source interfaces (pure Dart)
      data/             JSON codec, bundled / cached / remote catalog,
                        Hugging Face trending
      presentation/     Riverpod state, shared ranking widgets, copy
    net/                JSON helpers
    theme/              Design tokens, ThemeData, icons
    widgets/            Glass tile, creator logos, mark, chips, links
  features/
    deck/  rankings/  compare/  sources/
```

Screens depend only on the domain types and the state in
`core/catalog/presentation`. A new data source is a new `CatalogSource` or
`TrendingSource` implementation; a new task is an enum value plus entries in
the JSON.

## Design

- Palette: Oxide (brand) and Verdigris (functional accent) on warm graphite
  and paper neutrals. No pure black or white.
- Type: Bricolage Grotesque for headings, IBM Plex Sans for text, IBM Plex
  Mono for ranks and numbers. Fonts are bundled under `assets/fonts` (SIL
  Open Font License).
- Icons: Phosphor (regular weight), bundled as a font in `assets/fonts` (MIT).
- Creators are shown as original geometric monograms inside a 3D glass tile;
  the top three of every board get a brand-colored rim and numeral.
