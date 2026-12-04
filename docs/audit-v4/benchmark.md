# Competitor benchmark

Same 1–5 rubric as `rubric-scores.csv`. A cell is a number only when a public page describes that quality. Contrast, 48 dp, 200% text, reduced motion, and focus order are unmeasured for every competitor, because this run did not have their source and did not copy their screenshots into the repo. Public pages used:

- Zero: Viktor Engborg, "Zero Fasting" case study, the timer with zones and one-tap plans.
- Fastic: ScreensDesign showcase, timer dashboard, long onboarding, paywall after the quiz.
- Simple: ScreensDesign and the UI Lane home, "0 / 3 meals", Track, Nutrition, Log food.
- BodyFast: ScreensDesign, timer dashboard, stage infographic, commitment step.
- Calm: Mobbin streak-calendar description, a month grid.
- Headspace: layout.design gallery notes, one recommended session and warm padding.

Fasten template shots were not scored. They are a template, not a shipped app.

| Screen | App | Hierarchy | Typography | Spacing | Colour | Iconography | Motion | Tokens | Nielsen mean (from the public description) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Active timer | Zero | 5. The ring holds the zone, the elapsed time, and the end control | unmeasured | 4. One column, little else | unmeasured | 4. Zones live inside the ring | unmeasured | n/a | 4. Status, real-world plan names, and one primary action are all on the ring |
| Active timer | Fastic | 4. Timer is central, with streaks beside it | unmeasured | 3. More chrome than Zero | unmeasured | 3. Flames and stars sit next to the timer | unmeasured | n/a | 3. Status is clear. The extra game layer is the cost |
| Active timer | BodyFast | 4. Timer plus a stage graphic | unmeasured | 4 | unmeasured | 4. Stage art is the product's own | unmeasured | n/a | 4. The stage is explained on the same screen |
| Active timer | Simple | 4. A count of meals, not a ring | unmeasured | 4 | unmeasured | 3 | unmeasured | n/a | 4. The home asks for the next meal |
| Home | Headspace | 5. One recommended session | unmeasured | 5. Wide padding | unmeasured | 4. One illustration system | unmeasured | n/a | 4. Little to decide |
| Week | Calm | 4. A month of marks | unmeasured | 4 | unmeasured | 3 | unmeasured | n/a | 4. A miss is visible as a gap in the month |
| Paywall | Fastic | 3. After a long quiz | unmeasured | 3 | unmeasured | 3 | unmeasured | n/a | 3. The price is visible. The path to it is long |
| Paywall | Simple | 3. After the quiz, no trial in the public write-up | unmeasured | 3 | unmeasured | 3 | unmeasured | n/a | 3. Price is on the page |
| Onboarding | Fastic | 2. The public flow is dozens of steps | unmeasured | 3 | unmeasured | 3 | unmeasured | n/a | 2. The person waits a long time for the timer |
| Onboarding | SnapFast | 2 on the welcome step, because of the empty field | 4 | 3 | 4 | 4 | 4 | 5 | 3.5. Six steps, a skip, no paywall |

## Measured gaps against SnapFast

These are the places the public pattern and the SnapFast render disagree. They are the same items as the findings log.

| Task | Public pattern | SnapFast render | Gap |
| --- | --- | --- | --- |
| Running fast | Zero puts the zone and the remaining time in one ring | `today-running-light.png` shows a 5:00 fast and also "Eating until 20:00" | The second line describes a different state |
| Plan choice | Zero shows popular plans as full chips | `start-sheet-light.png` cuts the last chip | The last plan is not readable |
| Week | Calm uses a month of distinct marks | Seven stones, miss and rest both `#6B7785` | A miss cannot be seen apart from a rest |
| Paywall | Fastic and Simple keep the price and the restore on the page | `paywall-light.png` puts Restore under the tab bar | The restore control is off the first screen |
| Welcome | Headspace fills the first screen with one action and one image | `onboarding-0-light.png` leaves a tall empty field | The first screen does not use its space |
| Chart | Simple keeps the day's numbers on the home | `progress-light.png` starts the curve under the tab bar | The chart is a scroll away |
