# SnapFast UI standards

Use these rules on every screen. Later work, and any new app that borrows this system, should follow the same tokens.

## Color

- Canvas, card, sheet, hairline, text, and label come from `SnapColors`. Do not invent a one-off gray.
- Data color comes from the active palette (`SnapPalette`): fasting, glow, depth, and meal. Sage, Rose, and Sand, and the premium faces, must all stay readable in Light and Dark. The default Obsidian dial follows the palette. An earned finish may tint its own bead. Wallpaper color on Android 12 only replaces the accent (`WallpaperAccent.adapt`). Surfaces stay on these tokens. A ring, a glow, a progress dot, a card stripe, and the current week mark never borrow a Sage token while another palette is active.
- A missed day, a locked pebble, and a stage not yet crossed use slate `#6B7785` (`SnapTokens.pause`). Never red.
- Red (`SnapTokens.error`) is only for a real failure, and even then the sentence stays calm.
- Brand purple stays on the mark. Do not recolor the logo. The Snap viewfinder is a palette-tinted shutter (fasting, glow, depth), not that mark, and it shows no digits in Gentle.

## Space

- The rhythm is 4 / 8 / 12 / 16 / 20 / 24 / 32, named `SnapSpace.s1` through `SnapSpace.s8`.
- Page padding is `s4` on the sides. Related lines sit on `s1` or `s2`. A new group starts at `s8` (32), not 24.
- Do not leave a control orphaned with a gap that is not on this scale. A secondary action is a button, not bare text.
- The tab bar clearance is `SnapInsets.scrollBottom`: the nav height (86) plus the gesture inset, and at least 128. Content must clear the raised Snap control. A stage note is a chip under the header. It takes its own line, dismisses itself, and never covers a card or the nav.

## Type

- Body is Outfit. Display and the timer are Fraunces. Both are the bundled faces in `SnapType`.
- Hierarchy, largest first: `displayTimer`, `stageTitle`, `sectionTitle`, `body`, `value`, `caption` / `label` / `micro`.
- One section has one title. Supporting lines use `body` or `caption` in `SnapColors.label`.
- Numbers that can change width use `SnapType.figures` so columns do not jump.
- Display numerals use Fraunces with tight tracking (`displayTimer` is 64 / -1.4). Headings use a slight negative tracking. Body line height stays 1.35 so dense screens do not overflow.
- Each screen has one hero: the dial on Today and welcome, the ring on the timer, the chart on Progress, the stone count on pebbles, the plan line on Me. Everything else is quieter.

## Shape and elevation

- Cards use `SnapRadius.card` (26) and `HairlineCard`. The fill stays on `SnapColors.card` so contrast tests keep the token. A translucent palette wash and a coloured glow (`SnapPalette.fasting`, not a grey shadow) sit on top. A 3 px gradient of `glow`, `fasting`, and `depth` highlights the top edge without adding height. `depth` stays in the fasting family so Sand does not pick up a teal stripe.
- `SnapPalette.glow` is the fasting accent lightened 42% toward white. `depth` is fasting moved 35% toward ink. Sage, Rose, and Sand each get their own pair. They are used on the timer stroke, primary-button shadow, hero wash, and card highlight.
- The timer ring is about 62% of the screen width, and never under the previous dial. The progress arc is an 18 px gradient of glow, fasting, and depth. The track is a soft tint of that accent on white in Light, and on the card in Dark, not a mid-grey.
- Light pages carry a `PageWash`: the palette at 16% on the canvas at the top, fading to the canvas token. Dark uses 12%. Body text stays on the canvas token's contrast.
- Primary buttons keep the accent fill (so the label stays AA on `ink`) and morph from a 16 px corner to 28 px while pressed. Reduced motion skips the morph. The shadow is the accent at 42% alpha.
- The hero wash behind Today and the timer is two soft palette circles, centered on the ring. The radius pulses over 10 seconds. It does not drift off the dial. It is a still frame when Reduce Motion is on.
- Android enables predictive back (`enableOnBackInvokedCallback`). Edge-to-edge insets stay on the scaffold and `SnapInsets.bottom`.
- The tab bar sits on `sheet` in Dark and `card` in Light, so it reads as a higher surface than the page.
- Inset groups use `SnapRadius.recess` (16) and `RecessedBox`.
- Pills and the tab control use `SnapRadius.pill`.
- Icons are Lucide (`FLucideIcons`) at `SnapIcon.row` (18), `tab` (22), or `header` (24). Do not mix a second icon family.

## Motion

- Durations are `SnapMotion.short` (160), `medium` (300), and `long` (720).
- Arrivals use `SnapMotion.enter`. Departures use `exit`. The timer ring uses `hero`.
- Every duration goes through `SnapMotion.span`, which is zero when Reduce Motion is on or `SnapMotion.debugReduce` is set.
- A press uses `SnapPress` (scale 0.97, skipped when motion is reduced). A primary button also springs its corner from 16 to 28. Both are still when motion is reduced.
- The hero wash uses a 10 second reverse drift (`HeroWash`). `SnapMotion.reduced` draws one frame and does not start a controller, so tests can settle.
- A stage change is one soft scale on the current shore bead plus a chip under the header. It is not a badge and not a success haptic.
- Haptics: selection for a choice, light for a quiet confirmation, medium for starting a fast. A miss stays silent. Reduced motion does not turn haptics off.

## States

- Loading is a `SnapSkeleton` or the still pulse in `SnapLoading`. Do not add a spinner on a main screen.
- Empty states name what is missing and one next step, in humble English. No guilt words: lost, broke, failed, streak at risk.
- Offline and unavailable features say so in the existing copy (`SurfaceCopy`, circle offline, coach offline). Do not fake a working account, price, or backup.
- Gentle hides digits. Faith hides stages and has no religious imagery. Stage names mark time. They do not claim a change in the body.

## Accessibility

- Tap targets are at least 48 dp (`TapTarget`, `SnapButton`).
- Body text aims for AAA against the canvas. Labels aim for AA. Check Light and Dark, and Sage, Rose, and Sand.
- Every control has a semantic label. The dial uses `stageDialLabel`. The shore uses the stage names.
- Layouts hold a 200% text scale without clipping. The timer face may clamp (`SnapScale.clamp`) so the clock stays one line.
- Focus and TalkBack order follow the visual order: title, time, shore, note, actions.
- Check 360 dp width, a tall phone, and the gesture-bar inset.

## Copy

- English only. Short sentences. No medical claims, no invented citations, no "should" or "must" about the body.
- A learn note says the names mark time, hours vary, and this is not medical advice.
