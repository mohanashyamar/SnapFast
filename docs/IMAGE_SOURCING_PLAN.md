# SnapFast image sourcing plan (5 Nov 2026, plan only)

## 1. Licence check (official pages)
| Source | Checked today | Commercial | Credit needed | Key restrictions |
|---|---|---|---|---|
| Pexels | Yes (pexels.com/license) | Yes | No (we credit anyway) | Don't show identifiable people in a bad light; no implied endorsement by people/brands shown; don't resell unaltered copies; no redistribution on stock/wallpaper sites; **don't use in a trademark, business name or logo** |
| Pixabay | Yes (license-summary; full licence is binding) | Yes | No | No standalone resale; **visible trademarks/logos/brands = no commercial use**; nothing immoral or misleading; not in a trademark or logo |
| Unsplash | **Not verified**: the page was blocked by a bot check | Known terms (from memory, re-check in a browser): yes | No | No compiling into a competing photo service; releases needed for people and brands; not for a trademark or logo |
| Openverse / Wikimedia | Not verified (the API didn't respond) | Only CC0/PDM, or CC BY with credit | CC BY: yes | Avoid NC/ND; check each file's own page |
| unDraw, Open Peeps, Material Symbols (Apache-2.0), Lucide (ISC), Tabler (MIT) | Not fetched today; see LICENSE_AUDIT.md | Yes | Licence notice for code-licensed icons | Keep the licence texts in the Credits screen |

**Rules for SnapFast:** no faces or people, no brands, logos or packaging, no religious symbols, no alcohol, and little meat. Never use a stock photo in the app icon, logo or store branding. Keep a record for every file (page URL, author, licence, date, screenshot of the licence page). The AI-training clauses weren't checked, and we don't plan any AI training on these images.

## 2. Candidate images (superseded, see 2b)
**Not compiled.** Unsplash, Openverse and Unsplash's search all blocked automated access today. No URLs are listed so that nothing is invented. Next step (low cost): one browser pass on Pexels/Unsplash using the shot list below, saving the page URL, author and a licence screenshot for each.

| # | Shot | Screen |
|---|---|---|
|1-3| Soft sky at sunrise, pale clouds, light through leaves | Onboarding heroes |
|4-6| Herbal tea cup from above, glass of water with lemon, bowl of berries | Empty states (log, water, history) |
|7-9| Dew on leaves, a sprout in soil, pastel dawn | Fast-complete celebration |
|10-14| Fruit flat-lay, oats with fruit, green salad, dates in a bowl (neutral, no religious context), citrus slices | Share-card backgrounds |
|15-20| Blurred botanical texture, soft gradient sky, palm or olive leaves, mint sprigs, wheat field, morning mist | Dark-mode or alternate backgrounds |

## 3. Where photos help and where they hurt
- **Help:** onboarding, empty states, celebrations, share cards. These are emotional, low-information moments.
- **Hurt:** dashboard, food log, timers, numbers, settings. Photos add clutter, contrast problems and size. Keep these screens to illustrations and icons.

## 4. Integration plan
- WebP at quality 75–80, 1080 px max on the long side (720 px for empty states). Total budget under 3 MB, using `drawable-nodpi`.
- Dark mode: the same photo with a 40–60% scrim or a separate darker crop, and check that text contrast is at least 4.5:1.
- Add an `assets/credits.json` file (title, author, source URL, licence, date) to drive the Credits screen and `CREDITS.md`.
- Lawyer pack: this table plus licence screenshots, the per-file records, and confirmation that no people, brands or symbols appear and no image is used in branding.

## 2b. Phase 1 result (5 Nov 2026)
- **Bundled (14):** see the CREDITS.md Photos table and credits.json. The Pexels direct image URLs worked.
- **Rejected:** Pexels 16986600 (herbal tea) because it contains lit candles, which could read as a ritual item.
- **Skipped:** Unsplash GLf7bAwCdYg (gradient sky), jt6QxZwSOCQ (palm), 1dGMs4hhcVA (wheat). The official /download returned 401; not scraped.
- **To do:** author names. Pexels pages show a bot check, so confirm each photographer's name in a browser before release.
- **Dish photos:** not bundled; record them here when sourced and load popular-dish photos remotely later.
- **Default dish art:** an original vector food-group icon set (about 30) in the botanical Petal style, drawn in code. Proposed groups: grains, bread, rice, noodles, oats, legumes, nuts, seeds, leafy greens, root vegetables, other vegetables, citrus, berries, stone fruit, tropical fruit, dates/dried fruit, dairy, eggs, plant protein, fish, poultry, other meat, soups, salads, curries/stews, sweets, snacks, tea, coffee, water/juice, smoothies.
