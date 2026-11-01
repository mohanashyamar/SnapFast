# Mobile design trends 2025–2026 → what SnapFast v0.4.0 adopts

Researched 1 Nov 2026. Each item: finding (source) → decision for SnapFast.

## Platform (Android 16 / Material 3 Expressive)
| Finding | Source | SnapFast v0.4.0 |
|---|---|---|
| M3 Expressive (May 2025) adds 14 new/updated components (button groups, split button, toolbars, FAB menu, wavy progress), an expanded shape scale and a spring-based motion system. It is tuned to Android 16's system UI. | [m3.material.io blog](https://m3.material.io/blog/building-with-m3-expressive), [Compose M3 docs](https://developer.android.com/develop/ui/compose/designsystems/material3) | Bigger corner radii, spring motion and bold headline type are used. The Expressive-only APIs (`MaterialExpressiveTheme`, `MotionScheme.expressive`) are not used yet because the Compose BOM in use does not expose them as stable; see "Not adopted". |
| Shape tokens grew: large is 20dp, extra-large is 32dp, extra-extra-large is 48dp. Shape morphing signals state. | [M3 Shape](https://m3.material.io/styles/shape/overview-principles) | Theme `Shapes` are set to 12/16/20/32/48dp. Bento cards use 28–32dp corners. The primary CTA is pill-shaped. |
| Motion now uses springs: expressive (overshoot) for hero moments, standard for utilities, spatial vs effects springs. | [M3 Motion](https://m3.material.io/styles/motion/overview/how-it-works), [MotionScheme API](https://developer.android.com/reference/kotlin/androidx/compose/material3/MotionScheme) | The fasting ring sweep and card entrances use `spring(dampingRatio≈0.7)`. Colour fades use non-bouncy springs. |
| Apps targeting API 36 can't opt out of edge-to-edge. Predictive back is on by default and `onBackPressed` is no longer called. | [Android 16 behavior changes](https://developer.android.com/about/versions/16/behavior-changes-16), [Predictive back setup](https://developer.android.com/develop/ui/compose/system/predictive-back-setup) | `enableEdgeToEdge()` is on and content pads with system insets. Back is handled only via `BackHandler`. |
| Shared-element transitions (`SharedTransitionLayout`, `sharedElement/sharedBounds`) give hero continuity and work with predictive back. | [Shared elements](https://developer.android.com/develop/ui/compose/animation/shared-elements), [with navigation](https://developer.android.com/develop/ui/compose/animation/shared-elements/navigation) | Not adopted in v0.4.0 (see below). The Snap result uses an animated sheet instead. |
| Dynamic color (Android 12+) is part of M3 personalisation. | [Compose M3 docs](https://developer.android.com/develop/ui/compose/designsystems/material3) | Sage & clay is the default brand scheme. Dynamic color stays an opt-in switch. |

## Visual trends
| Finding | Source | SnapFast |
|---|---|---|
| Bento grids: cards of different sizes create hierarchy you can scan. They suit light dashboards, not dense analytics. | [Rajesh R Nair, 2026 trends](https://rajeshrnair.com/design/ui-ux/ui-design-trends-2026-bento-grids-glassmorphism/) | The Today screen is a bento layout: a large ring card, then 2-up tiles (nourishment, water), then a wide CTA. Progress stays on plain lists and charts. |
| Glass/blur is back as a restrained accent (Apple Liquid Glass, WWDC 2025). It hurts contrast and low-end performance when overused. | [Clay](https://clay.global/blog/glassmorphism-ui), [Designveloper 2026](https://www.designveloper.com/blog/mobile-app-design-trends/) | Used only on the translucent scrim/sheet over the meal photo. Text always sits on an opaque surface. |
| Soft UI shows up as an accent. Wellness apps pair it with generous spacing for calm. | [Designveloper 2026](https://www.designveloper.com/blog/mobile-app-design-trends/) | Tonal (not shadowed) cards, 20–24dp padding, a calm sage palette. |

## Category leaders
| App | Finding | Source | SnapFast takeaway |
|---|---|---|---|
| Oura | The redesign uses progressive disclosure, a single semantic colour language, and three levels of data-viz depth (ring at a glance, then focused metric, then deep chart). | [Instrument case study](https://www.instrument.com/work/oura-app) | Ring at a glance on Today, one key line per tile, detail in Progress. |
| Flo | Swapped clinical text for visuals. Its language was found "clinical and overwhelming". | [Neuron case study](https://www.neuronux.com/flo) | Words before numbers. Gentle mode replaces numbers with phrases. |
| Fastic | The fasting timer is the central dashboard element. It has very long onboarding (68 steps) and its repeated upsells read as aggressive. | [ScreensDesign](https://screensdesign.com/showcase/fastic-ai-food-calorie-scanner) | The ring is the hero. Onboarding stays at 3 short steps. There is one paywall with no spin-wheels. |
| Cal AI | Shows the camera/scan value first. The trial is explained near the button ("no payment due now"). | [Adapty #22](https://adapty.io/blog/paywall-newsletter-22/), [mecurylab teardown](https://app.mecurylab.com/teardowns/calai-paywall) | Snap is one tap from Today. The paywall states price, trial and cancel terms above the button. We do **not** copy the hidden-exit or downsell tactics: "Not now" is as visible as the CTA, per the SnapFast design plan. |
| Headspace | Not researched in depth this pass; no primary source cited. | — | — |

## Not adopted in v0.4.0 (honest gaps)
- M3 Expressive-specific components (`ButtonGroup`, `LoadingIndicator`, `MotionScheme.expressive`) need a newer material3 alpha than the pinned BOM. A dependency bump was out of scope for this pass.
- No shared-element transitions or custom fonts (Nunito/Figtree). System Roboto is used with heavier weights.
- Haptics: only a light tick on save and on fast start/end.
