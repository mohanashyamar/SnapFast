# Guided programs, fasting stages and meal plans (0.7)

## Programs (offline)
| Program | Daily fast targets (hours) |
|---|---|
| 7-day starter | 12, 12, 13, 13, 14, 14, 14 |
| 14-day steady 16:8 | ramps 13 → 16, then holds 16 |
| 30-day reset | 14 (days 1–4), 15 (days 5–8), then 16, with an easier 14 h day every 7th day |

- While a program is running, its day target overrides the protocol's fast length (`FastingEngine.programTarget`). If the user is pregnant or breastfeeding, fasting stays switched off as before.
- A day counts as done if a fast that **ended that day** reached the day's target. When the last day passes, the program closes and `programsDone` goes up, which earns the "Program finisher" badge.
- There are 14 short lessons, one a day, cycling. All of them are bundled strings, so they work offline and are translated.

## Fasting stages
The stages are FED at 0 h, EARLY at 4 h, METABOLIC SWITCH at 12 h, KETOSIS at 18 h and AUTOPHAGY at 24 h. The card highlights "You are about here" during a manual fast.
Disclaimer shown in the app: "General information only, not medical advice. Timings are rough averages and depend on what you ate, activity and health. Long fasts are not right for everyone — ask a doctor first." The autophagy text says plainly that human timing is not well established.

### Sources (shown in the app)
1. Anton SD et al. *Flipping the Metabolic Switch: Understanding and Applying the Health Benefits of Fasting.* Obesity 2018;26(2):254-268. doi:10.1002/oby.22065
2. de Cabo R, Mattson MP. *Effects of Intermittent Fasting on Health, Aging, and Disease.* N Engl J Med 2019;381:2541-2551. doi:10.1056/NEJMra1905136
3. Cahill GF Jr. *Fuel metabolism in starvation.* Annu Rev Nutr 2006;26:1-22. doi:10.1146/annurev.nutr.26.061505.111258
4. Bagherniya M et al. *The effect of fasting or calorie restriction on autophagy induction: A review of the literature.* Ageing Res Rev 2018;47:183-197. doi:10.1016/j.arr.2018.08.004

## Meal plans (Premium)
`MealPlanner.plan` takes dishes from the selected cuisine and builds the day as follows:
- **Window**: 3 slots (40/40/20 % of kcal) for windows longer than 6 h; 2 meals (55/45) for windows of 6 h or less; 1 meal for windows of 2 h or less (OMAD).
- **Timing**: the first meal is at window start, the snack at +30 % and the second meal at +60 % of the window.
- **Choosing dishes**: dishes are ranked by how close they get to the slot's kcal at a 0.5–1.5× portion (in 0.25 steps), with a bonus for protein density that matches the protein target. No dish repeats. "Shuffle" rotates through the ranked choices. "Log" opens the normal food sheet so the user can still edit before saving.
- Free users see a dimmed preview and an unlock button.
