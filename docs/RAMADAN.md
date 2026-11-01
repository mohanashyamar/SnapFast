# Ramadan mode: how times are calculated

- Prayer times are computed on the device with the standard sun-angle method (PrayTimes.org algorithm): solar declination and equation of time per day, then the hour angle for the Fajr twilight angle and for sunset (−0.833°).
- Methods: Umm al-Qura (18.5°) for Saudi Arabia and the Gulf, Egyptian (19.5°), Diyanet (18°, maghrib +7 min) for Turkey, Kemenag (20°) for Indonesia, Karachi (18°) for South Asia, MWL (18°) for Europe/Japan, ISNA (15°) for North America. Maghrib (iftar) = sunset + 1 min. Suhoor ends at Fajr (imsak shown 10 min earlier).
- 23 built-in cities; the default is picked from the device time zone and can be changed in Settings.
- "Auto" turns Ramadan mode on when the Umm al-Qura Hijri month is Ramadan (java.time HijrahDate). Many countries start Ramadan by local moon sighting, so the start/end can differ by a day — use "On"/"Off" to override.
- Sanity check: Dubai, 1 Nov 2026, computed Fajr 05:07 / Maghrib 17:39 — in line with published local timetables. Times are approximate (a few minutes); always follow your local mosque or authority.
