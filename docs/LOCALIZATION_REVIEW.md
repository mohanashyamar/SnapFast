# Localization & cultural review — v0.7.1 (1 Nov 2026)
Reviewer: automated + hand review by the developer's assistant. **Not a native-speaker review.** Every locale still needs one native reviewer before store launch.

## What changed in 0.7.1
- **Dish names:** the 2,848 machine-translated dish names from 0.7.0 were removed. They had serious errors, e.g. "Dates" → calendar dates (Tarihler/Fechas/日付), *İmam bayıldı* → "Ben" (dropping the word imam), *pecel lele* → "girl catfish" (tr), *menemen* → "Erkekler" (men). Dishes now show their hand-checked local name for their own cuisine (ar, hi, ta, ja, de, fr, es, pt, tr, id) and English otherwise. "Wiener Schnitzel (pork)" → "Schnitzel Wiener Art" (a true Wiener Schnitzel is veal under German food law).
- **v0.7 UI strings (116 keys)** rewritten by hand for es, pt-BR, fr, de, id, tr, ru, ja, zh-CN, hi (ar and ta were already hand-written). The machine translation had errors such as "Protein matters" → "Cuestiones de procedimiento", "Eighteen" → "18 años", broken `&amp;quot;` entities, and "Backup" → "Reforço" (pt).
- **Food sensitivities (Diet rules, `domain/CuisineDb.kt`):**
  - Muslim-majority regions/languages (Gulf, MENA, ID, MY, TR, PK, BD… and ar/id/tr/ms/ur/fa): pork and alcohol dishes never appear in meal plans or iftar/break-fast ideas, and are labelled "(contains pork / alcohol)" in search in ar, id, tr.
  - India (IN region, hi, ta): beef and pork never suggested, labelled "(contains beef / pork)" in search.
  - Alcohol dishes (sangria, coq au vin, bœuf bourguignon, trifle) are never auto-suggested anywhere.
  - We do **not** label anything "halal": we cannot certify ingredients or slaughter, so a halal claim would be misleading.
  - Users can still search and log any dish.
- **Meal-plan heavy dishes:** 98 dishes tagged `treat` (fried, desserts, sweet drinks, very rich: cheeseburger, pizza, fries, doughnut, full English, churros…) are no longer auto-planned.
- **Ramadan wording:** tr/id auto-mode note now points to Diyanet / Kemenag (sidang isbat) rather than only Umm al-Qura. Store listings: "Does this break my fast?" is labelled general information; ask a scholar for rulings. The Arabic listing's "ending early is okay" now applies only to intermittent fasting.
- **Inclusive wording:** es/pt/fr masculine-only phrasing ("hidratado", "saciado", "cansado", "orientado") replaced with neutral forms, since most users are women.

## Per-locale notes and tone
| Locale | Register | Notes / still needs native review |
|---|---|---|
| en | neutral, friendly | Body-neutral; "Lose weight" goal is user-chosen; gentle mode hides numbers. |
| ar | MSA, masculine singular imperatives (Arabic default) | Hand-written. Feminine address (تأكلين…) not offered: a gender option would be the proper fix. Arabic-Indic digits and RTL verified on emulator. Ramadan terms (الإفطار، السحور، أهل العلم، أم القرى) correct and respectful. |
| hi | आप (respectful) | IF called उपवास, consistent with older strings. उपवास also has a religious sense (vrat, Ekadashi, Navratri) — the app does not reference these festivals; a native reviewer could consider a respectful Navratri/Ekadashi note, as was done for Ramadan. Mixed Hinglish (प्रोग्राम, बैकअप) is intentional for app UI. |
| ta | polite plural (-ங்கள்) | Hand-written. விரதம் (Hindu vrat sense) is used for IF and நோன்பு for Ramadan. Check that the reviewer is happy with that. Many dish names exist only for South Indian dishes. |
| es | tú (es-ES/LatAm neutral) | "Tentempié" is Spain-leaning (Mexico: "bocadillo/colación"). Mexican dishes keep Mexican names. |
| pt-BR | você | Brazilian vocabulary (celular, lanche, café puro). |
| fr | vous in the UI, tu only in the friend-invite text | Inclusive dot-forms (hydraté·e) avoided for readability; phrases are neutral instead. |
| de | du (standard for consumer apps) | "eine Ärztin oder einen Arzt" used for inclusiveness. |
| id | kamu (casual, matches older strings) | Puasa means both IF and Ramadan; Ramadan strings use berbuka/sahur/salat/ulama correctly. |
| tr | sen (matches older strings) | "Oruç" is used for IF (standard "aralıklı oruç"). A few v0.7 badges avoid the word for brevity ("On kez"); a reviewer may prefer "10 oruç". Diyanet mention added. |
| ru | вы in the UI, ты only in the invite | — |
| ja | です/ます, polite but not 尊敬語 | ファスティング and 断食 are both used, matching older strings. Portion shown as 倍量. |
| zh-CN | 你 (standard for apps) | Simplified Chinese; 千卡 for kcal. |

## Units, currency, dates
Metric only (kg, cm, ml, kcal; zh 千卡, id kkal). Prices come from Google Play in local currency, never hard-coded. Times and dates are formatted by the system locale. Arabic shows Arabic-Indic digits.

## Imagery, emoji and colours
No pig/alcohol/beef emoji, no religious symbols, no body or "before/after" imagery in the app, store copy or website. Emoji used: 🌐 (language switch), ✨ (premium) — neutral everywhere. Theme colours are not tied to religious meaning. Screenshots show food and UI only, which suits Gulf/Indonesian modesty norms. Keep future marketing imagery modest (no swimwear or body-shape photos).

## Humour
None in the UI; the copy is deliberately plain so it translates well.

## Website (website/i18n.py)
Reviewed spot checks: id, tr, ta, ja, hi, es, pt read naturally, and "not a fatwa" disclaimers are present. Still flagged on-page as machine translation pending native review. No changes needed in 0.7.1.

## v0.9 strings — NEEDS HUMAN REVIEW
137 new keys (block `<!-- v0.9 -->` in every strings.xml, plus 31 Arabic feminine overrides in `assets/ar_feminine.json`), written by hand without machine translation. Please check in particular:
- Religious and diet terms: halal/Jain/vrat wording; ar/in/tr Ramadan terms (sahur, iftar); "no religious rulings" phrasing.
- Gender: hi/ru use slash forms (करता/करती, Пробовал(а)); es/pt/fr use neutral wording where possible.
- Cycle wording (quiz_cycle_*) needs a culturally sensitive review, especially in ar, hi, ta, in and tr.
- 19 health-check keys (`hc_*`) plus 6 Arabic feminine overrides: please have a clinician or native speaker check the condition names (e.g. hi मधुमेह, ta நீரிழிவு, the eating-disorder wording) and make sure the tone stays gentle and non-diagnostic.

## v0.9.1 strings — NEEDS HUMAN REVIEW
33 new keys (`<!-- v0.9.1 -->` block in every strings.xml, plus Arabic feminine overrides in `assets/ar_feminine.json`), written by hand without machine translation:
- `tp_*`: price wording must stay neutral and must not pressure the reader. Check the currency/period placeholders read naturally.
- `tr_*` / `mc_manage`: trial reminder and cancel wording.
- `ed_*` (eating-disorder support): **highest priority.** A clinician and a native speaker should confirm the tone is gentle, non-diagnostic and non-stigmatising in every language.
- `pv_*`: privacy screen. Must match docs/PRIVACY_POLICY.md exactly in meaning.
