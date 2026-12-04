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

# Visual audit, 2.13.0

The 2.12.0 renders are the before set. Text is Fraunces and Outfit again. Screenshots live outside the repo:

- before (2.12.0): `/cursor/stores/self/ui-audit-v3/before/`
- after (2.13.0): `/cursor/stores/self/ui-audit-v3/after/`
- pairs: `/cursor/stores/self/ui-audit-v3/compare/<screen>-<theme>.png`
- contact sheet: `/cursor/stores/self/ui-audit-v3/contact-sheet.png`

## After, 2.13.0

| Quality | Score | What the PNG shows |
| --- | --- | --- |
| Hierarchy | 8 | Today opens with a greeting, the 16:8 pill, and the stage chip on one row, then the ring, then "Ends at 20:00", then End fast. |
| Typography | 7 | Fraunces still carries the timer. Outfit carries the greeting and the pills. |
| Colour and contrast | 7 | The unfilled ring is a soft sage wash in light mode, not a near-black band. The progress stroke is a gradient with a small head. |
| Depth | 7 | The ring has a soft glow and a lifted disc. Cards keep the lift shadow. |
| Imagery | 7 | One original mark (plate, open arc, bead) is used on welcome, the paywall, Snap, and empty states. It is still geometry, not a scene with a subject. |
| Motion | 5 | The glow and the 720 ms tween are unchanged. Reduce-motion still paints the final frame. |
| Density | 7 | All seven weekday letters and their dots sit inside 390. The paywall shows the plans, Continue, and a text Restore, without the debug switch. Onboarding keeps a gradient field between the sentence and the ring. |
| Consistency | 7 | Journal, Progress, and Snap use the same mark, cards, and type. The calorie curve is still one rise because the sample week has one meal. |
| Premium feel | 7 | The hero and the paywall read as one product. The finish is closer to a calm fasting app and still short of Whoop or Oura. |

After mean: **6.9**.

## What changed in this pass

- **Today.** The weekday row is seven equal slots, so the last letter and its dot stay on the screen at 390. The greeting, the protocol pill, and the stage pill share one row. Each pill is about 32 tall, with the label centred, and the tap area stays 48. The ring track is a tonal blend of the stage colour, and the stage-boundary dots sit on that track. The line under the timer is "Ends at 20:00" or "Opens at …", and gentle or faith stays free of clock digits.
- **Paywall.** Plan cards show "One payment a year", "Billed each month", and "One payment, on this phone" until the store sends a price. A radio marks the selected plan. Yearly starts selected, and Continue buys that plan. Restore is a text button under Continue. The staging switch is inside a collapsed Debug section at the bottom.
- **Journal.** The seven day names share one row. A long name such as Yesterday scales down only enough to fit its slot, so the last day is not cut off.
- **Onboarding.** The welcome step is a full-bleed sage gradient. Just start is a text button. The ring sits above the buttons.
- **Mark.** SnapMark is drawn in code and replaces the weaker scene on the paywall, welcome, empty states, and the Snap frame.
