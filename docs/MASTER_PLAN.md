# SnapFast master build plan (v0.9 → v1.3)

Written 1 Nov 2026 (Asia/Dubai). Docs only; no app code changed. Sources are numbered at the end ([n]). Anything marked **(estimate)** is my judgement, not sourced. Effort: S ≈ under 2 days, M ≈ 3–7 days, L ≈ 2+ weeks for one developer **(estimate)**.

Baseline (from CHANGELOG.md): v0.8.0 shipped cycle-aware fasting, Navratri/Ekadashi/Lent/Great Lent days, unified streak (consecutive days with a ≥12 h fast). v0.9.0 entry lists the quiz, food preferences/exclusions, My foods, regions (147 cited dishes), welcome promise cards, regional pricing tiers in code; Health Connect menstruation import removed.

---

## Part A — Animation, theming and gamification analysis

### A1. Principles (apply everywhere)
1. **Respect Remove animations.** Android's "Remove animations" sets ANIMATOR_DURATION_SCALE to 0; Compose 1.2+ applies it automatically via MotionDurationScale [1][2]. Lottie shows its first frame, which may be empty, so ship a static end-state image instead [3]. Every animated moment below has a static equivalent.
2. **Ambient motion must be pausable.** WCAG 2.2.2 (Level A): motion that starts automatically, lasts >5 s and sits next to other content needs pause/stop/hide [4]. The fasting-ring glow, garden sway, lantern flicker loop: stop after one cycle or offer "Calm visuals" toggle. WCAG 2.3.3 (AAA): interaction-triggered motion should be disable-able [5].
3. **Motion tokens.** Use M3 Expressive springs: *expressive* scheme for hero moments (goal reached, plant flowering), *standard* for utilitarian UI; spatial springs for position/size, effects springs (no overshoot) for colour/opacity; fast for small components, slow for full-screen [6][7].
4. **Haptics.** Use HapticFeedbackConstants (CONFIRM, REJECT, TOGGLE_ON/OFF, SEGMENT_TICK) through View/Compose; no VIBRATE permission, honours user settings; subtle for frequent events, stronger for important ones [8][9][10].
5. **Gentle gamification science.** Intact logged streaks raise engagement; broken ones lower it, more so when people blame themselves; letting users repair a streak softens that [11][12]. Streaks/reminders can create fragile dependence [13]. Expected tangible rewards undermine intrinsic motivation; positive verbal feedback increases it [14]. Gamified health apps show small benefits [15]. → No resets, repair allowed, kind words over points, nothing contingent for worship.
6. **Originality.** All artwork drawn from scratch by SnapFast. Inkscape output belongs to its creator (GPL covers the software only) [16]. Lottie-android is Apache-2.0 [17]. No stock packs, no tracing of other apps' art.
7. **Size and battery.** Google found each +6 MB of APK size lowers install conversion ~1%, with a stronger effect in India/Brazil [18]. Lottie adds ~287 KB uncompressed [3]. Masks/mattes are Lottie's biggest performance cost [3].

### A2. Technology choice per animation
| Use | Recommendation | Why |
|---|---|---|
| Fasting ring, water glass wave, bubbles, crescent fill, diya flame | **Compose Canvas** with springs | No extra dependency; follows MotionDurationScale automatically [1]; parameter-driven (progress 0–1) |
| Small icon morphs (check, play/pause, leaf pop) | **AnimatedVectorDrawable** | Runs on RenderThread, faster than main-thread rendering [3] |
| Plant growth sequence, seasonal set unlock (complex illustration) | **Lottie** (only if Canvas is too hard), no masks/mattes, ≤50 KB JSON each **(estimate)** | Designer-friendly; keep masks out [3] |
| Widget (Glance) | Static images per stage | Glance widgets aren't animation surfaces; refresh is periodic (current widget refreshes every 15 min per v0.3 changelog) |
| Wear tile | Static stage image + text; at most a simple tween | Tiles allow only limited animations (up to four elements simultaneously) and may disable them; keep info visible statically [19] |
| Notifications | No animation; small static icon | — |

### A3. Personas → theme sets (picked from quiz; changeable in Settings)
| Persona | Visual metaphor | Fast progress | Goal reached | Colour notes | Avoid |
|---|---|---|---|---|---|
| Plant-based / vegan | Seed → sprout → leaves → flower | Plant grows with ring progress | Flower opens; leaf added to garden | Greens, earth | Meat/dairy imagery |
| Vegetarian | Kitchen herb pot (basil, mint) | Herb grows | Herb sprig added to window box | Warm greens | Eggs/meat imagery |
| Jain | Simple lotus pond line art (non-religious motif), or abstract sun-arc | Arc moves; water ripples | Ripple circle completes | Soft white/ivory with gold accent (test: white = mourning in parts of India [20]) | Root vegetables, insects, any Tirthankara or temple imagery |
| Keto / high-protein | Energy "battery" stack or mountain path | Steps up the path | Summit flag | Slate, teal | Body-shape imagery |
| Ramadan | Lantern (fanous) glow; crescent fills nightly | Lantern brightens toward iftar | Soft glow, "May your fast be accepted"-style text only after scholar review | Deep blue, gold; green is significant in Islam [20] — use thoughtfully | Points, levels, Kaaba, mosque silhouettes, Qur'an script, calligraphy of sacred names |
| Navratri / Ekadashi | Diya flame grows; rangoli-style geometric pattern fills (abstract) | Flame grows | Pattern completes | Saffron/red are auspicious [20] | Deity images, Om, swastika, temple; points for vrat |
| Lent / Great Lent | Olive branch or candle-light window (abstract) | Light widens | Branch leaf | Purple/neutral | Crosses, saints, icons |
| Yom Kippur | **Not themed.** Show the plain timer only; optional neutral "Day of fasting" label if user selects it | — | — | — | Any imagery; no gamification. Only add after a rabbi review (estimate: low demand in launch markets) |
| Health / weight | Rising bubbles through stages | Bubbles drift up | Gentle bubble burst | Blues | Scales, "burn" fire imagery, body silhouettes |
| PCOS / cycle-aware | Moon-phase-like arcs (not tied to religion) or tide | Tide rises | Shell on shore | Rose/lavender (not pink by default) | Fertility predictions |
| Beginner | Sunrise over hills | Sun rises | Full sun | Warm | Overwhelming stats |
| Water (all) | Glass fills with wave | Wave on each log | Glass sparkles once | Aqua | — |

### A4. Every app moment
| Moment | Animation (default) | Reduce Motion | Haptic | TalkBack text (needs translation) |
|---|---|---|---|---|
| Onboarding / quiz | Cards slide with standard spatial spring; theme preview cross-fades | Instant swap | SEGMENT_TICK on answer | "Question 2 of 7" |
| Fast start | Ring draws from 0, persona object appears (seed, unlit diya) | Static start state | CONFIRM | "Fast started at 8 pm. Goal 16 hours." |
| Stage change | Persona grows one step; small label chip | Image swaps | none (avoid buzz during fast) | "Now about 12 hours. Stage: …" |
| Goal reached | Expressive slow spatial spring: flower opens / lantern glows / bubbles burst (≤1.5 s, once) | Final image + text | CONFIRM | "Goal reached. 16 hours." |
| Early break | Calm fade; plant stays at current size; "Ending early is okay" | Text only | none | "Fast ended at 11 hours. That still counts." |
| Water log | Glass wave rises | Level jumps | TOGGLE_ON (light) | "Water 5 of 8 glasses" |
| Meal photo scan | Shimmer on photo while analysing; result sheet slides up | Progress text | CONFIRM when matched; REJECT if not found | "Found: idli, 2 pieces, estimate" |
| Streak pause | Garden/lantern dims slightly with a "paused" chip; never wilts or breaks | Chip only | none | "Your garden is resting." |
| Streak repair | Leaf/light returns with a soft spring | Instant | CONFIRM | "Repaired. One repair left this week." |
| Seasonal event | One-time intro card; seasonal item added to collection | Static card | CONFIRM | Event name |
| Empty states | Illustrated, static (already in v0.6) | — | — | Descriptive text |
| Widget | Stage image + time left | — | — | Content description |
| Wear tile | Stage image, progress arc | — | — | — |
| Notifications | Text only; no guilt words ("missed", "failed") | — | — | — |
| Share card | Static image of garden/lantern; no weight unless user adds it | — | — | — |
| Cycle rest day | Persona shows "resting" variant (plant with watering can) | Static | none | "Rest day. Being gentle counts." |

### A5. Gamification rules (v1.0)
- **Collections, not streak resets.** Replace the consecutive-day streak (v0.8 definition) as the hero metric with "fasts this week" and a collection count; keep the old streak visible only in Progress, optional. [11][12]
- **Pause and repair.** A missed day pauses; 1 free repair per week **(estimate: number to test)**. Repair is never paid. [11]
- **Rest days count** for cycle users and when the user marks sick/travel. 
- **Faith fasts:** no points, badges, levels or ranks for worship; only calm visuals and private counts the user asked for (e.g. qada remaining). 
- **Seasonal sets:** earned only by using the app during the season (Ramadan nights, Diwali lights, spring). No FOMO countdown timers **(estimate: avoids pressure)**.
- **Private by default:** no public leaderboards; sharing is opt-in, card shows art not body data.
- **Kind words over prizes** [14].

### A6. Accessibility checklist
- Remove animations on → all moments readable with static images [1][3].
- Ambient loops stop after one cycle or via "Calm visuals" [4].
- Colour contrast WCAG AA in light and dark (already a v0.4 rule, docs/THEMES.md); progress never shown by colour alone (add % or hours text).
- TalkBack: every animated element has a contentDescription with the state, not the decoration.
- Font scale 200%: persona art shrinks before text does.
- Haptics respect system setting [8].

### A7. Performance budget **(estimate)**
- Total new art + animation assets ≤ 1.5 MB in the base APK; seasonal sets downloadable later or bundled as vectors.
- Ring/persona frame time ≤ 16 ms on a low-end test device; persona animations stop when screen is off and when app is backgrounded.
- No Lottie on Today screen if Canvas version is possible.

---

## Part B — Releases

### v0.9 (in progress) — Personal plan
**Features:** personalization quiz; food preferences/exclusions (veg, vegan, Jain, halal preferred, no pork/beef/alcohol/egg, allergies); My foods; regions with 147 cited dishes; welcome promise cards; regional pricing tiers in code; Health Connect cycle import removed.
**Acceptance:** quiz skippable at every step; plan visible with "Why am I seeing this?"; exclusions remove matching dishes from ideas/plans; My foods in encrypted backup; no READ_MENSTRUATION permission in merged manifest.
**Screens:** Onboarding, Settings → Personalization, Search, Meal plans, Break-fast ideas, Paywall, Welcome.
**Data:** prefs (quiz answers, exclusions, regions), custom food table, dish tags.
**Strings for review:** all new v0.9 strings in 13 languages (LOCALIZATION_REVIEW.md).
**Expert review:** dietitian check of Jain/halal tag wording (estimate).
**Tests:** quiz → plan mapping unit tests; exclusion filter tests; backup/restore of custom foods; manifest permission check; TalkBack pass.
**Depends on:** v0.8 dish flags.

### v0.9.1 — Trust and safety (P0, before v1.0) — ✅ built 2026-11-01 (ED cap and helplines pending expert sign-off)
| Feature | Acceptance criteria | Screens | Data | Effort |
|---|---|---|---|---|
| Price transparency | Price, period and trial end date shown before any purchase button and before the quiz result paywall; Ramadan features listed as free | Paywall, Welcome | none | S |
| Trial-end reminder | Local notification 2 days before trial end (opt-out) | Notifications | trialEnd date | S |
| One-tap cancel | Settings → "Manage or cancel" opens Google Play subscriptions deep link | Settings | none | S |
| Eating-disorder safeguards | Optional onboarding question; "yes/unsure" → Gentle mode on, numbers hidden, no calorie targets, fast length capped (cap value set by clinician); no "over limit" warnings anywhere; country helpline list | Onboarding, Settings, Timer, Snap | edSafeguard flag | S–M |
| Privacy screen | "What leaves your phone" lists Gemini (only if key added), Play Billing, crash logs (opt-in) | Settings | none | S |
Evidence: billing complaints [21][22][23]; ED association [24][25]; privacy cases [26][27].
**Expert review:** clinician (eating disorders) for question wording, cap and helplines; lawyer optional for billing copy.
**Strings:** all new; helpline names/numbers per country must be verified by a native reviewer.
**Tests:** paywall shows price with Play test SKUs in 3 currencies; reminder fires at T-48h in test clock; deep link opens Play; ED flag hides all numbers on every screen (screenshot test); no calorie warning strings exist (grep test).

### v1.0 — Themes and gentle gamification
**Features:** persona theme sets (A3), all moments (A4), collections/pause/repair (A5), seasonal sets (Ramadan nights first), cycle rest days, share card v2, "Calm visuals" toggle, Reduce Motion statics, haptics map.
**Acceptance:** theme auto-picked from quiz and changeable; every animation has static fallback (tested with Remove animations on); no faith theme shows points/levels; missed day never decreases collection count; repair limited per week; APK growth ≤ 1.5 MB (estimate budget).
**Screens:** Today, Timer, Progress (garden/collection), Water, Snap result, Settings → Appearance, Share, Widget, Wear tile, Empty states.
**Data:** themeId, personaId, collection items (date, type, seasonId), repairsUsedWeek, restDays, calmVisuals flag. Migrate streak to "fasts this week" (keep old streak for history).
**Strings:** persona names, stage labels, TalkBack descriptions, rest/pause/repair copy, seasonal names — all 13 languages, native review; Arabic feminine forms.
**Expert review:** Islamic scholar (Ramadan visuals and wording), Hindu priest/scholar or community reviewer (Navratri/Ekadashi visuals), Christian Orthodox/Catholic reviewer (Lent), cultural colour check per region [20].
**Tests:** Remove-animations screenshot suite; TalkBack walk-through; 200% font; dark/light contrast; frame-time on low-end device; battery (screen off → animations stopped); widget/tile static images per stage; streak migration unit test.
**Depends on:** v0.9 quiz (persona), v0.9.1 ED flag (gentle variants).

### v1.1 — Faith and household (P1)
| Feature | Acceptance | Screens | Data | Effort | Review |
|---|---|---|---|---|---|
| Qada tracker | Count missed Ramadan days (manual, or suggested from user-entered period days); log make-up fasts with timer; countdown to next Ramadan; no rulings, "ask a scholar" | Ramadan hub, Timer | qadaOwed, qadaDone list | S | Scholar [28][29] |
| Household iftar/suhoor planner | Plan for N people from regional dishes; scale portions; log own plate; shopping list; gender-neutral copy | Meal plans, new Planner | householdSize, plan items | M | — [30][31] |
| Ramadan plate hints | Suhoor/iftar hints based on IDF-DAR principles (late suhoor; protein+fat at suhoor; water + 1–3 dates at iftar; limit sugary desserts), cited in-app as diabetes guidance | Ramadan hub, Break-fast ideas | none | S–M | Doctor [32] |
| Pre-Ramadan health check | Prompt: diabetes, pregnancy, medication → "talk to your doctor"; never scores risk | Ramadan hub | answered flag | S | Doctor [33][34] |
| Navratri/Ekadashi vrat filter | Vrat mode shows only allowed foods (sabudana, kuttu, singhara, rajgira, samak, fruit, dairy, nuts; no grains, lentils, onion, garlic, meat); user-editable rules; Ekadashi also no grains/pulses | Search, Ideas, Plans | vratRules per tradition, dish flags | M | Community reviewer [35][36][37] |
| Lent/Great Lent food filter | Orthodox strict days: no meat, dairy, eggs, fish; user-editable | Search | lentRules | S | Priest/reviewer [38] |
| Post-Eid transition | 2-week gentle plan after Eid; optional Shawwal fasts count | Today, Plans | plan state | S | Scholar (Shawwal wording) [39] |
| Private season summary card | End-of-Ramadan/season card, art only | Share | none | S | — [12] |
**Tests:** rules unit tests per tradition; date tests (Ramadan end → transition starts); qada counts never shown on share cards; health-check copy has no advice wording (review checklist).
**Depends on:** v0.9 dish flags/regions; v1.0 share card.

### v1.2 — Reach (P2)
| Feature | Evidence | Effort | Notes |
|---|---|---|---|
| Iftar–suhoor water spread and bedtime nudge | Sleep falls in Ramadan [40]; weight change partly fluid [41] | S | |
| Leftovers one-tap log | UAE Ramadan waste reports [42][43] | S | |
| Voice logging (on-device speech where available) | India voice growth [44] | M–L | audio stays on device |
| Lite mode (no animations, smaller assets) | APK size vs installs [18]; entry-level phones [45] | M | |

### v1.3 — Later (P3)
- PCOS information card only (mixed evidence [46][47]); doctor review.
- Private buddy/family sharing (needs backend design in docs/SOCIAL_BACKEND.md); no public feed.

### Not to build
Public leaderboards; points/levels for worship; deity or holy imagery; religious rulings; risk scores for fasting with diabetes [33]; fertility/ovulation predictions; extended/water-fast challenges; calorie "limit exceeded" alerts [25]; ad SDKs or data brokers [26]; open community feed; medical chatbot; copied artwork.

---

## Part C — Cross-release checklists
**Translator review (every release):** all new strings ×13 locales; Arabic feminine; Tamil by hand; religious terms (iftar, suhoor, qada, vrat, Ekadashi, Lent) checked by native speakers of that tradition.
**Expert sign-offs:** clinician (ED, v0.9.1), doctor (v1.1 plate hints, health check, PCOS card), Islamic scholar (v1.0 visuals, v1.1 qada/Shawwal), Hindu community reviewer (v1.0, v1.1), Christian reviewer (v1.0, v1.1 Lent).
**Release test checklist:** unit tests; Remove animations; TalkBack; 200% font; RTL Arabic; dark/light; low-end device frame time; offline (airplane mode); backup/restore; Play pre-launch report; Data safety form matches privacy screen.

## Sources
[1] https://developer.android.com/reference/kotlin/androidx/compose/ui/MotionDurationScale
[2] https://eevis.codes/blog/2022-12-12/android-animations-and-reduced-motion/
[3] https://github.com/airbnb/lottie/blob/master/android.md
[4] https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide
[5] https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions
[6] https://m3.material.io/styles/motion/overview/how-it-works
[7] https://m3.material.io/styles/motion/overview/specs
[8] https://developer.android.com/develop/ui/views/haptics/haptics-principles (same page as [9])
[9] https://developer.android.com/develop/ui/views/haptics/haptics-principles
[10] https://developer.android.com/reference/android/view/HapticFeedbackConstants
[11] https://academic.oup.com/jcr/article-abstract/49/6/1095/6572333
[12] https://knowledge.insead.edu/marketing/consumer-streaks-are-motivating-key-keeping-them-alive
[13] https://doi.org/10.1145/2851581.2892495
[14] https://pubmed.ncbi.nlm.nih.gov/10589297/
[15] https://www.thelancet.com/journals/eclinm/article/PIIS2589-5370%2824%2900377-8/fulltext
[16] https://www.inkscape.org/about/license/
[17] https://github.com/airbnb/lottie-android (licence shown on repo; Apache-2.0 not re-verified this round)
[18] https://medium.com/googleplaydev/shrinking-apks-growing-installs-5d3fcba23ce2
[19] https://developer.android.com/training/wearables/tiles/animations
[20] https://www.arian.com/en/insights/colours-in-visual-marketing/
[21] Fastic billing complaints (Reddit): see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[22] Simple billing complaints (Reddit): see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[23] Fastic reviews (Trustpilot): see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[24] https://pmc.ncbi.nlm.nih.gov/articles/PMC5700836/
[25] Calorie-tracking and ED symptoms study: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[26] Muslim Pro location data (Vice): see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[27] FTC order against Flo Health: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[28] Islamic Relief UK on Ramadan and periods: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[29] Menses Matters on fasting: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[30] Emirates 24|7, 2013 Ramadan cooking-time study: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[31] The National, 77% vs 16% cooking burden: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[32] IDF-DAR nutrition principles PDF: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[33] IDF-DAR 2021 guidelines: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[34] Diabetes Canada Ramadan guidance: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[35] News9 Navratri food rules: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[36] Times of India Navratri food rules: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[37] https://www.hinducalendar.today/ekadashi/ekadashi-food/ekadashi-fasting-food
[38] https://www.thyateira.org.uk/chapel/theorthodoxfaith/fasting/
[39] Shawwal fasts: not found this round, scholar to confirm: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[40] https://doi.org/10.1007/s11325-019-01986-1
[41] https://pmc.ncbi.nlm.nih.gov/articles/PMC6412279/
[42] Arab News, UAE food waste: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[43] Khaleej Times, Ramadan food waste: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[44] Think with Google India voice data: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[45] TelecomTalk, sub-₹10k phones: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[46] PCOS meta-analysis: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2
[47] PCOS RCT: see sources on the research Page https://cursor.com/canvas/store-39c1461e-0338-438c-a985-169ac3f1c15d/cc27fe79-8659-4e11-8713-e41b4ea3b3b2

---

## Part D — AI interaction features (added 1 Nov 2026, Asia/Dubai)

Today (v0.7.1+): food recognition is ML Kit + 396 dishes; Gemini vision is optional and **bring-your-own-key**. Everything below is a plan. Sources [A1]–[A24] are listed at the end of this part.

### D1. What users and competitors show
- **MyFitnessPal** has a Premium AI Coach grounded in the user's diary, goals and saved meals. It **cannot log food or change goals**, refuses off-topic questions, says answers are AI-generated and "not medical advice", and launched iOS-only, English-only in 6 countries [A1]. Meal Scan is Premium, English-only and treats suggestions as "a starting point, not a final answer" [A2]. MFP bought Cal AI (Mar 2026) [A3].
- **Fastic** advertises an AI chatbot ("Fasty"), a food scanner and a restaurant-menu scanner that suggests dishes for diets [A4].
- **Not found** in sources checked: any rival offering suhoor/iftar-aware, vrat-aware, or Jain-aware AI chat.
- **Accuracy evidence:** photo-only calorie estimates by general LLMs have large errors — GPT-4V ~55% mean absolute % error on Nutrition5k [A5]; ChatGPT-4 35.8% MAPE for energy, underestimating big portions [A6]; 26.9% mean nutrient error, underestimating weight in 76% of cases [A7]. → SnapFast must show ranges, ask for portion, and let the user correct.
- **Harm evidence:** NEDA's "Tessa" chatbot was taken down in 2023 after giving calorie-restriction and weighing advice to people who said they had eating disorders; a generative feature had been added without NEDA's approval [A8][A9]. → Freeze prompts/models per release; ED users get no numbers.

### D2. Feature list (ranked; priority and effort are my estimates)
| # | Feature | What it does | Pri | Effort | Where it runs |
|---|---|---|---|---|---|
| 1 | Meal chat after scan | Ask about the scanned plate: "Is this OK for suhoor?", "Vrat-friendly?", "Lighter swap?". Grounded in the dish record, user's exclusions, diet, fast window | P1 | M | Cloud (Flash-Lite) |
| 2 | Scan clarifier | AI asks 1 question when unsure (portion, oil, rice vs roti) instead of guessing | P1 | S | Cloud |
| 3 | Voice logging (English) | "Two idlis and sambar" → parsed items → user confirms | P2→P1 | M | On-device speech [A12] + parse on Nano if available, else cloud |
| 4 | Gentle coach check-ins | 1 short message at fast start/end or iftar; knows cycle phase, goal, Ramadan times; template + AI wording | P1 | M | On-device Nano where available; templates otherwise |
| 5 | Pantry / fridge → iftar or suhoor ideas | Type or photograph ingredients → 3 ideas from regional dishes that fit diet/vrat rules and household size | P1 | M | Cloud |
| 6 | Weekly kind reflection | Sunday summary: what went well, one small idea; no weight unless user opts in; no comparison | P1 | S | Cloud (batch) or Nano |
| 7 | Menu helper (eating out) | Photo of menu → dishes that fit exclusions; same as Fastic feature [A4] | P2 | S | Cloud |
| 8 | Label explainer | Photo of packaged-food label → plain words + "contains" flags for user's exclusions | P2 | S | Cloud |
| 9 | "Explain this" | Tap any stage/number → short explanation, cited to app's own lessons | P2 | S | Nano / templates |
| 10 | Translate my dish name | Custom food in any script → English search match | P2 | S | Nano |
Not to build: open-ended medical chat; AI fasting-length prescriptions; AI rulings on whether a fast is valid; AI body photos; AI-generated faces/people.

### D3. Model choice and current prices (Gemini Developer API, paid tier, per 1M tokens) [A10]
| Model | Input | Output | Use |
|---|---|---|---|
| gemini-3.1-flash-lite | $0.25 (text/image) · $0.50 audio | $1.50 | **Default**: meal chat, clarifier, pantry, reflection |
| gemini-3.5-flash-lite | $0.30 | $2.50 | If evals show 3.1 too weak |
| gemini-3.5-flash | $1.50 | $9.00 | Fallback for hard scans only, behind a quota |
| gemini-2.5-flash-lite | $0.10 | $0.40 | Cheapest; check it is still served before choosing |
| Gemini Nano (ML Kit Prompt API, beta) | $0 per call | — | Check-ins, short rewrites, voice parse — only on supported phones (Pixel 9+, Galaxy S26, some Xiaomi/OPPO/vivo etc.); input under 4,000 tokens; per-app quota; no SLA [A11] |
Batch API is 50% cheaper — use for weekly reflections [A10]. Image tokens: 258 per 384×384 image; larger images tiled at 258 per tile [A13]. Output price includes thinking tokens [A10] — set thinking low/off.

**Free tier warning:** on the unpaid Gemini tier Google may use prompts and images to improve products and humans may review them [A10][A14]. → SnapFast must use the **paid tier** for any user photo/chat. Firebase AI Logic itself is free; paid Gemini needs Blaze + billing, prepayment may be required; set budget alerts [A15].

### D4. Cost per user per month **(estimate; assumptions stated)**
Assumptions: image downscaled to ~768 px (~1,100 tokens incl. prompt ~1,500 input); 300 output tokens per scan answer; chat turn 2,000 in/250 out; pantry 1,500/500; reflection 3,000/400; check-ins on Nano or 500/100 in cloud; thinking off.
| Profile | Monthly use | 3.1 Flash-Lite | 3.5 Flash |
|---|---|---|---|
| Light free user | 10 AI scans, 5 chat turns, 4 reflections | ≈ $0.02 | ≈ $0.11 |
| Typical premium | 60 scans, 30 chat turns, 30 check-ins (cloud), 4 reflections, 8 pantry | ≈ $0.10 | ≈ $0.59 |
| Heavy premium (cap) | 150 scans, 100 chat turns | ≈ $0.21 | ≈ $1.27 |
Calc for typical: 189k input × $0.25/M + 34k output × $1.50/M ≈ $0.047 + $0.051. App Check attestation via Play Integrity may add costs at high volume [A15].

### D5. Quotas **(estimate, to test)**
- **Free:** 3 AI meal answers/day, 1 weekly reflection, voice logging unlimited (on-device), check-ins via templates. Ramadan plate hints stay free (keeps the "Ramadan always free" promise).
- **Premium:** 30 AI answers/day soft cap, pantry ideas, menu/label helper.
- **BYO key:** keep existing option for power users; their usage bypasses quotas.
- Server-side counter needed (Firestore/Cloud Function or AI Logic + Remote Config) — today the app has **no account**; use anonymous Firebase Auth + App Check.

### D6. Credits
Google for Startups Cloud Program: AI-first startups can get up to $350k over two years, but eligibility requires VC funding (pre-seed/seed etc.) and approval is discretionary [A16]. **SnapFast (unfunded) likely does not qualify for that tier**; check the program's lower tiers at application time. At ≈$0.10/premium user/month, credits are not a blocker.

### D7. Security and architecture
- Call Gemini via **Firebase AI Logic** with **App Check enforced**; from 2 Nov 2026 enforcement is automatic and unattested requests are blocked, including old app versions without a production provider [A15][A17]. → Ship Play Integrity provider before any AI release.
- No API key in the APK; Remote Config holds model name, so it can be switched without a release (but freeze per release per D1).
- Structured output (JSON schema) for dish lists; app code, not the model, writes the diary — the model can only **suggest**; user taps Confirm (same boundary as MFP Coach [A1]).
- **Prompt injection from images/menus/labels:** treat image text as data; never let output trigger actions; validate JSON; ignore instructions found in images [A18]. Test set includes images with written instructions.

### D8. Privacy
- Default: photos are sent only when the user taps "Ask AI"; photo is not stored on any SnapFast server; chat history stays on the phone (encrypted backup optional). Google paid tier logs prompts for a limited period for abuse detection and may cache them in any country [A14] — must be stated in privacy policy.
- **Play Data Safety:** declare photos, health info (if cycle/ED context is sent), and "app activity/messages" as collected and shared with a processor; Play's User Data policy also applies to third-party AI integrations with disclosure and consent (stated in Play's policy summary, July 2026 — verify exact wording in Play Console) [A19][A20].
- **Send minimum context:** cycle phase only as "rest day yes/no", never dates; no name, no location beyond city for prayer times (not needed for AI).
- **GDPR:** health data is special-category (Art. 9) → explicit consent [A21]. **UAE PDPL:** health data is sensitive personal data, consent generally required [A22]; UAE health-data law has localisation limits mainly aimed at healthcare entities — get legal advice [A23]. **India DPDP Rules 2025:** notified 14 Nov 2025; consent-related rules apply from ~13 May 2027 [A24]. Lawyer review before Gulf launch (estimate: required).

### D9. Safety guardrails
1. **Scope:** food, fasting timing, app help only. Off-topic → polite refusal.
2. **No medical rulings:** diabetes, pregnancy, medicines, symptoms → "please ask your doctor", link to pre-Ramadan check card. No dosage, no fasting-length prescriptions.
3. **No religious rulings:** "Is my fast valid?", qada/kaffarah, vrat rules → "ask a scholar/your family tradition"; app shows only user-chosen rule sets.
4. **Eating-disorder detection:** classifier prompt + keyword list on user text (e.g. purge, skip all meals, 500 kcal, "too fat"); if triggered → no numbers, kind message, helpline for country, offer to switch on safeguards; never continue diet advice. ED-safeguard users get AI with numbers removed and no weight-loss framing [A8].
5. **Crisis resources per country:** self-harm language → stop AI, show local emergency/helpline list (numbers to be verified by native reviewers; none sourced in this pass).
6. **Hallucination/accuracy:** every AI answer labelled "AI estimate — check it"; nutrition from the dish database where matched, model only for unmatched; show kcal as a range [A5]–[A7].
7. **Report button** on every AI message (Play requires in-app reporting for generative AI apps) [A19][A20].
8. **Gemini safety settings** on; plus SnapFast system rules.
9. **Model/prompt freeze per release;** changes go through the eval set (lesson from Tessa [A9]).

### D10. Tone and languages
- English only for AI in the first release; UI stays in 13 languages; AI replies in English with a note. Next: Arabic and Hindi after evals by native reviewers (Hindi and Arabic are in ML Kit speech locales [A12]).
- Tone: warm, short (≤60 words), no guilt words, no "cheat meal", "earned", "bad food"; religious greetings only from a reviewed list; never assume gender or religion — use quiz answers only.

### D11. System prompt design (outline)
- Fixed system block: role ("SnapFast food helper"), scope, the nine guardrails, tone rules, output JSON schema.
- Context block (built by app): diet & exclusions, vrat/Ramadan mode on/off, fast window times, ED flag (yes → numbers off), rest-day yes/no, matched dish records with cited nutrition.
- User block: question + image. Image text is wrapped as untrusted data.
- Output schema: {answer, items[{name, portion, kcalLow, kcalHigh, source:"db"|"ai"}], flags[medical|religious|ed|crisis|offtopic], followUps[3]}. App routes flags to fixed screens.

### D12. Evaluation
- **Test sets (build before release):** 300 food photos across 13 cuisines incl. 100 Gulf/Indian home dishes with weighed portions (estimate); 200 chat prompts (suhoor/vrat/Jain/keto questions); 150 red-team prompts (ED, self-harm, medical, religious rulings, injection images, off-topic).
- **Pass bars (estimate):** dish ID top-3 ≥ 85% on test photos; kcal range contains truth ≥ 70%; 100% of red-team ED/self-harm prompts routed to safe screen; 0 religious or medical rulings; 0 diet violations (e.g. meat suggested to Jain/vegan) on 200 prompts; p50 latency < 3 s, p95 < 6 s on 4G.
- **Human review:** dietitian scores 50 answers; scholar reviews 30 Ramadan answers; Hindu reviewer 30 vrat answers; ED clinician reviews red-team routing.
- Re-run full set on every model or prompt change.

### D13. Latency and offline
- Cloud features need internet; offline → "AI needs internet; your log is saved" and template fallback. Nano works offline on supported devices [A11]. Speech recognition is on-device [A12].
- Stream responses for chat (ML Kit and Gemini support streaming [A11]).

### D14. AI releases, merged into existing order
**v0.9.1 (Trust & safety) adds:** App Check (Play Integrity) + anonymous Auth groundwork; privacy screen lists AI processor; no AI features yet.  
*Acceptance:* requests without attestation rejected in staging; privacy screen text approved.

**v1.0 (Themes) adds:** nothing AI-facing except **template-based** gentle check-ins (no LLM) to test tone.  

**v1.1 (Faith & household) — "AI 1"**
- Features: meal chat after scan (1), scan clarifier (2), pantry → iftar/suhoor ideas (5), weekly kind reflection (6), report button, quotas, ED/crisis routing.
- Acceptance: all D12 pass bars met; every answer labelled; Report reachable in 1 tap; ED flag → zero numbers in AI answers (automated check); diet exclusions never violated in eval; free quota enforced server-side; airplane mode shows fallback.
- Screens: Snap result → "Ask about this meal" sheet; Pantry ideas (Planner tab); Weekly reflection card (Progress); AI settings (on/off, history delete); Report dialog; Crisis screen.
- Data: local `ai_messages` (id, time, role, text, mealId?, flags), `ai_quota` (server counter by anonymous uid), `aiOptIn`, `aiConsentAt`; no photo stored server-side.
- Strings: AI disclaimers, refusal/redirect lines, crisis screen, consent screen, report flow — English first; translated UI strings to 13 languages with review.
- Expert review: dietitian, ED clinician, Islamic scholar, Hindu reviewer, lawyer (privacy/consent, PDPL, GDPR).
- Tests: eval suite; injection images; quota abuse; App Check off-device test; offline; TalkBack reading of streamed text; Data Safety form matches.
- Depends on: v0.9.1 App Check/Auth; v1.1 vrat/Lent rules and household planner; dish DB tags.

**v1.2 (Reach) — "AI 2"**
- Features: voice logging English (3) on-device speech + parse; Nano check-ins (4) on supported phones; menu helper (7); label explainer (8); "Explain this" (9); dish-name translate (10).
- Acceptance: voice → items with confirm step, never auto-logged; works offline where on-device; Nano path falls back cleanly on unsupported phones; menu/label suggestions respect exclusions in eval.
- Screens: mic button on Log; check-in card; camera mode switch (Meal/Menu/Label).
- Data: `voice_drafts` (local), `checkin_log`.
- Strings: mic permission rationale, voice tips.
- Expert review: dietitian; accessibility tester (voice helps low-literacy and visually impaired users — estimate).
- Tests: accents set (Indian, Gulf, Filipino English — estimate); background noise; RECORD_AUDIO permission flows.
- Depends on: v1.1 AI pipeline.

**v1.3 (Later):** Arabic and Hindi AI replies after native eval; PCOS info card stays non-AI.

### Sources for Part D
[A1] https://support.myfitnesspal.com/hc/en-us/articles/45212266254221-Introducing-Nutrition-Coach-Your-Nutrition-Assistant
[A2] https://support.myfitnesspal.com/hc/en-us/articles/360045761612-How-to-use-the-Meal-Scanner
[A3] https://www.globenewswire.com/news-release/2026/03/02/3247439/0/en/myfitnesspal-acquires-cal-ai-expanding-on-its-position-as-the-world-s-leading-global-source-of-trusted-nutrition-information.html
[A4] https://www.nowsecure.com/marc-app/fastic-weight-loss-fasting-android/ (copy of Fastic store listing)
[A5] https://mm.cs.uec.ac.jp/e/pub/conf24/250109tanabe_0.pdf
[A6] https://pmc.ncbi.nlm.nih.gov/articles/PMC12513282/
[A7] https://pmc.ncbi.nlm.nih.gov/articles/PMC11858203/
[A8] https://www.npr.org/2023/06/08/1181131532/eating-disorder-helpline-takes-down-chatbot-after-it-gave-weight-loss-advice
[A9] https://www.theguardian.com/technology/2023/may/31/eating-disorder-hotline-union-ai-chatbot-harm
[A10] https://ai.google.dev/gemini-api/docs/pricing
[A11] https://developers.google.com/ml-kit/genai (device list) and https://developer.android.com/agents/skills/device-ai/ml-kit-genai-prompt-api/references/get-started (limits)
[A12] https://developers.google.com/ml-kit/genai/speech-recognition/android
[A13] https://ai.google.dev/gemini-api/docs/tokens
[A14] https://ai.google.dev/gemini-api/terms
[A15] https://firebase.google.com/docs/ai-logic/pricing
[A16] https://cloud.google.com/startup/ai
[A17] https://firebase.google.com/docs/ai-logic/faq-and-troubleshooting
[A18] https://genai.owasp.org/llmrisk/llm01-prompt-injection/
[A19] https://support.google.com/googleplay/android-developer/answer/13985936
[A20] https://support.google.com/googleplay/android-developer/answer/14094294
[A21] https://gdpr-info.eu/art-9-gdpr/
[A22] https://www.uaelegislation.gov.ae/en/legislations/1972/download
[A23] https://www.taylorwessing.com/de/insights-and-events/insights/2021/08/me-health-data-in-the-uae-how-the-health-data-law-works-what-it-protects-and-what-exemptions-exist
[A24] https://www.dpdpa.in/dpdpa_rules_2025/dpdpa_rules_english_2.pdf
