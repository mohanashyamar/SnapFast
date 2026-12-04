# Visual audit, 2.12.0

Renders are 390×844, light and dark, with Fraunces, Outfit, Inter, and the Lucide icon font loaded. Text in the PNGs is real type, not the test fallback, and icons are the Lucide glyphs. Screenshots live outside the repo:

- before (2.11.0): `/cursor/stores/self/ui-audit-v2/before/`
- after (2.12.0): `/cursor/stores/self/ui-audit-v2/after/`
- pairs: `/cursor/stores/self/ui-audit-v2/compare/<screen>-<theme>.png`
- contact sheet: `/cursor/stores/self/ui-audit-v2/contact-sheet.png`

Mean absolute pixel change across the 50 pairs is 12.8 (0–255). `today-running-light` is 33.8. `snap-light` is 1.9, because that frame is mostly the camera scaffold.

Scores are 1–10 from those PNGs. Competitors (Zero, Cal AI, Simple, Fastic, Whoop, Oura) are pattern references only. Nothing was copied.

## Before, 2.11.0

| Quality | Score | What the PNG shows |
| --- | --- | --- |
| Hierarchy | 4 | Today opens on the rhythm card. The ring is clipped by a flat tab bar. There is no primary action in the first view. |
| Typography | 4 | One sans for every role. The timer is large, but it is the same face as the buttons. |
| Colour and contrast | 6 | Sage on the calm gray holds contrast. Surfaces are one flat fill. The accent is rare. |
| Depth | 3 | Cards are thin outlines. The tab bar is flush with the page. |
| Imagery | 2 | No illustration. Meal rows are text only. |
| Motion | 3 | The ring has a short arc and a small head. Stills cannot show the tween. |
| Density | 5 | Readable, not generous. Three full-width outline buttons sit above the ring. |
| Consistency | 7 | Tokens, palettes, and components match across screens. |
| Premium feel | 3 | A clear utility. It does not yet feel like a product you would put next to Whoop or Oura. |

Before mean: **4.1**.

## After, 2.12.0

| Quality | Score | What the PNG shows |
| --- | --- | --- |
| Hierarchy | 7 | On a phone, Today leads with the week stones, a 300 dp ring, and a full-width End fast. The plan card is below the action. |
| Typography | 7 | Fraunces carries the timer and the stage name. Outfit carries the UI. The two roles are obvious at a glance. |
| Colour and contrast | 6 | The same sage tokens. The ring stroke and the chart fill are gradients. The page background is still a flat token. |
| Depth | 6 | Cards are borderless, radius 26, with a lift shadow. The tab bar is a floating pill with a raised Snap button. Rhythm actions inside the card are still outlines. |
| Imagery | 6 | Onboarding and the paywall use original arc-and-disc scenes. Journal meal cards show a 96 dp photo on the left. The scenes are simple. |
| Motion | 5 | The ring paints a glow and a progress head. The tween is 720 ms and is skipped when reduce-motion is on. A still cannot prove the motion. |
| Density | 6 | The ring and the primary button have air. Onboarding still leaves a tall empty band under the dial. |
| Consistency | 7 | Light, dark, and the palettes share the tokens. Wide layouts keep the plan card above the ring so existing checks can see it. |
| Premium feel | 6 | Clearly more deliberate than 2.11. The ring, the paywall, and the curve are the strong surfaces. It is not yet at the finish of Whoop or Oura. |

After mean: **6.2**.

## What changed, by screen

- **Today.** The phone layout puts the ring and End fast / Start fast / Snap a meal above the rhythm card. The stroke is thicker, with a gradient, a glow, stage segments, and a round head. The primary button is full width.
- **Progress.** Intake, fasting, water, and weight share one painted curve with a soft fill and a second trend stroke. Gentle and faith pass heights, not digits, and the painter draws no numbers.
- **Journal.** A meal with a photo shows a 96 dp thumbnail beside the name. A meal without one shows an abstract mark in the meal colour.
- **Onboarding.** Each step opens with an original abstract scene. No people, food, or religious symbols.
- **Paywall.** A scene, three icon lines (quiet timer, photos on this phone, no ads), then Yearly marked Best value, then Monthly, then Lifetime.
- **Navigation.** A floating pill. The center Snap control keeps its halo.

## What is still short

The scaffold background is still one flat colour, so depth depends on the cards and the ring. Outline buttons remain inside the rhythm card. The sample week has a single meal, so the calorie curve is a quiet line and one rise, which is honest but not a rich chart. The abstract scenes are original and calm; they are not a full illustration system. Fraunces at the timer size is the display moment; small UI type is still Outfit.

## Rules that stayed

Missed and paused days stay slate `#6B7785`. Gentle hides raw numbers, including on the curve. Faith has no religious imagery and no stage track. Copy stays English and humble. Contrast tokens were not lightened. Targets stay at least 48 dp.
