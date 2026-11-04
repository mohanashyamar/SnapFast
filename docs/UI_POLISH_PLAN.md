# SnapFast v1.1 — "Simple & Lovely" UI polish plan
Written 5 Nov 2026 (Asia/Dubai). PLAN ONLY. Owner rating of current UI: 5/10. Target: 8+/10 with non-tech-savvy users.

**Who we design for:** mostly women fasting for faith, culture or health; many new to apps, often on mid/low-end Android, sometimes tired or hungry while using the app. **Promise:** open the app, see one clear thing, tap one big button.

**Rules that do not change:** original design and art (no copying, no stock packs, no tracing), no holy imagery, no points/levels for faith fasts, doctor warnings stay, gentle mode shows no numbers, English only (no new translations), private by default, APK growth ≤ 1.5 MB for this release.

## 0. What the code looks like today (audit)
- 5 bottom tabs (Today, Add, Timer, Progress, Settings); Today has ~19 list items stacked (program tile, Ramadan hero, ring, persona, season, week card, observance, cycle, plan, macros, ideas, snap button, meals, ad).
- Settings has ~17 section cards in one long scroll (targets, Ramadan, ED, personalisation, cycle, observances, profile, reminders, appearance, Arabic address, backup, palette, timer notification, AI analyzer, premium, privacy, debug…).
- Corner radii in use: 12, 16, 20, 24, 28, 32 (6 different values). Spacing mixes 6/8/12/16/20/24 dp freely. Feature code is spread across V06–V10 files, so look and wording drift.
- Ring and persona art both on Today = two "heroes" competing.
**Diagnosis:** too many things at once, no single main action, inconsistent shapes/spacing, technical words (macros, kcal, protocol, analyzer).

## 1. Navigation (simplify)
- **3 tabs:** **Today** (timer + day), **Journal** (meals + water + snap), **Me** (progress garden + settings). Timer becomes the Today hero (no separate tab). "Add" becomes a large floating Snap button on Today and Journal.
- Settings opens from Me as a short list of 6 groups: *My fasting · My food · Reminders · Look & feel · Privacy & backup · Plan & payment*. Advanced items (AI analyzer, Arabic address, timer notification, debug) move inside "More options" in the right group.
- Back always returns to the previous screen; no nested dialogs deeper than one level.

## 2. Design system (one source of truth: `ui/theme/Tokens.kt`)
- **Signature palette per theme:** each persona theme owns one palette (primary, soft container, accent, background tint) tuned for light and dark; the 7 colour palettes become "accent options" inside it. Examples: Garden = sage/earth; Lantern = deep blue/soft gold; Lamp light = saffron/warm red; Olive = muted purple/olive; Bubbles = calm blue; Tide = rose/lavender; Sunrise = peach/warm sand; Sun arc = ivory/gold (tested for contrast). All pairs WCAG AA (4.5:1 text, 3:1 large text/icons).
- **Type scale (sp):** Display 40 (timer only), Headline 28, Title 22, Body 18 (default, up from 16), Label 16, Caption 14 minimum. One family for headings, one for body, max 2 weights per screen.
- **Spacing grid:** 4 dp base; use only 8 / 16 / 24 / 32. Screen padding 20 → 24.
- **Corner radii:** 3 values only — 12 (chips, fields), 20 (cards), full (buttons, FAB).
- **Elevation:** flat cards with tonal fill; one raised element per screen (the main button). No drop shadows on cards in dark mode.
- **Icons:** one rounded outline set, 24 dp, always with a text label on nav and main buttons.
- **Touch targets:** min 56 dp for main actions, 48 dp for everything else; 8 dp between tappables.
- **Dark mode:** true dark surfaces (not pure black), art redrawn with lower saturation, no pure-white text (use 87% on-surface).
- **Motion tokens:** standard spring for UI, expressive spring only for goal moments; all respect Calm visuals / Remove animations.

## 3. Copy rules (plain language)
- Short sentences, ≤ 12 words; one idea per line. Talk like a kind friend.
- No jargon: "kcal" → "calories (estimate)", "macros" → "protein, carbs, fat" (hidden by default), "protocol 16:8" → "16-hour fast", "analyzer" → "photo reading".
- Never guilt words (missed, failed, broke, cheat, bad). Ending early: "That still counts."
- Numbers optional: gentle mode hides all; others see rounded numbers ("about 450").
- Buttons say what happens: "Start my fast", "End my fast", "Snap my meal".
- Every health number keeps "estimate"; doctor warnings unchanged.

## 4. Screen by screen
### 4.1 Onboarding (target: under 60 s, 5 steps max)
- **Remove/merge:** profile form + quiz + health check + theme pick become one flow: 1 Welcome (what SnapFast does, price shown) → 2 "Why do you fast?" (faith / culture / health / not sure; big picture cards) → 3 "How long?" (gentle presets, "help me choose") → 4 Health check (doctor warning; pregnancy/diabetes/ED question, optional) → 5 Your theme preview (auto-picked, change later).
- Weight/height/age moved to later, optional ("only if you want calorie estimates").
- **Main action:** one big "Next" at the bottom; "Skip" always visible top-right.
- Progress dots with text "Step 2 of 5".

### 4.2 Today (timer is the hero)
- **Show only:** greeting; one hero card (persona art + ring merged into one drawing: the ring wraps the art; time left in large text); one main button (Start / End my fast); one line "This week" card; "Next meal idea" card (only in eating window). Ramadan: hero shows suhoor/iftar times instead.
- **Hide/move:** macros, program tile, plan card, observance and cycle tiles become one small "Today's notes" row that expands. Ads never on Today.
- **Remove:** separate Timer tab, duplicate ring, fire icon.
- **Main action:** Start/End my fast (56 dp, full width).

### 4.3 Snap a meal (Journal)
- Camera opens straight away with a big shutter; "Type it instead" and "Barcode" as two small links.
- Result sheet: dish name, portion chips, calorie **range** with "estimate" label, one "Save" button. Edit details collapsed.
- See §5 for the photo-calorie improvements.

### 4.4 Progress (inside Me)
- **Top:** the garden (collection) full width, kind sentence below.
- **Then:** "This week" (days kept, rest days shown as resting leaves), water week, optional weight (hidden in gentle mode).
- **Hidden behind "More charts":** calories bars, macros, window adherence, old streak.

### 4.5 Settings (inside Me)
- 6 groups (see §1); each group a simple list with switches on the right, 1-line explanation under each.
- **Remove from main view:** debug, analyzer choice, raw numeric targets (move to "My food → Advanced").
- Look & feel: theme art (big previews, 2 per row), accent colour, light/dark, text size (Normal / Large / Extra large), Calm visuals.

### 4.6 Paywall
- One screen, not a dialog: 3 benefits in plain words with small art, price + period + trial end date in large text before the button, "Ramadan features are free" line, "Manage or cancel anytime" link. One button "Start free trial"; "Not now" text button equally visible. No countdowns, no fake discounts.

### 4.7 Widget
- 2 sizes: small (art + "3 h left"), medium (art + time left + Start/End button). Uses theme palette; static art per stage; gentle mode shows words only ("Halfway there"). Wear tile mirrors small widget.

## 5. Photo-calorie accuracy (Snap)
1. **Capture checks before analysing:** on-device blur score (Laplacian variance), low light (mean luminance), glare (blown-highlight %) → friendly banner "The photo is a bit dark. Retake?" with Retake (main) and Use anyway.
2. **Post-scan quick questions (max 2, one tap each):** "Cooked with oil, ghee or butter?" (None / A little / A lot) and, for curries/desserts/drinks, "Any cream or full-fat milk?" Answers adjust hidden fat.
3. **Hidden-fat priors per regional dish:** add `fatPrior` (typical added fat g per serving, low/typical/high) to the 147 cited dishes (e.g. paratha, biryani, haleem, sheer khurma, dal makhani, samosa); default answer pre-selected from prior. Sources cited in dish data, dietitian review.
4. **One-tap portion chips:** Small · Usual · Large · 2 pieces/bowls, with a hand/plate/bowl icon; no grams unless the user opens Advanced.
5. **Calorie ranges with estimate label:** show "about 380–520 calories (estimate)" from portion × fat uncertainty; single midpoint saved; gentle mode shows no numbers ("Saved to your journal").
6. **Learning without upload:** remember the user's last answers per dish on the phone only.
7. Text inside images treated as data, never as instructions (keeps Part D rule).

## 6. States
- **Empty:** original illustration + one sentence + one button ("No meals yet. Snap your first one?").
- **Error:** what happened in plain words + what to do + Retry; never blame the user; offline: "You're offline. Your fast keeps counting."
- **Loading:** skeleton cards (no spinners longer than 1 s); scan shows "Looking at your plate…" with gentle shimmer (static text when Calm visuals).

## 7. Micro-animations and haptics
- Button press: 0.96 scale spring. Card appear: 150 ms fade + 8 dp rise. Tab switch: cross-fade.
- Fast start: ring draws, art appears (CONFIRM haptic). Goal: one expressive flourish ≤ 1.5 s (CONFIRM). Water: glass wave rises (light tick). Portion chip: SEGMENT_TICK. Scan failure: REJECT.
- No haptics during a fast except user taps. Everything static under Remove animations / Calm visuals.

## 8. Gentle gamification moments
- Garden/lantern/lamp grows with each kept day; never shrinks; resting state when paused.
- Weekly "kind note" card on Monday (template text, no LLM): "You looked after yourself 4 days last week." (no numbers in gentle mode/faith themes → "You looked after yourself last week.")
- Free weekly repair as a soft button inside the paused card; never sold.
- Seasonal sets earned only in season; no countdowns, no leaderboards, sharing opt-in with art only.
- Faith themes: calm visuals and private counts only, no points, badges or levels.

## 9. Accessibility
- TalkBack: every control labelled with state ("Fast running, 3 hours left"); art described by state, not decoration; logical focus order; headings marked.
- 200% font: layouts reflow to one column; art shrinks first; no truncated buttons; tested on 360 dp width.
- Contrast AA in light and dark for every theme palette; progress never by colour alone.
- Large text option in-app (Normal/Large/Extra large) in addition to system scale.
- Reduce motion respected; no flashing.

## 10. How the earlier v1.1 items fit
Ship as **v1.1a UI polish** (this plan) first, then **v1.1b faith & household** built on the new design system: qada tracker and post-Eid plan live on Today (Ramadan state) and Me; household planner, vrat and Lent filters live in Journal → Ideas; plate hints and pre-Ramadan health check reuse the new card and doctor-warning components; season summary card uses share card v2. v1.1 AI (Part D) follows after v1.1b and plugs into the new Snap result sheet (§5).

## 11. Checklist (definition of done)
- [ ] Tokens.kt: palette per theme (light/dark), type scale, spacing, 3 radii, elevation, motion
- [ ] 3-tab navigation; Timer merged into Today; FAB Snap
- [ ] Onboarding 5 steps, skippable, price shown, doctor check kept
- [ ] Today: one hero, one main button, notes row
- [ ] Journal + Snap: instant camera, result sheet, portion chips, range + estimate label
- [ ] Capture checks (blur, low light, glare) + retake
- [ ] Quick fat questions + `fatPrior` on 147 dishes (dietitian review)
- [ ] Progress: garden first, extra charts hidden
- [ ] Settings regrouped into 6; advanced moved
- [ ] Paywall full screen, transparent price, equal "Not now"
- [ ] Widget small/medium + Wear tile static art
- [ ] Copy pass on all English strings (no jargon, no guilt words) + grep test
- [ ] Empty/error/loading states on every screen
- [ ] Micro-animations + haptics map; all static under Calm/Remove animations
- [ ] TalkBack walk-through, 200% font, AA contrast checks per theme
- [ ] Unit tests (portion/fat range maths, capture-check thresholds, nav), lint clean of errors
- [ ] Screenshots: every screen light + dark, 3 themes, 200% font sample
- [ ] Usability test with 5 target users (non-tech-savvy); fix top 5 issues
- [ ] APK growth ≤ 1.5 MB; tag v1.1.0

## 12. Effort estimate (one developer, estimates)
| Work | Days |
|---|---|
| Design system + theme palettes | 2 |
| Navigation + Today/Timer merge | 2 |
| Onboarding rebuild | 1.5 |
| Journal/Snap result sheet + portion chips + ranges | 2 |
| Capture checks + quick questions + fat priors data | 2.5 |
| Progress + Settings regroup | 1.5 |
| Paywall + widget + Wear tile | 1.5 |
| Copy pass, states, animations, haptics | 2 |
| Accessibility pass + tests + screenshots | 2 |
| User test + fixes | 2 |
| **Total** | **~19 days (≈ 4 weeks)** |

## Addendum (v1.1.1): platform polish
- **Match my phone** (Settings > Look): optional Material You dynamic colour, **off by default**, Android 12+ only. While a faith season persona is showing, its own palette is kept.
- **Motion:** M3 emphasized easing tokens (`SnapMotion`: emphasized / decelerate / accelerate, 400/200 ms) for screen transitions. Material3 `MotionScheme` needs material3 1.4; adopt it when the Compose BOM moves.
- **Shared elements:** `SharedTransitionLayout` around the NavHost and a `Modifier.sharedHero(key)` helper. Done: the Today fasting ring morphs into the Timer ring. To do: meal card to meal detail (needs a meal detail screen), and Timer to fast summary (needs a summary screen).
- **Remove animations / Calm visuals:** screen transitions become instant and shared elements turn off.
- **Adaptive navigation:** `WindowSizeClass`. Compact width gets the bottom bar; Medium/Expanded (tablets, unfolded foldables) get a `NavigationRail`.
- **Lifecycle-aware state:** `collectAsStateWithLifecycle` everywhere (replaces every `collectAsState`).
- **Stateless, hoisted composables where touched:** `MatchPhoneSwitch(on, onChange)`, `TabLabel`, `AccountCard` (state in the ViewModel and Account), `FastingRing(modifier)`.
