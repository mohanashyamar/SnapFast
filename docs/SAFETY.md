# Safety notes — gentle support around food (0.9.1)

**Not clinical advice. Needs sign-off from a clinician before public release.**

- **Trigger:** an optional health-check question. "Yes" or "Not sure" turns it on; "No" or skipping leaves it off. You can change it in Settings → Gentle support around food. The answer stays on the device.
- **When on:**
  - gentle theme
  - calories, portions, averages and daily targets hidden
  - fasts capped at `EdSafeguard.CAP_HOURS = 14` h, a **PLACEHOLDER** to be set by a clinician
  - longer protocols and 5:2 are disabled
  - "over target" / "big meal after long fast" tips removed
  - the doctor warning stays
  - helplines are shown
- **No "over limit" warnings anywhere.** A unit test (`V091Test.noOverLimitWarningStrings`) greps all 13 languages for them.
- **Helplines (sourced 1 Nov 2026, verify before release):**

| Country | Service | Contact | Source |
|---|---|---|---|
| US | ANAD Helpline | 1-888-375-7767 | https://anad.org |
| CA | NEDIC | 1-866-633-4220 | https://nedic.ca |
| AU | Butterfly Foundation | 1800 33 4673 | https://butterfly.org.au |
| GB | Beat | website | https://www.beateatingdisorders.org.uk |
| IE | Bodywhys | website | https://www.bodywhys.ie |
| NZ | EDANZ | website | https://www.ed.org.nz |

  Any other country shows a fallback: "talk to your doctor or a local service; in an emergency call your local emergency number". Gaps to fill with verified services: AE, SA, IN, ID, TR, BR and the other priority markets.
