# Home Plate

Home cooking recipe book, meal planner, and event planner for iOS and Android (built with Flutter).

See [docs/PRD.md](docs/PRD.md) for the full product requirements document.

## Features (current preview)
- **Recipes:** Browse, live search (English & Chinese substring matching), filter by Favorites / ≤ 30 min / tags, sort, view details with live servings scaling, and quick-add new dishes.
- **Plan & Events:** View scheduled meals and your "To Cook" list, plus a sample hosted event ("Weekend Dinner Party") with automatic portion scaling based on guest count, appetite, and dish count — with per-dish fine-tuning and lock/reset.
- **Shopping:** Automatically merges ingredients across your meal plan and events, groups by aisle, separates pantry staples, supports manual items, check-off, and plain-text copy/share.
- **Settings:** Per-user household size (defaults to 3), default appetite, and unit display preference.

> **Note:** Currently running with an in-memory repository and sample data so you can explore everything immediately without Firebase setup.

## Quick Setup & Run

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```
2. **Run tests:**
   ```bash
   flutter test
   ```
3. **Launch the app:**
   - Open an iOS Simulator (macOS) or Android Emulator:
     ```bash
     open -a Simulator
     flutter run
     ```
   - Or run on a connected physical phone with `flutter run`.
