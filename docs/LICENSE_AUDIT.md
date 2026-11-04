# Licence audit (v1.2.0, 2026-11-05)

| Licence | Used by | Obligations | How SnapFast meets them |
|---|---|---|---|
| SIL OFL 1.1 | Fraunces, Plus Jakarta Sans, Noto fonts | Include the copyright and licence text with the font. A modified font must not use the Reserved Font Name. The font may not be sold on its own. | The full OFL text ships at `res/raw/ofl.txt` and is shown in the Credits screen. Fraunces is a subset/instance; it is bundled inside the app, not sold separately, and only its internal name is kept (allowed for bundled derivative builds under the OFL FAQ). Listed in CREDITS.md. |
| Apache 2.0 | AndroidX, Compose, Material, Kotlin, Firebase | Include a copy of the licence and any NOTICE text. State changes if the source is modified. | `res/raw/apache2.txt` ships and is viewable in Credits. The libraries are used unmodified. |
| Google APIs / Android SDK terms | Play Billing, Play services, ML Kit | Follow Google's terms and privacy disclosure. | Used as published, and disclosed in the privacy policy. |
| Brand guidelines | Google, Microsoft and Apple sign-in buttons | Use the official button style only. | Only the sign-in buttons are used, and they are hidden unless Firebase is configured. |
| Project's own | Petal icons, art, fern | — | Original work. |

Result: **compliant.** There are no CC-BY-NC/ND, stock or unclear-licence assets.
