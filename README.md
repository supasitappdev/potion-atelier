# Potion Atelier

Cozy magic **water sort puzzle** for Android (iOS-ready), built with Flutter and `CustomPainter`.
Design source: `Potion_Atelier_GDD.docx` (GDD v1.0). Technical details: [docs/TECHNICAL_DESIGN.md](docs/TECHNICAL_DESIGN.md).

## What's in V1
- Pour rules, Undo/Restart, Hint (solver), Extra Bottle, Mystery layers, 10 liquids with accessibility symbols
- 300 verified Adventure levels in 5 chapters + 120-level Daily Ritual pool (`assets/levels/levels_v1.json`)
- Gold economy, Potion Grimoire (20 recipes), 5 launch skins + weekly limited skins + Celestial IAP set, 3 scenes
- Daily Ritual with streak, freezes and opt-in recovery
- AdMob rewarded + paced interstitials with UMP consent, Play Billing IAP incl. Remove Ads, restore
- Atomic save with backup/recovery and resume mid-level
- 81 unit/widget tests, GitHub Actions CI

## Run
```bash
flutter pub get
flutter run --dart-define=FAKE_SERVICES=true   # no ads / store SDKs, instant fake purchases
flutter run                                    # real AdMob (Google test ids) + Play Billing
flutter test
```

## Docs
- [Technical design](docs/TECHNICAL_DESIGN.md) (architecture, rules, solver, save, ads, IAP, release checklist)
- [Economy sheet](docs/economy.csv)
- [Art & audio asset list](docs/ART_ASSET_LIST.md)
- [Privacy policy draft](docs/store/privacy_policy.md) · [Store listing + Data safety draft](docs/store/store_listing.md)

## Regenerate levels
```bash
dart compile exe tool/generate_levels.dart -o /tmp/gen && /tmp/gen
```
