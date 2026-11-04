# SnapFast deep UI audit (v1.1.1) and v1.2 plan

Status: **audit only, nothing implemented.** Screens were rendered on the JVM with Robolectric + Roborazzi (no emulator) at 411x891 dp, 2x, in light and dark:
`./gradlew :app:testDebugUnitTest --tests '*AuditShots*'` writes `docs/audit/NN_screen_{light,dark}.png`.
Harness note: Snap result and Paywall are rendered as standalone composables (no nav bar). The white strip under the dark Snap result comes from the harness, not the app.

References (principles only, nothing copied): Material 3 motion physics (spring schemes: spatial vs effects, default/fast/slow), Material 3 Expressive (emphasized type styles, shape library and morphing, "break the shape pattern to draw attention"), Material 3 typography and shape pages (m3.material.io).

---
## 0. What is wrong overall (the five root causes)
1. **No icon language.** The app uses 69 different stock Material icons, half Filled (54 uses) and half Outlined (44 uses), next to hand-drawn Canvas art. The strokes, weights and fill styles don't match, and there is no theme colour in the icons. Nav icons look generic, and Journal uses "add a photo", which is the wrong meaning.
2. **Flat hierarchy.** Almost every block is the same beige rounded card, the same size, in the same order. Nothing tells the eye "this matters most" except the hero. Secondary content (the season notice, the rest-day switch, the ad) gets as much weight as the main content.
3. **Growth is described, not shown.** The garden, collection and week are mostly *text* ("Your first fast of 12 hours or more plants the first leaf", "0 days kept this week"). Empty states show nothing to look forward to, and "0" reads like failure.
4. **Muddy colour.** Mint containers sit with a green-to-rust ring gradient and peach and coral cards. In dark mode the rust/brown cards (onboarding) are heavy, and the surfaces are one flat grey-green with no tonal steps. Tertiary rust is overused.
5. **Type has no voice.** Plus Jakarta Sans everywhere, in mostly 2 weights. The key numbers (6:29 on Today) use Title-ish sizes inside a 270 dp ring. There is no display face and no emphasized moments.

---
## 1. Per-screen findings (what I see) and fixes

### Today (`01_today_*`)
Problems seen:
- The hero is a mint rectangle with a ring that runs green to **rust**. The gradient passes through brown and looks muddy, especially in light mode.
- "Fasting" above the ring repeats what the ring already says. The greeting line "16:8 — 16h fast, 8h eating" is grey metadata in the most valuable spot.
- The time **6:29** is too small for the hero, about 28sp in a 270 dp ring. The sunrise art is small, flat and generic, and squeezed between the label and the time. "Sunrise · Halfway there" is cramped.
- The main action **"End my fast" is an outlined button**, weaker than the cards below it. The plan said one filled main button.
- The **"Autumn leaves" season notice takes about 25% of the first screen**, above the user's own data. It's a one-off announcement styled as permanent content.
- "This week" is cut off at the fold, and the water and nourish tiles are below the fold, so the first screen shows nothing to act on except End.
- Bottom bar: default icons, no visible active-indicator pill at this contrast, and labels in a light weight.

Fixes:
- **Hero 2.0:**
  - A full-bleed soft gradient surface (section 4.2) with no card edge.
  - The ring becomes a single-hue tonal ring (primary to primaryContainer), with the stage marks as small glyph beads.
  - The time is Display (48 to 56sp, tabular figures). One line under it: "until your eating window".
  - The persona illustration grows to about 140 dp and sits *behind* the time at 20% opacity, or inside the ring.
- **Filled main button** (56 dp, full width, primary). A secondary text link: "Adjust".
- The **season notice becomes a dismissible 56 dp banner chip**, shown once, under the hero.
- **Above the fold:** hero, main button, then one "Today strip" with water, meals and the week as three compact tappable rings or tiles.
- Greeting with a date chip ("Thu, 5 Nov") and the persona's name. Move the plan text into the strip.

### Timer (`02_timer_*`)
Problems seen:
- **The Timer is unreachable.** No tab or button links to the `timer` route since v1.1.
- The ring touches the top edge. There's no app bar or back. The time format (06:29:59) doesn't match Today's (6:29).
- The art is duplicated *below* the ring.
- **"Does this break my fast?" is a cloud of 12 identical outlined chips.** It's visually noisy and has no answers until tapped.

Fixes:
- Tapping the Today ring opens the Timer (the shared-element ring already exists).
- Top app bar with Back and the plan name. One time format everywhere, with seconds shown only in the Timer.
- **A stage timeline:** a horizontal stepper with 5 stage glyphs (section 2), the current one highlighted, and a gentle text line.
- "Does this break my fast?" becomes a search field with 4 popular answers shown as rows with a glyph and Yes/No/Depends badges.

### Journal (`03_journal_*`)
Problems seen:
- The title says **"Add food"**, not Journal. There's **no journal**, meaning no list of past days or meals.
- 4 small tabs (Photo / Barcode / Search / My foods) with tiny icons.
- "Free scans today: 0 / 3" is a quota counter at the top, which feels like a paywall.
- About 70% of the screen is empty.

Fixes:
- **Journal = a timeline:** day headers, meal photo thumbnails (rounded 20), glyph and time, and a gentle summary. In gentle mode there are no numbers, just a word ("light", "hearty").
- A floating **"Snap a meal" extended FAB** (camera glyph), with Barcode/Search/My foods in a bottom sheet.
- The quota moves into the sheet and appears only once the user reaches the limit.
- The empty state gets an illustration: an empty plate with a sprout, and the line "Your first snap starts the story".

### Snap result (`04_snap_result_*`)
Problems seen:
- **No photo thumbnail.** The dish name is raw text.
- The range "About 490 to 870 calories (estimate)" wraps onto 3 lines and is very wide.
- The portion chips wrap badly ("Two servings" is alone on a second row).
- **No visible Save / Log button** in the quick view. Big empty area.

Fixes:
- A result card with:
  - the photo at the top (16:10, radius 20), the dish name in Headline, and a confidence glyph
  - the range as a **soft bar** with a mid tick, labelled "about 680" in big type, and "490–870" small
- A 4-segment **segmented button** for portion, and a 4-segment one for fat.
- A sticky bottom **"Log meal"** filled button, with "Edit details" as a text button.

### Me / garden (`05_me_garden_*`)
Problems seen:
- "Your garden" is **text only, with no garden**.
- "0 days kept this week", "0 in your collection" are zeros that feel like failure.
- The rest-day switch is buried inside the stats card.
- Water is a 1 dp line plus two drop chips.
- The "Plans, lessons & badges" outlined button and the "More charts" link look like footnotes.
- **An ad placeholder still shows on Me.**

Fixes:
- A **garden scene card** (section 3) as the Me hero, with a planted empty-state pot from day 0.
- The week becomes 7 dots (seed, sprout, leaf) with no numbers.
- Rest day becomes a chip action "Rest today".
- Water becomes a glass illustration that fills.
- "Album", "Reflection" and "Plans" become 3 big glyph tiles.
- Remove the ad from Me (or move it to one spot below the fold for free users).

### Settings (`06_settings_*`)
Problems seen:
- Six identical collapsed beige bars, **no icons and no summaries**. Half the screen is empty.
- There's no sense of who you are: no profile, plan or persona header.

Fixes:
- A profile header (persona avatar, plan and premium badge).
- Grouped list rows, each with a duotone glyph, a title and a one-line summary ("16:8 · reminders on"), opening a sub-page instead of accordions.
- The account card at the top when configured.

### Onboarding (`07_onboarding_*`)
Problems seen:
- It says "Step 1 of 3" (the plan says 5).
- The three value cards are mint, peach and coral: **three unrelated hues**. In dark mode they become heavy brown and rust slabs.
- The icons are small glyphs in white circles of different weight.
- The gentle-mode switch is wedged above Next.
- There's no illustration.

Fixes:
- 5 steps with one illustration per step, a big display headline, and value rows using duotone glyphs on one tonal surface.
- The gentle mode choice becomes its own step ("How should we talk about numbers?") with two picture cards.

### Paywall (`08_paywall_*`)
Problems seen:
- It's a dialog, not full screen.
- **Bug: the "Ramadan features are always free" row is clipped and overlapped by the price card.**
- The price card is dense 12sp text.
- "Not now" (outlined) and "Restore purchases" (text) are misaligned.
- The hero gradient goes mint to peach and to orange-brown in dark mode.

Fixes:
- A full-screen sheet with a hero illustration and 4 benefit rows using glyphs.
- One plan card with a clear trial timeline (today, reminder on day 5, billing on day 7).
- The CTA, with "Not now" as a text button in the top bar and Restore in the footer.
- Fix the clipping (fixed heights replaced by wrap content).

---
## 2. Original icon set spec: "SnapFast Petal" (about 30 icons)
Our own `ImageVector`s, drawn in code (`ui/icons/Petal.kt`). They are not traced or adapted from any icon pack.
- **Grid:** 24 dp with a 2 dp live-area padding (20 dp keyline). Main shapes are circle Ø18, square 16 and portrait 14x18.
- **Stroke:** 1.75 dp, round caps, round joins. Corners have a minimum 2 dp radius. No sharp ends.
- **Duotone:**
  - Layer A is the stroke, in `onSurfaceVariant` (or `primary` when selected).
  - Layer B is a soft fill blob in `primary` at 18% (or `primaryContainer`), offset 1 dp down-right. This is the signature "petal" shadow.
  - Selected state: the fill goes to 100% `secondaryContainer` and the stroke to `onSecondaryContainer`.
- **Sizes:** 24 (default), 20 (dense), 32/40 (tiles and empty states, stroke scaled to 2/2.25).
- **API:** `PetalIcon(Petal.Timer, contentDescription, selected)`, drawn with two `Path`s. Faith-neutral shapes only (no religious symbols). The crescent glyph is a *moon phase* used for night-time and evening meals, not a symbol.
- **List:**
  - Navigation: today (sun-disc over horizon), journal (open book with leaf bookmark), me (pebble person), timer (hourglass with rounded bulbs), garden (pot + sprout).
  - Food: camera-snap (rounded camera with spark), barcode, search, my-foods (heart bowl), meal (bowl + steam), water (glass with wave), coffee/tea (cup), dates/fruit (generic drop-fruit).
  - Fasting stages: seed, sprout, leaf, bloom, fruit (the 5 timeline stages).
  - Status: rest-day (cloud with Z), reminder (bell with rounded clapper), streak-safe (shield-leaf), repair (watering can), reflection (journal with pen), album (stacked cards), season (falling leaf), celebration (soft burst).
  - Utility: settings (rounded gear, 6 teeth), privacy (lock with leaf keyhole), backup (cloud with arrow), account, premium (petal star), plus/close/chevron/info.
- **Accessibility:** every icon has a content description, or is decorative (null) only next to a text label. 3:1 contrast for the stroke layer.

## 3. Gamification redesign (calm, no guilt)
- **Growth visuals per theme** (Compose Canvas, original):
  - Sage: a **garden** that grows one plant part per kept fast.
  - Sand: a **lantern string** that lights one lantern per kept day (decorative paper lanterns, no religious motifs).
  - Rose: a **teacup shelf**.
  - Ocean: a **shell shore**.
  - Indigo: a **night sky** with constellations (plain stars, no symbols).
  - Lavender: a **pressed-flower book**.
  - Each one is a single scene that only ever grows.
- **Milestone celebrations (gentle):**
  - On 1st fast, 7 kept days, 30 days, first rest day and first reflection, show a 1.2 s bloom animation (effects spring), one soft haptic (`CONFIRM`), an optional chime (off by default, in-app volume), and a kind line ("Your garden has a new leaf").
  - No confetti blasts, no "streak lost".
  - Calm visuals or Remove animations gives a static card and no sound.
- **Collection album:** every item earned (leaf, lantern, shell) is a card with date and note, in a grid with seasonal pages. Missed days never remove anything. The weekly repair stays free (1/week, never sold).
- **Weekly reflection** (Sunday evening, optional): 3 tap questions (energy, mood, what helped), then a hand-drawn recap card with the week's 7 dots and the new items, which can be shared (share card v3). No scores.
- **Seasonal sets:** Autumn leaves, Winter frost, Spring blossom, Summer shells. Items earned in a season keep that look. The announcement is a small banner (not a card), shown once.
- **Faith modes** (Ramadan, Lent, Navratri, Ekadashi etc.): **no points, no counts, no badges**. Only a calm companion line and the regular garden. No holy imagery anywhere. Doctor warnings are unchanged.
- **Gentle mode:** never shows numbers. Progress is described in words and pictures only.
- **Haptics map:** start fast = light tick, end fast = confirm, item earned = two soft ticks, error = none (text only).

## 4. Elegance
### 4.1 Typography pairing (free OFL fonts)
- **Display / numbers:** **Fraunces** (OFL, variable: soft optical size, "WONK" off), for greetings, hero time and milestone titles. Tabular figures for timers. Alternative if size matters: **DM Serif Display** (OFL).
- **UI / body:** keep **Plus Jakarta Sans** (OFL, already bundled) for everything else. Noto for Arabic/Devanagari/Tamil as now.
- Scale: Display 48/56 (Fraunces 500), Headline 28 (Fraunces 500), Title 22 (Jakarta 600), Body 18/16 (Jakarta 400), Label 14 (Jakarta 600, +0.2 tracking).
- Use one *emphasized* moment per screen (an M3 Expressive principle).
- Budget: subset Latin-only Fraunces to about 120 KB.

### 4.2 Colour, gradients, soft surfaces
- One hue family per theme. Containers come from tonal steps of the seed (surfaceContainerLow → High), not from unrelated pastels. Tertiary only for one accent per screen.
- Hero gradient: `primaryContainer` → `surface` at 160°, 2 stops, plus a 6% noise texture (Canvas) for a paper feel. Dark mode: `surfaceContainerHigh` → `surface`, with a soft glow behind the ring.
- Cards: no outline, radius 20, surfaceContainerLow, 0 elevation. Group related items in one card. 24 dp gaps between sections and 12 dp inside.

### 4.3 Illustration style
Flat-soft shapes from overlapping circles and blobs, 2 to 3 tones from the theme scheme, one highlight, no outlines (this contrasts with the stroked icons), and gentle 6 to 10° tilts. No faces on food, and no religious symbols or figures.

### 4.4 Motion specs (M3 physics)
- **Spatial springs** (position/size/shape): default (damping 0.9, stiffness 380), fast (0.9 / 1400), slow (0.9 / 200). **Effects springs** (colour/alpha): damping 1.0.
- Hero ring progress: slow spatial. Tab switch: fade-through 200 ms. Today→Timer ring: shared bounds, default spatial. Meal card→detail: container transform. Sheet: fast spatial.
- Celebration bloom: scale 0.8→1 plus alpha, slow spatial, once. Shape morph on the main button press (pill → rounded square 12).
- Remove animations or Calm visuals switches all of this to instant or static.

---
## 5. v1.2 priority list
| # | Item | Why | Size |
|---|---|---|---|
| P0 | Fix the paywall clipping, make Timer reachable from the ring, remove the ad from Me, filled main button on Today | Visible bugs | S |
| P0 | Petal icon set (30 ImageVectors) and `PetalIcon`, used for nav, settings and stages | Biggest elegance gap | M |
| P0 | Today hero 2.0 (gradient, single-hue ring, Display time, season banner chip, Today strip) | First impression | M |
| P1 | Fraunces + Jakarta pairing, tonal surfaces, gradient tokens | Voice | S |
| P1 | Garden scene card plus per-theme growth scenes (6), empty state from day 0 | Gamification core | L |
| P1 | Journal timeline + Snap FAB + result card with sticky Log button | The Journal tab is not a journal today | M |
| P1 | Gentle milestone celebrations + haptics map (+ optional chime) | Delight | S |
| P2 | Collection album + seasonal pages | Long-term motivation | M |
| P2 | Weekly reflection + share card v3 | Retention without guilt | M |
| P2 | Settings list with sub-pages + profile header | Clarity | S |
| P2 | 5-step illustrated onboarding, full-screen paywall | Conversion | M |
| P3 | Motion polish (meal card container transform, shape morph), medium widget | Polish | S |

Guardrails for all v1.2 work:
- APK growth of 1.5 MB or less (fonts subset, vectors in code).
- English-only new strings.
- TalkBack labels on all art.
- Calm visuals / Remove animations give static art.
- No points in faith modes, no holy imagery.
- Missed days never shrink the collection.
- Re-run `AuditShots` after each item and compare the PNGs.
