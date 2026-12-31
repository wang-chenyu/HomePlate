# PRD: Home Plate (iOS & Android)

*Home cooking recipe book, meal planner and event planner.*

| | |
|---|---|
| **Status** | Draft v0.8 |
| **App name** | Home Plate |
| **Owner** | Chenyu Wang |
| **Last updated** | 2026-12-28 (v0.8: added selected pub.dev packages) |
| **Platform** | iPhone and Android phones (one shared codebase) |

---

## 1. Overview

A personal mobile app (iPhone and Android) for recording the dishes you cook at home and turning them into a searchable, categorized recipe book. Each recorded dish includes its ingredients, so you can plan everyday meals, plan hosted events where you cook several dishes, and get a combined shopping list automatically.

**One-liner:** *Record what you cook, find it again easily, plan meals and gatherings, and know what to buy.*

## 2. Problem Statement

Home cooks lose track of what they've made before:
- Dishes you cooked well get forgotten, or the details (proportions, tweaks) get lost.
- Recipes end up scattered across notes, screenshots, chat messages and memory.
- Planning the week's meals means working out the ingredient list by hand, so items get forgotten or bought twice.
- Hosting a gathering (dinner party, holiday, potluck) is harder still: picking a balanced menu, scaling recipes for the guest count, buying everything in one go, and timing several dishes so they're all ready together.

General recipe apps focus on *finding new recipes online*. This app focuses on *your own cooking history*: what you actually make at home.

## 3. Goals & Non-Goals

### Goals
1. **Fast capture:** record a dish (photo + name + ingredients) in under 60 seconds; add the details later.
2. **Organize & retrieve:** sort dishes into categories and tags, and find any dish in a few seconds with search or filters.
3. **Ingredient awareness:** every dish has a structured ingredient list (name, quantity, unit).
4. **Everyday meal planning:** plan the week's meals in a few minutes by picking from your own recipe book, and rotate dishes so you don't repeat the same ones (e.g., a week planned in under 5 minutes).
5. **Event hosting:** plan a gathering where you cook several dishes: pick the number of people, build a balanced menu, have every dish's amount adjust automatically to the number of people and the number of dishes picked, and follow a prep timeline so all dishes are ready at serving time.
6. **Plan → shopping:** turn any meal plan or event menu into one combined shopping list with duplicates merged, grouped by store aisle.

### Non-Goals (v1.0)
- Social features (feeds, followers, public sharing).
- Finding recipes online or an AI recipe recommendation engine.
- Nutrition or calorie tracking.
- Grocery delivery integrations.
- Guest management for events (invitations, RSVPs, messaging guests).
- Potluck dish assignment to guests (Future).
- Sharing a recipe book or list with other people (Future; the data model is designed so it can be added later).
- Translated UI: the UI is English only in v1.0 (user-entered content can be any language).
- Tablet-optimized layouts and web client.

## 4. Target User & Persona

**Primary persona: "The Home Cook"**
- Cooks at home 3–7 times a week, often for a family or partner.
- Has a set of 20–100 "house dishes" plus experiments.
- Shops weekly, wants fewer forgotten items and less food waste.
- Hosts friends or family every so often (birthdays, holidays, dinner parties), cooking 4–10 dishes for 6–20 people.
- Comfortable with their phone (iPhone or Android); wants something simple, not a chore.
- May write dish and ingredient names in English, Chinese, or a mix.

## 5. User Stories

Everything marked **v1.0** ships together in the first public release; there is no reduced MVP. **Future** items are backlog for after 1.0.

| ID | As a user, I want to… | So that… | Release |
|---|---|---|---|
| US-1 | Quickly record a dish I just cooked, with a photo | I don't forget it | v1.0 |
| US-2 | Add ingredients with quantity and unit | I know what's needed next time | v1.0 |
| US-3 | Add cooking steps and notes (optional) | I can reproduce it | v1.0 |
| US-4 | Assign categories (e.g., cuisine, meal type) and tags | I can browse my recipe book | v1.0 |
| US-5 | Search by dish name, ingredient, or tag | I can find dishes fast ("what can I make with tofu?") | v1.0 |
| US-6 | Filter by category / tag / favorites | I can narrow down choices | v1.0 |
| US-7 | Pick dishes for upcoming meals (meal plan) | I can plan the week | v1.0 |
| US-8 | Generate a combined shopping list from the plan | I buy everything in one trip | v1.0 |
| US-9 | Check off shopping items / mark items I already have | I don't buy duplicates | v1.0 |
| US-10 | Scale servings for a dish | Quantities fit the number of people | v1.0 |
| US-11 | Log each time I cook a dish (date, rating, photo, note) | I see history and improvements | v1.0 |
| US-12 | Mark favorites and see "not cooked in a while" | I can rotate dishes | v1.0 |
| US-13 | Sync across my devices (iPhone and Android) | My data is safe and everywhere | v1.0 |
| US-14 | Export shopping list (share as text; Apple Reminders on iOS) | I can share with my partner | v1.0 |
| US-15 | Get a random dish suggestion with filters ("What should I cook?") | Decision fatigue is reduced | Future |
| US-16 | Import a recipe from a URL or photo of text (OCR) | Capture is even faster | Future |
| US-17 | Share my recipe book with a family member | We can plan together | Future |
| US-18 | Create an event (name, date, serving time, guest count) | I can plan a gathering separately from everyday meals | v1.0 |
| US-19 | Build an event menu from several dishes, grouped by course | I can check the menu is balanced (mains, sides, soup, dessert) | v1.0 |
| US-20 | Have each dish's amount adjust automatically to the number of people and the number of dishes on the menu, and fine-tune any dish | I cook enough without large leftovers | v1.0 |
| US-21 | Generate one shopping list for the whole event | I buy everything for the party in one trip | v1.0 |
| US-22 | See a prep timeline counting back from serving time (day before, hours before, last minute) | All dishes are ready together | v1.0 |
| US-23 | Record guests' dietary needs (vegetarian, allergies) and see which dishes conflict | Every guest has something to eat | v1.0 |
| US-24 | Save past events and reuse a menu as a template | Next year's holiday dinner is quick to plan | v1.0 |
| US-25 | Add notes and photos after the event ("make more dumplings") | Next time goes better | v1.0 |
| US-26 | Assign some event dishes to guests who bring them (potluck) | Their dishes are left off my shopping list | Future |
| US-27 | Type dish names, ingredients and notes in any language, including Chinese, and search them | I can record dishes the way I name them | v1.0 |

## 6. Functional Requirements

All requirements in this section are in scope for v1.0 unless marked **(Future)**.

### 6.1 Dish / Recipe Management
- **Create dish:** name (required); everything else optional.
  - Photos (0–N, first photo is the cover), from camera or photo library.
  - Description / notes.
  - Servings (default 2): how many people one batch feeds as the only main dish (used by the portion model). Also prep time and cook time.
  - Ingredients list (see 6.2).
  - Steps: ordered list of text, can be reordered.
  - Categories & tags (see 6.3).
  - Source (free text / URL, e.g., "Mom", a website).
- **Edit / delete / duplicate** a dish (duplicate is useful for variations).
- **Draft-friendly:** you can save with only a name and photo; the app shows an "incomplete" badge (for example, no ingredients yet).

### 6.2 Ingredients
- Each ingredient line has: **name**, **quantity** (optional number or fraction), **unit** (optional; the picker offers metric and US units such as g, kg, ml, L, tsp, tbsp, cup, oz, lb, plus count units and user-defined units such as 勺 or 片; or type any unit), **note** (e.g., "finely chopped"), and an optional **group/section** (e.g., "Sauce").
- **Ingredient library:** ingredient names are saved to a reusable library with autocomplete, so the same item is always spelled the same way (needed for search and for merging the shopping list).
- Each library ingredient has a **shopping aisle category** (Produce, Meat & Seafood, Dairy, Pantry, Spices, Frozen, Other). The default is guessed and you can edit it.
- "To taste" items (salt, etc.) can be added without a quantity.
- **Pantry staples flag:** mark ingredients you always have (soy sauce, oil, salt). They are left off the shopping list by default.

### 6.3 Categorization
- **Categories** (single or multi-select, user-editable; seeded defaults):
  - Meal type: Breakfast, Lunch, Dinner, Snack, Dessert, Drink
  - Course: Main, Side, Soup, Salad, Staple (rice/noodles)
  - Cuisine: Chinese, Japanese, Western, … (user-defined)
- **Tags:** free-form (e.g., "quick", "kid-friendly", "batch-cook", "spicy", "vegetarian").
- **Favorites** toggle.

### 6.4 Search & Browse
- **Recipe book home:** grid/list of dishes with cover photos.
- **Search** matches dish name, ingredient names, tags, and notes, with results showing as you type. It matches any part of the text, so English, Chinese and mixed text all work (e.g., "豆腐" finds "麻婆豆腐").
- **Filters:** category, tag, favorite, total time (e.g., ≤ 30 min), "contains ingredient(s)".
- **Sort:** recently added, recently cooked, most cooked, A–Z, rating.
- Empty-state guidance for new users.

### 6.5 Meal Planning
- **Planner view:** week calendar (Mon–Sun) with meal slots (Breakfast / Lunch / Dinner; slots can be configured).
- Add dishes to a slot from the planner or from the dish detail page ("Add to plan").
- Each planned dish has its own **servings** value, and its ingredient quantities scale to match. If a meal slot has several dishes, their default servings come from the same portion model as events (section 6.6), using the user's **household size** setting (section 6.9). Each planned meal can still be changed to a different number of people (e.g., a guest joins for dinner).
- **"Quick pick list"** (alternative to a calendar): add dishes to a simple "To Cook" list without dates, for users who don't plan by day.
- Move or remove planned dishes; copy last week's plan.
- **Rotation hints:** while picking, show "last cooked X days ago" and mark dishes already planned this week.
- Events appear on the planner on their date, so everyday meals and events are visible together.

### 6.6 Event Hosting
- **Create event:** name (e.g., "Christmas Dinner"), date, serving time, **number of people** (starts at the user's household size setting and is usually changed for the event), optional notes.
- **Menu:** add several dishes from the recipe book, grouped by course (Appetizer, Main, Side, Soup, Staple, Dessert, Drink). A summary shows the number of dishes per course so you can spot gaps (e.g., "no vegetable side").
- **Portion scaling:** start from the number of people; each dish's amount is calculated from **how many people** and **how many dishes** are on the menu, and recalculates whenever either changes. See the portion model below.
- **Fine-tune:** adjust any dish up or down (servings stepper or batch multiplier such as ×1.5). An adjusted dish is locked and kept as set; the remaining dishes keep recalculating. "Reset to suggested" unlocks it.
- **Event shopping list:** generate a combined list for the whole menu using the same merging rules as section 6.7. You can also add the event to an existing weekly list.
- **Prep timeline:** each dish can have prep tasks with a timing relative to serving (e.g., "marinate: day before", "braise: 3 h before", "stir-fry: 10 min before"). The app merges them into one timeline counting back from serving time, with optional reminder notifications.
- **Dietary needs:** record guest restrictions (vegetarian, gluten-free, nut allergy, etc.); dishes tagged or containing conflicting ingredients are flagged on the menu.
- **Templates & history:** past events are kept with their menu; "Duplicate event" or "Save menu as template" for reuse.
- **Post-event notes:** photos, what worked, quantity notes ("ran out of dumplings, make 1.5×").
- **Make-ahead / equipment notes (Future):** mark dishes as make-ahead and record oven or stovetop needs to avoid clashes.
- **Potluck assignment (Future):** mark dishes as brought by a guest; they are excluded from the shopping list and prep timeline.

#### Portion model (defaults, tuned during testing)
A dish's **servings** means how many people one batch feeds when it is the only main dish (the edit screen explains this). With more dishes on the table, people eat less of each one, but a little more in total.

1. **Shared dishes** (Appetizer, Main, Side, Soup) split a total food budget:
   - Total budget (in servings) = people × appetite × (1 + 0.15 × (number of shared dishes − 1)), capped at 2× people.
   - Each shared dish gets a share of the budget by course weight: Main 1.0, Soup 0.6, Side 0.6, Appetizer 0.5.
2. **Per-person dishes** (Staple such as rice or noodles, Dessert, Drink) are scaled to the number of people and are not split.
3. **Appetite** setting for each event: Light 0.8, Normal 1.0, Hearty 1.25.
4. **Rounding:** scaled amounts are rounded to sensible values (e.g., whole eggs, nearest 5 g, ¼ tsp), and counted items round up.

*Example:* 10 people, Normal appetite, 3 mains + 2 sides + 1 soup + rice. Budget = 10 × (1 + 0.15 × 5) = 17.5 servings, split over total weight 4.8: each main ≈ 3.6 servings, each side and the soup ≈ 2.2 servings, rice for 10. A main whose recipe serves 4 is cooked at ≈ ×0.9.

*Everyday example (household size 3):* 3 people, Normal appetite, 2 mains + 1 side + rice. Budget = 3 × (1 + 0.15 × 2) = 3.9 servings, split over total weight 2.6: each main ≈ 1.5 servings, the side ≈ 0.9 servings, rice for 3. A main whose recipe serves 2 is cooked at ≈ ×0.75.

### 6.7 Shopping List
- **Generate from plan or event:** choose a date range (default: the upcoming week), the "To Cook" list, or one or more events → build a shopping list.
- **Merging rules:**
  - Lines for the same library ingredient are combined into one.
  - Quantities with matching or convertible units are added together (e.g., 200 g + 0.5 kg = 700 g; 1 tbsp + 2 tsp = 5 tsp, shown in the friendliest unit).
  - Units that can't be converted are listed side by side (e.g., "Onion: 2 pcs + 100 g").
  - Each item shows which dishes need it (tap to expand).
- Grouped by **aisle category**.
- Pantry staples go into a collapsed "You probably have these" section.
- **Check off** items; **add manual items** (e.g., paper towels); edit quantities.
- Regenerating the list keeps manual items and checked state where possible.
- **Share / export:** plain text share sheet on both platforms; Apple Reminders export on iOS.

### 6.8 Cook Log
- "I cooked this" button → creates a log entry: date (default today), optional photo, rating (1–5), notes ("less salt next time").
- Dish detail shows the cook history, times cooked, and last cooked date.
- Logging a cook from the meal plan marks that planned dish as done.

### 6.9 Settings
- Units: **mixed** by default; quantities are shown as entered (metric and US units side by side), with an optional display preference for metric or US.
- **Household size (per user):** the default number of people the user cooks for. Each user sets their own value (1–20); it starts at **3** for new users, is asked during first-launch setup ("How many people do you usually cook for?"), and can be changed at any time. It is used for new meal plans and as the starting number of people for new events. Changing it affects only new or not-yet-adjusted plans, never past meals or events.
- **Default appetite (per user):** Light / Normal / Hearty, used for new meals and events.
- Manage categories, tags, ingredient library, pantry staples, custom units.
- Account & sync: works right away with no sign-up; sign in with Apple or Google to sync across devices and keep data when changing phones. Delete account and data in-app.
- Data export (JSON + photos zip) for backup.

## 7. Key User Flows

```mermaid
flowchart LR
    A["Cook a dish"] --> B["Quick Add: photo + name"]
    B --> C["Add ingredients (autocomplete)"]
    C --> D["Tag & categorize"]
    D --> E["Recipe Book"]
    E --> F["Search / filter"]
    F --> G["Add to meal plan"]
    F --> K["Add to event menu"]
    K --> L["Scale to guest count"]
    G --> H["Generate shopping list"]
    L --> H
    H --> I["Shop & check off"]
    I --> J["Cook → log it"]
    J --> E
```

### Flow 1: Quick capture (target < 60 s)
1. Tap **+** → camera opens (or pick from library).
2. Enter dish name → Save. *(Done; everything else is optional.)*
3. Optional: add ingredients with autocomplete, categories and tags.

### Flow 2: Plan the week & shop
1. Open **Plan** tab → tap an empty slot → search/pick a dish.
2. Repeat for the week.
3. Tap **Shopping List → Generate for this week**.
4. Review the merged list grouped by aisle → share or shop in-app.

### Flow 3: Host an event
1. Open **Plan → Events** → **New Event**: "Christmas Dinner", Dec 25, serve at 18:00, 10 guests.
2. Add dishes by course; the course summary shows any gaps.
3. Each dish's amount is suggested automatically from 10 people and the number of dishes picked; adding or removing a dish recalculates the others. Fine-tune any dish if needed.
4. Review the prep timeline: day-before tasks, then today counting back from 18:00.
5. **Generate shopping list** for the event → shop.
6. After the event, add photos and notes; save the menu as a template.

## 8. Information Architecture / Screens

Tab bar (4 tabs):

| Tab | Screens |
|---|---|
| **Recipes** | Recipe book (grid/list), Search & Filters, Dish Detail, Add/Edit Dish |
| **Plan** | Segmented: **Week** (weekly planner, "To Cook" list) and **Events** (upcoming/past events, Event detail with menu, guests and timeline); shared Dish picker |
| **Shopping** | Current shopping list, Generate list sheet, Past lists (Future) |
| **Settings** | Categories, Tags, Ingredient library & pantry staples, Units, Sync, Export |

**Dish Detail** layout: cover photo carousel → name, favorite, tags → servings stepper (scales ingredients) → ingredients (with "Add to shopping list" for a single dish) → steps → notes → cook history → actions (Add to plan, I cooked this, Edit, Duplicate, Share).

## 9. Data Model (draft)

```mermaid
erDiagram
    DISH ||--o{ DISH_INGREDIENT : has
    DISH ||--o{ STEP : has
    DISH ||--o{ PHOTO : has
    DISH }o--o{ CATEGORY : in
    DISH }o--o{ TAG : tagged
    DISH ||--o{ COOK_LOG : logged
    DISH ||--o{ PLAN_ENTRY : planned
    EVENT ||--o{ EVENT_DISH : menu
    DISH ||--o{ EVENT_DISH : served_at
    EVENT ||--o{ GUEST_DIET : has
    DISH ||--o{ PREP_TASK : has
    INGREDIENT ||--o{ DISH_INGREDIENT : used_in
    INGREDIENT ||--o{ SHOPPING_ITEM : appears_in
    SHOPPING_LIST ||--o{ SHOPPING_ITEM : contains
    USER_SETTINGS {
        uuid userId
        int householdSize
        string defaultAppetite
        string unitDisplay
        string mealSlots
    }

    DISH {
        uuid id
        string name
        string notes
        int servings
        int prepMinutes
        int cookMinutes
        string source
        bool isFavorite
        date createdAt
        date updatedAt
    }
    INGREDIENT {
        uuid id
        string name
        string aisle
        bool isPantryStaple
    }
    DISH_INGREDIENT {
        uuid id
        decimal quantity
        string unit
        string note
        string group
        int sortOrder
    }
    STEP {
        uuid id
        int order
        string text
    }
    CATEGORY {
        uuid id
        string name
        string type
    }
    TAG {
        uuid id
        string name
    }
    COOK_LOG {
        uuid id
        date cookedAt
        int rating
        string notes
    }
    PLAN_ENTRY {
        uuid id
        date date
        string mealSlot
        int servings
        bool isDone
    }
    EVENT {
        uuid id
        string name
        datetime serveAt
        int guestCount
        string appetite
        string notes
        bool isTemplate
    }
    EVENT_DISH {
        uuid id
        string course
        decimal servingsOverride
        bool isLocked
        int sortOrder
    }
    GUEST_DIET {
        uuid id
        string restriction
        int guestCount
    }
    PREP_TASK {
        uuid id
        string text
        int minutesBeforeServing
    }
    SHOPPING_LIST {
        uuid id
        date createdAt
        date rangeStart
        date rangeEnd
    }
    SHOPPING_ITEM {
        uuid id
        string displayName
        decimal quantity
        string unit
        bool isChecked
        bool isManual
    }
```

## 10. Non-Functional Requirements

| Area | Requirement |
|---|---|
| **Offline-first** | Fully works without network; data is cached on the device and syncs when online. |
| **Performance** | Cold launch < 1.5 s; search results < 100 ms for 1,000 dishes. |
| **Photos** | Stored compressed (JPEG/WebP ~1–2 MP) with thumbnails for grid views; cached locally. |
| **Privacy** | No sign-up needed to start; each user's data is private to them (enforced by server security rules); no third-party analytics in v1.0; in-app account and data deletion (App Store / Google Play requirement). |
| **Accessibility** | Font scaling (Dynamic Type / Android font size), VoiceOver and TalkBack labels, sufficient contrast, dark mode. |
| **Language** | UI in English. User-entered content in any language, including Chinese: full Unicode support, Chinese text input, and search that matches any part of Chinese text (no reliance on spaces between words). Translated UI and pinyin search are Future. |
| **Platform feel** | Follows each platform's conventions where it matters (back navigation, share sheet, date pickers, haptics). |
| **Reliability** | No data loss on app update; data model migrations handled. |

## 11. Technical Approach (decided)

Because the app targets both iPhone and Android, it uses a single cross-platform codebase instead of two native apps.

- **Framework:** Flutter (Dart): one codebase for iOS and Android, with near-native performance and a mature camera, photo and notification plugin ecosystem.
- **Backend & sync:** Firebase
  - **Auth:** anonymous sign-in at first launch (no sign-up), which can later be linked to Sign in with Apple or Google.
  - **Cloud Firestore** with offline persistence as the data store, so the app works offline and syncs automatically. Security rules keep each user's data private, and a later shared recipe book (Future) can be added through rules without a rewrite.
  - **Cloud Storage** for photos, with a local cache.
- **Search:** local in-memory index over the user's own dishes (Firestore can't search inside text). It normalizes text and matches any part of the text, so Chinese works.
- **Units & portions:** a small Dart library for converting metric and US mass and volume, count units (pcs, clove, bunch, can), user-defined units (e.g., 勺, 片), the portion model and rounding, fully unit-tested.
- **Notifications:** local notifications for prep timeline reminders (`flutter_local_notifications`).
- **Key Dart/Flutter packages (pub.dev):**
  - `flutter_riverpod` (`^3.5.0`) — state management and dependency injection.
  - `table_calendar` (`^3.3.0`) — weekly/calendar meal planner UI.
  - `fraction` (`^6.0.1`) — parsing and arithmetic for cooking fractions (e.g., `1 1/2`, `½`).
  - `units_converter` (`^3.3.2`) — metric and US mass/volume unit conversion.
  - `flutter_local_notifications` (`^23.2.0`) — event prep timeline reminders.
- **Open-source design references (not forked due to AGPL/custom licenses):** KitchenOwl, Mealie, and Tandoor Recipes.
- **Reminders export (iOS):** a plugin that uses Apple's EventKit; Android uses the share sheet.
- **Minimum OS:** iOS 17+; Android 8.0 (API 26)+. Android 8.0 covers the vast majority of Android phones in use, is above Firebase's own minimum, and has the modern notification system the prep reminders need.
- **Architecture:** layered (UI → state with Riverpod → repositories → Firebase), with unit tests for the scaling, merging and unit-conversion logic and widget tests for key screens.
- **Alternatives considered:**
  - Native Swift + Kotlin: best platform fit but double the work.
  - React Native or Kotlin Multiplatform: viable, but Flutter gives the most UI code sharing.
  - Supabase instead of Firebase: viable, but has weaker offline-first support out of the box.

## 12. Release Plan

One release: **v1.0 ships with the full feature set** below. The build phases are internal ordering only (no public release between them), and each phase is tested before the next starts.

| Build phase (internal) | Scope |
|---|---|
| **1 – Foundation** | Flutter project (iOS + Android), Firebase project, anonymous auth plus Apple/Google sign-in, data model and security rules, offline sync, unit conversion and portion scaling engine (with unit tests) |
| **2 – Recipe Book** | Dish create/edit/delete/duplicate, photos, ingredient library and pantry staples, steps, categories/tags, favorites, browse, search, filters, sorts |
| **3 – Meal Planning** | Weekly planner, To-Cook list, servings per dish, rotation hints, copy last week, cook log |
| **4 – Event Hosting** | Events, menu by course, portion scaling by number of people and number of dishes, fine-tuning, prep timeline and reminders, dietary flags, templates/history, post-event notes |
| **5 – Shopping** | List generation from plan/events, merging, aisle grouping, manual items, share as text, Reminders export |
| **6 – Release hardening** | Settings, backup export, account deletion, accessibility, performance, testing on both platforms. Personal use via TestFlight and Google Play internal testing first → **v1.0 on the App Store** (and Google Play) |

**After 1.0 (Future backlog):** sharing a recipe book or list with family, potluck dish assignment, "What should I cook?", URL/OCR import, make-ahead/equipment notes, past shopping lists, translated UI (e.g., Chinese) and pinyin search, tablet layouts, home screen widgets, system search integration.

## 13. Success Metrics

Personal-use app, so the metrics are mostly about how useful it is day to day:
- **Capture:** ≥ 80% of home-cooked dishes in a month are recorded.
- **Completeness:** ≥ 70% of dishes have ingredients filled in.
- **Meal planning:** ≥ 3 weeks per month planned in the app; median time to plan a week < 5 min.
- **Event hosting:** every hosted event planned in the app; event shopping list needs ≤ 2 extra manual items; all dishes ready at serving time (self-reported in post-event notes).
- **Shopping:** shopping list generated ≥ 3 times per month.
- **Speed:** median quick-add time < 60 s; finding a known dish < 10 s.
- If published: D30 retention, number of dishes per active user, weekly planner usage.

## 14. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Data entry feels tedious → users stop recording | Quick-add with only photo + name; autocomplete; duplicate dish; OCR/URL import later |
| Inconsistent ingredient names break merging | Shared ingredient library with autocomplete, plus a merge-duplicates tool in Settings |
| Unit conversion edge cases (e.g., "1 can", "a handful") | Only convert within mass/volume; list everything else side by side |
| Sync conflicts between devices | Firestore offline persistence with last-write-wins on each field; sync built into the foundation phase; test on an iPhone and an Android phone throughout |
| A cross-platform app feels less native, or iOS-only features (Reminders) are harder | Platform-adaptive widgets where it matters; well-supported plugins; iOS-only features clearly scoped |
| Firebase cost once on the App Store (mainly photos) | Compress photos and use thumbnails; per-user storage limits; monitor usage and set budget alerts |
| Large v1.0 scope delays the release | Scope for 1.0 is locked to this PRD; new ideas go to the Future backlog; internal phases give checkpoints to track progress |
| Portion model gives too much or too little food | Defaults tuned with real meals during testing; appetite setting; fine-tuning of any dish; post-event notes ("ran out") to learn from |
| Linear scaling doesn't fit every dish for large groups (spices, cooking times, "1 whole chicken") | Fine-tune or lock dishes; manual quantity edits on the shopping list; scaled quantities rounded to sensible amounts |

## 15. Decisions Log

| # | Topic | Decision |
|---|---|---|
| 1 | Language | UI in English; user content in any language, including Chinese |
| 2 | Planning style | Both: calendar with meal slots and a "To Cook" list |
| 3 | Sharing | Not in v1.0; planned for later, and the data model and backend support adding it |
| 4 | Units | Mixed (metric + US, shown as entered), plus custom units |
| 5 | Devices | iPhone and Android phones |
| 6 | Distribution | Personal use first (TestFlight / Play internal testing), eventually App Store (and Google Play) |
| 7 | Minimum iOS | iOS 17+ |
| 8 | Event amounts | Start from the number of people; each dish's amount adjusts to the number of people and the number of dishes picked, and each dish can be fine-tuned |
| 9 | Potlucks | Later (Future backlog), not in v1.0 |
| 10 | Tech stack | Flutter + Firebase (Auth, Cloud Firestore with offline persistence, Cloud Storage) |
| 11 | Minimum Android | Android 8.0 (API 26)+ |
| 12 | Household size | A per-user setting; each user sets their own, and 3 is the starting value for new users. Used by the portion model for everyday meals and as the starting number for new events |
| 13 | App name | **Home Plate**; proposed bundle / application ID `com.chenyuwang.homeplate` (permanent once published) |

## 16. Open Questions

1. **Store name check:** "Home Plate" is a common phrase (and a baseball term), so the exact name may already be taken on the App Store or Google Play. Check availability when creating the store listings; if it is taken, use a listing name such as **"Home Plate: Recipes & Meals"** (the app name on the home screen stays "Home Plate").
2. **Portion tuning:** the portion weights are the same for everyone, and household size is set by each user. During testing, compare the suggested amounts with how much you actually cook and adjust the weights in section 6.6.
