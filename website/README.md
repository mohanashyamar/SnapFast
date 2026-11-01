# SnapFast website (static)
Built 1 Nov 2026. Plain HTML/CSS, no framework, no tracking, no external requests (fonts self-hosted).

## Edit and rebuild
- Text lives in `build.py` (English + Arabic) and `i18n.py` (11 other languages). Run `python3 build.py` to regenerate all 65 pages.
- `EMAIL` in build.py: empty for now → pages say "email will be added soon". Set it once the domain email exists, rebuild.
- `FORM_ENDPOINT`: the waitlist has NO backend. Until set, submitting shows "waitlist isn't connected yet". Set it to a free form service endpoint (e.g. Formspree, Tally, Google Forms) and rebuild.

## Languages
en (root), ar (RTL), hi, es, pt-br, fr, de, id, ja, tr, ru, zh-cn, ta. Each page has hreflang alternates for all 13 + x-default, and a 🌐 language switcher.
All non-English text is MACHINE-TRANSLATED and needs native review. Non-English privacy/terms are short summaries pointing to the English version as authoritative (Arabic legal pages are fuller).
CJK/Devanagari/Tamil use system fonts (Noto on Android).

## Before publishing
- Check the "last updated" dates, the email, and the form.
- Privacy page mentions the purchase-verification server; it is a sample today. Remove that paragraph if you don't deploy it.
