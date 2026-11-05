
## Meal vision (in progress)
Online meal analysis defaults to Grok through a SnapFast proxy. Gemini is optional. Non-food photos are rejected. There is no Mixed-meal fallback. See `docs/AI_VISION.md`.

## v0.9 — done in 0.9.0 (see CHANGELOG)
Notes: vrat (Navratri/Ekadashi) foods are tagged but not auto-suggested yet, because the research CSV's vrat suitability is unreliable (e.g. idli for Ekadashi); the Health Connect menstruation import was removed, so cycle data is user-entered only. Diet/allergen tags are estimates and need a nutritionist's review.

Sources: personalization canvas (cursor.com/canvas/store-39c1461e-.../e3b2e64e-...) and positioning canvas (.../cf562ffd-...).
1. Personalization
   - 6–8 question onboarding quiz; every answer visibly shapes the plan (eating window built around the user's day, or around suhoor/iftar).
   - On-device adaptive rules (no server).
   - "Why am I seeing this?" on every personalized card.
   - Cycle settings entered by the user (do not depend on Health Connect cycle data; revisit the v0.8 optional HC menstruation import).
2. Positioning
   - Strengthen the 3 differentiators: faith/cultural fasting modes; local dishes in local languages; private, no account.
   - Ramadan features always free.
   - Regional pricing tiers in billing config: ~$29.99/yr US & Gulf; lower tiers for India, Indonesia, Turkey.
3. Food sensitivity (personalization signal)
   - Dietary preferences in onboarding and settings: vegetarian, vegan, Jain, halal-preferred, no pork, no beef, no alcohol; allergies (nuts, gluten, dairy, …); fasting-day foods (Navratri / Ekadashi vrat).
   - Applied to all suggestions, meal plans and break-fast ideas; never suggest excluded foods; respectful wording; "contains" labels on dishes.
4. Custom foods (personalization signal)
   - Users add their own dishes/recipes: name in any language/script, photo, portion, calories, macros; edit, delete, favourite.
   - Shown in search and logging; stored on-device; included in the encrypted backup.
   - Learn frequently logged foods for quick-add.
5. Regional / state cuisines (canvas .../01047de9-...; data: docs/data/regional_dishes_research.csv)
   - Two-level region picker: country, optional state/region, multi-select, default from locale.
   - Dish data gains region + diet/fasting flags (vrat, iftar, suhoor) that drive the fasting modes.
   - Ranking region > country > rest, learned on-device.
   - Ship only dishes with cited nutrition (147 today); the rest stay out until sourced.

## v1.0 (plan only — not built) — Personal fasting themes & gentle gamification
- **Auto-picked style:** the fasting animation is chosen from the quiz answers (diet + fasting reason) and can be changed in Settings.
- **Plant-based:** a seed grows into a flower over the fast; each completed fast adds a leaf to a Progress garden.
- **Faith fasting (Ramadan / Navratri / Ekadashi / Lent):** calm, respectful visuals only — lantern glow, a crescent slowly filling, a diya flame. No points, levels or scores for worship. No deity or holy-symbol imagery.
- **Health goals:** soft bubbles rise through the fasting stages and gently burst at the goal.
- **Water:** a glass fills with a wave.
- **Rewards:**
  - Collections never reset on missed days; they pause instead.
  - Seasonal limited sets (Ramadan nights, Diwali, spring).
  - Cycle rest days still count and are rewarded.
  - Private by default: no leaderboards; an optional share card only.
- All artwork original (nothing copied from other apps); respect the system Reduce Motion / animator-scale setting with static alternatives.

## Deferred: local-script dish names
- Since v0.8 dish names display in English in every locale (`Dish.LOCAL_DISH_NAMES = false`); UI strings remain in all 13 languages.
- The local names stay in dishes.json; switch them on per language only after a human translator reviews them.
