# Regional food database (v0.5.0)

SnapFast bundles **396 typical-serving dishes across 13 cuisines** in `app/src/main/assets/dishes.json`
(full build output with per-100 g values: `docs/data/dishes_full.json`; inputs: `docs/data/dish_spec.txt`,
`docs/data/ingredient_alias.txt`, generator `docs/data/resolve.py`).

| Cuisine | Dishes | Direct match | Recipe estimate | Closest match | Rows by source table |
|---|---|---|---|---|---|
| UAE / Saudi / Gulf (`gulf`) | 32 | 18 | 13 | 1 | SR 15, FNDDS 14, CoFID 3 |
| United States (`us`) | 32 | 20 | 4 | 8 | FNDDS 27, CoFID 3, SR 2 |
| United Kingdom (`uk`) | 30 | 15 | 10 | 5 | CoFID 24, FNDDS 6 |
| Germany (`de`) | 30 | 16 | 7 | 7 | SR 6, CoFID 5, FNDDS 19 |
| France (`fr`) | 30 | 21 | 7 | 2 | SR 7, FNDDS 19, CoFID 4 |
| Spain (`es`) | 30 | 19 | 9 | 2 | FNDDS 23, SR 5, CoFID 2 |
| Brazil (`br`) | 30 | 11 | 13 | 6 | SR 7, FNDDS 20, CoFID 3 |
| Mexico (`mx`) | 30 | 20 | 4 | 6 | FNDDS 23, SR 7 |
| Turkey (`tr`) | 30 | 13 | 14 | 3 | CoFID 5, SR 7, FNDDS 18 |
| Indonesia (`id`) | 30 | 16 | 10 | 4 | FNDDS 20, SR 9, CoFID 1 |
| India (North) (`in_n`) | 32 | 23 | 7 | 2 | CoFID 13, FNDDS 16, SR 3 |
| India (South, incl. Tamil) (`in_s`) | 30 | 15 | 13 | 2 | FNDDS 17, SR 12, CoFID 1 |
| Japan (`jp`) | 30 | 15 | 11 | 4 | FNDDS 19, SR 11 |

Totals: 222 direct, 122 recipe estimates, 52 closest-match proxies.

## Sources and licences
- **USDA FoodData Central** — FNDDS 2021–2023 (release 2024-10-31) and SR Legacy (2018). US Government work, public domain (CC0).
- **UK CoFID 2021** (McCance & Widdowson's Composition of Foods Integrated Dataset), Public Health England / OHID.
  Contains public sector information licensed under the Open Government Licence v3.0.
- Open Food Facts (ODbL) is used only for **live** barcode / online search, not for the bundled dishes.
- **Not used:** INDB (Indian Nutrient Databank) has no clear licence; IFCT 2017 is PDF / on request only. Indian dishes therefore
  use FNDDS/CoFID entries (which include many Indian dishes) or recipe estimates.

## How values were derived (no invented numbers)
Every kcal/protein/carbs/fat value is computed from a published per-100 g row × portion grams. Each dish carries a `src` string naming the
table and food ID(s) used, and a `note`:
- `portion: typical serving (approx)` — **all** portions are typical-serving assumptions, not measured.
- `approx: recipe estimate from listed ingredients` — the dish is not in any table; values are the sum of listed ingredient rows
  (e.g. harees = durum wheat + chicken + butter). The ingredient list and grams are in `src`.
- `approx: closest match` — a related table food stands in (e.g. Manchego → CoFID "Cheese, hard, average"; picanha → "Beef, steak, NFS").
In the app, approximate dishes show a "≈" marker next to the serving.

## Localization
Dish names ship in **English plus the cuisine's own language** (Gulf→Arabic, India N→Hindi, India S→Tamil, Japan→Japanese,
Germany/France/Spain/Mexico/Brazil/Turkey/Indonesia→local language). US/UK dishes are English. In other app languages a dish
falls back to its English name (search still matches every stored name). Native names were AI-written (not verified against a native source) and
**need native-speaker review**; cuisine chip labels are machine-translated in all 13 locales.

## Ramadan
Gulf includes dates (1 and 3 pieces), harees, thareed, luqaimat, plus laban, Arabic coffee and other staples.

## App behaviour
- Search tab: cuisine chips (All + 13). The default comes from the device region (then language), e.g. AE/SA → Gulf, IN+ta → South India;
  choosing a chip is stored in DataStore. Blank query + cuisine = browse that cuisine.
- Photo analysis: ML Kit labels are matched to English dish-name words in the selected cuisine and offered as suggestions.

## v0.9 diet/allergen tags and regional dishes
- `tools/tag_dishes.py` derives tags (meat, seafood, egg, dairy, gluten, nuts, soy, sesame, veg, vegan) from English dish names with keyword rules plus manual overrides. Run it on the v0.8 `dishes.json` (it does not strip existing tags). The pork/beef/alcohol/treat tags are kept.
- **These tags are estimates.** Recipes vary, and the app says so (`fp_disclaimer`). Filtering is strict: vegetarian and Jain need an explicit `veg` tag, vegan needs `vegan`, Jain needs `jain`. Needs a nutritionist's/dietitian's review before launch.
- No dish is ever labelled halal; with "halal preferred" the app shows "choose halal meat" on meat dishes.
- `assets/regional_dishes.json`: the 147 dishes from `docs/data/regional_dishes_research.csv` that have a cited nutrition source (key `r_<cc>_<slug>`, fields `c`, `cc`, `rg`, `src`). Names are English only.
- The vrat/iftar/suhoor flags come from the CSV. Vrat suitability there is unreliable (e.g. idli marked for Ekadashi), so vrat foods are not auto-suggested.
