# Visual audit, 2.12.0

Captured at 390 by 844, device pixel ratio 1, Light and Dark, with a sample day: a meal, a finished fast, water, two weigh-ins, and a running fast on the Today running shots. Fonts are the bundled Fraunces and Outfit files (SIL Open Font License). Reduce motion is on in the test harness, so the stills show the settled frame. The progress arc eases over 640 ms when motion is allowed.

The harness is `flutter_app/test/visual_audit_test.dart`. It always renders the screens and fails if one throws. It writes PNGs only when `SNAPFAST_AUDIT_DIR` is set, so CI does not store goldens. Comparisons are built with `dart run tool/audit_compare.dart`. The before folder is the 2.11.0 interface. The after folder is this pass. Nothing from another product was traced or copied.

## What the public store shots tend to do

These are patterns only.

- Zero puts one large time in a lot of open space and keeps the ring thin. The rest of the app stays quiet.
- Cal AI leads with the photograph and a large meal number. The camera result is the product.
- Simple uses soft drawn scenes and very round cards, and puts the next action at the bottom.
- Fastic fills the screen with bright bands, badges, and a streak that treats a missed day as a break.
- Whoop uses a dark field, one accent, and a chart that is the page rather than a card inside a list.

SnapFast stays a quiet timer. A missed day stays slate `#6B7785`. Gentle hides figures. Faith has no imagery and no stages. The new mark is two arcs and a disc drawn in code.

## Scores

Each score is 1 to 10. Before is the 2.11.0 still. After is this pass. Shared problems are listed once, then the screens that differ.

| Screen | Hierarchy | Type | Colour | Depth | Imagery | Motion | Density | Consistency | Premium |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Before, shared | 5 | 4 | 5 | 3 | 2 | 4 | 5 | 7 | 4 |
| After, shared | 6 | 6 | 6 | 7 | 4 | 6 | 6 | 8 | 6 |
| Onboarding welcome, after | 7 | 7 | 6 | 7 | 6 | 6 | 6 | 8 | 7 |
| Today, fast running, after | 7 | 7 | 6 | 7 | 5 | 6 | 6 | 8 | 7 |
| Paywall, after | 6 | 6 | 6 | 7 | 6 | 5 | 6 | 8 | 6 |

### Before, what was weak on every screen

- Hierarchy. Titles, body, and values sat in a narrow size range. The ring was the only thing with scale, and on a running fast the arc was a thin stroke with a small bead.
- Type. One sans for everything. The timer number did not have a face of its own. Line spacing was even, so a heading did not settle differently from a caption.
- Colour. Sage on a flat canvas is readable and low in richness. Cards were a single fill and a 1 px edge.
- Depth. No shadow, no inner well, no light on the card. Light mode read as white rectangles on grey.
- Imagery. No drawn mark. Empty regions, especially under the onboarding ring, were blank.
- Motion. The dial already eased, and the Snap control already scaled, but a still of the running fast showed little of that. The idle ring was a flat disc.
- Density. Onboarding left a large empty band. Me, settings, lessons, and the coach were long lists of the same row.
- Consistency was the strong point. One card, one palette, one set of icons, both themes.
- Premium feel. Calm and competent, and closer to a utility than to a finished object.

### After, what changed

- Fraunces is the timer and stage face. Outfit is the UI face, including Forui headers, so a list row does not grow and existing scroll positions stay put.
- Cards keep their token colour and add a short top wash plus a soft lift. Dark cards read as a layer. Light cards read as paper on the canvas.
- The fasting dial and the timer ring draw an inner well, two quiet arcs, a thicker progress stroke, and a bead with a small highlight. When motion is allowed the timer arc eases in over 640 ms. Reduce motion paints the final frame.
- The Snap control has a soft accent shadow. The tab bar sits on a lifted surface.
- Welcome and the paywall carry `SnapMark`, an original two-arc disc. It is not food, not a person, and not a symbol.
- The weight trend line has the same soft fill the meal line already had.
- The palette, the pause slate, Gentle, and Faith are unchanged.

### Per screen

Onboarding, six steps. Welcome was the weakest: a sentence, a ring, and a large blank. The mark and the inner well close that blank, and the step ticks are now pills. Steps 1 to 5 are still forms. They gain Outfit and the card wash, and they still have no scene of their own. After scores above are for the welcome. The form steps sit on the shared after row.

Today, fast running. The ring is the page. Before, the number sat in a pale disc and the arc was easy to miss at a glance. After, the well, the whisper arcs, and Fraunces give the number a place to sit. The plan card above it is still a stack of rows, so the page is not only the ring.

Today, idle. The eating ring was a muted circle. It now has the well and an inner hairline, so an idle day is not an empty hole. The card stack above it is unchanged in structure.

Snap result. The shot is the Snap screen with the camera message, because the test device has no camera. It is a sentence and the existing controls. Outfit and the lifted Snap control help. It is not a photograph-led result, so it does not reach the bar Cal AI sets for a meal photo. Meal detail and the log sheet are the meal editor with oats and berries. The editor is clearer in Outfit, and the card has depth. It is still a form. Both shots are the same frame, saved under both names so the set matches the requested screens.

Journal. A day strip and a meal card. The card lifts off the canvas. The nutrient row is still a flat run of chips. No new chart.

Progress. The week card lifts, and the trend line now fills under the stroke. The page is still a card and then a list of actions. It is not a chart-first page in the way a recovery dashboard is.

Rhythm card. The week dots were already the right idea, and a quiet day stays slate. The card now has a lift. The dots themselves are unchanged.

Lessons and the starter plan. List and step layouts. Type and cards improve them. They do not have a drawn scene, so imagery stays on the shared after score.

Coach. A thread and a field. Outfit makes the thread easier to read. There is no new chrome around the conversation.

Recipes. The same cards, now lifted. Loading stays a still skeleton.

Paywall. Three offers, yearly first. The mark sits above them so the page is not only three rectangles. The cards have a lift in both themes. The yearly button is still the strongest green. It does not use a full-bleed scene, on purpose.

Me, settings, and fasting. Long rows. Outfit and the lifted summary card help the hub. Settings and fasting are forms. They stay dense. Reminders remains where the existing tests expect it.

Circles and challenges. The empty and ready states use the same cards and the pause slate. A quiet day is not red and does not reset the stretch. The new depth makes the day dots and the member cards sit more clearly. No rank, no count in Gentle.

## What is still short of the bar

The scaffold paints a flat canvas colour, so the page background is not a gradient. Depth lives on the cards, the ring, and the tab bar. List screens share one rhythm, which is consistent and also means Me, lessons, and settings do not each have a distinct composition. The Snap result in this harness has no photograph. A real photo would carry that screen; the frame around it is still plain.

Motion is in the ring and the Snap control. A still cannot show the 640 ms ease. Reduce motion keeps the final frame and does not start a repeating ticker.

## How to regenerate

From `flutter_app`:

```
SNAPFAST_AUDIT_DIR=/path/before flutter test test/visual_audit_test.dart
SNAPFAST_AUDIT_DIR=/path/after flutter test test/visual_audit_test.dart
dart run tool/audit_compare.dart /path/before /path/after /path/compare /path/contact-sheet.png
```
