# Food capture and detection

This note describes how a meal photo becomes a log in the Flutter app, what was measured in the dish book, and which low-risk changes landed with this work. It does not report a photo-model accuracy. SnapFast does not run a local vision model, so there is no top-1 or top-3 for the camera itself.

## How a snap works today

1. `SnapScreen` opens `CameraController` on the first camera at `ResolutionPreset.medium` with audio off (`flutter_app/lib/features/snap_screen.dart`).
2. The shutter JPEG is downsampled by `MealJpeg` (`flutter_app/lib/domain/meal_jpeg.dart`): longest edge 1024, quality 80, at most 900000 bytes, orientation baked in.
3. `PhotoQuality` (`flutter_app/lib/domain/photo_quality.dart`) flags a frame when mean luminance is below 55, more than 8% of pixels are blown out, or Laplacian variance is below 60 (blur is skipped when the frame is already dark). A warning uses the amber notice color and the title "Photo check". It does not use red. The upload can be held until the person continues.
4. `CaptureGuide` draws a frame, a top-down hint, and the lighting and blur notes on the camera (`flutter_app/lib/features/capture_guide.dart`).
5. `FoodGateCheck` (`flutter_app/lib/domain/food_gate.dart`) runs on the device before any upload. It fails open. A frame is held only when both edges are at least 8 pixels, mean chroma is below 12, and Laplacian variance is below 25 (a flat gray field). A tiny image and a pale textured food such as rice stay "unsure" and are still sent. The person can retake, type the meal, or send anyway.
6. A typed hint or a saved correction that matches the dish book at score 100 becomes a local plate (`LocalPlate`, source `dish`) and skips the network. The sheet labels that source, and `grok+db`, as "From your dishes". A cloud estimate with no dish-book override is "Estimated". The percent line is shown only when the source is `grok`.
7. Otherwise the JPEG goes to the nutrition proxy (default `https://snapfast-vision.snapfast-mohanashyam.workers.dev`) and then to Grok. The prompt lives in `proxy/vision/src/meal.js`. The client parser is `VisionMealParser` in `flutter_app/lib/domain/vision.dart`. Confidence under 0.45, or an explicit review flag, sets the status to review. An exact dish-book match (score 100) can replace the item macros and mark the source `grok+db`.
8. The estimate sheet offers the top three dish-book names (minimum score 40). The percent on those chips is a name match, not the model's confidence. Choosing a chip sets confidence to 1 and source `choice`.
9. Save writes the JPEG under the app documents `meal-photos` directory and stores that path on the meal (`MealPhotos`, `logMeal`). A failed insert deletes the file it just wrote. Deleting a meal deletes the file only when the path is inside that directory. Journal undo keeps the file until the removal is abandoned. A foreign path such as `/tmp/meal.jpg` is never deleted.
10. A free scan is spent only after that insert succeeds, and only when the estimate was a countable photo result (`errorCode` null, `isFood`, items not empty). Closing the sheet, a local dish-book skip, a typed meal, a barcode, and a manual log do not spend a scan. The daily allowance is three (`ScanAccounting`).
11. Anonymous Firebase sign-in is off unless the caller passes `allowAnonymous: true`. The snap path does that only after the person agrees on the consent sheet. The consent copy says the photo, a typed meal, a voice transcript, or a label photo goes to SnapFast's nutrition proxy and then to Grok (xAI); the phone keeps a journal copy that is removed with the meal; the proxy does not keep the photo; agreeing can create an anonymous id so the free-scan quota can be counted.

Barcode and voice still go through the existing label and describe calls. They are not a new recognizer.

## What was measured in the dish book

Counted from `assets/dishes.json` (396 rows) and `assets/regional_dishes.json` (147 rows):

- 86 rows are tagged Indian (`in_n` 44, `in_s` 42). Their sources are FNDDS 46, CoFID 17, SR 15, and INDB 9, including the regional rows that were updated. Most of the Indian book is still the closest US or UK database food, not an Indian published serving.
- `assets/household_dishes.json` adds one row, Rice, from the Indian Nutrient Databank boiled-rice serving. Unique English names across the Indian rows plus that Rice row: 81.
- Jain is tagged on 3 Indian rows. Egg is tagged on 1 (Egg curry), and that row is also tagged vegetarian. The diet filter treats the egg tag as not vegetarian. The mark follows the egg tag, so the square uses the brown triangle.
- There is no row whose English name is "thali". `daal` retrieval includes Lamb vindaloo because "dal" occurs inside "vindaloo". `chai` retrieval's third hit is Masala dosa. `CuisineDb.exactMatch` still refuses a name that maps to more than one canonical dish (Idli and Idli (2) both canonical "idli"). `FoodMatch.best` then keeps the shorter name.

These are catalog facts. They are not a camera accuracy.

The retrieval harness is `FoodEval` in `flutter_app/lib/domain/food_match.dart` (12 queries: daal, chapati, phulka, idly, dosai, sambhar, biriyani, sabzi, chawal, poha, rajma, chai). Run against the merged book it returned top-1 12/12 and top-3 12/12. That is string retrieval only.

## Household amounts that are cited

Weights are the published serving, not a guessed calorie count.

| Amount | Value | Source |
| --- | --- | --- |
| Roti / chapati | 36 g, 73 kcal in the book | Indian Nutrient Databank Chapati/Roti. 72.83 kcal at 202.31 kcal/100 g. https://www.anuvaad.org.in/nutrition-fact/chapati-roti/ |
| Idli | 25 g, 34 kcal | INDB Idli. 34.47 kcal at 137.54 kcal/100 g. https://www.anuvaad.org.in/nutrition-fact/idli/ |
| Plain dosa | 36 g, 138 kcal | INDB Plain dosa. 137.6 kcal at 380.91 kcal/100 g. The databank does not correct cooking yield, so this is the recipe weight. https://www.anuvaad.org.in/nutrition-fact/plain-dosa/ |
| Dal (sabut moong with tadka) | 226 g, 143 kcal | INDB published serving. https://www.anuvaad.org.in/nutrition-fact/green-gram-whole-with-baghar-sabut-moong-dal-with-tadka/ |
| Sambar | 257 g, 249 kcal | INDB published serving. https://www.anuvaad.org.in/nutrition-fact/sambar/ |
| Boiled rice | 300 g, 352 kcal | INDB Boiled rice (Uble chawal). https://www.anuvaad.org.in/nutrition-fact/boiled-rice-uble-chawal/ |
| Small katori | 155 ml | ICMR-NIN Dietary Guidelines for Indians 2024, Annexure I, small katori C8. The chip scales the dish's own per-gram macros at about 1 g per ml. That density is an assumption, not a measured food density. |
| Shared plate | half the plate | A share of the estimate, not a food-table serving. |

Vijayakumar A, Dubasi HB, Awasthi A, Jaacks LM. Development of an Indian Food Composition Database. Current Developments in Nutrition. 2024. IFCT 2017 (Longvah et al., NIN) covers raw foods and is not the source of these cooked servings.

The book rows that were updated are the roti, dal, idli (2), plain dosa, and sambar entries in `dishes.json`, plus regional idli, plain dosa, and sambar. Regional plates that still cite FNDDS or CoFID, including Andhra dal, were left as they are.

## Diet preference

`DietKind` is unset, vegetarian, eggetarian, non-vegetarian, vegan, or Jain. It is optional on the existing onboarding modes step and on the food page in settings. It filters search, staples, a one-tap thali, suggestion chips, and recalled foods that match a blocked dish. It does not hide the camera's own guess. Jain also drops names that contain onion, garlic, potato, aloo, or carrot.

The food screens tint through `DietPalette.scope` (`flutter_app/lib/theme/diet_palette.dart`). Unset returns the active palette unchanged. Vegetarian, vegan, and Jain use a green accent (`#146B45` on the light canvas, `#8FD4B0` on the dark canvas). Eggetarian and non-vegetarian use terracotta (`#8A4B28` / `#E2B08A`). Contrast against the canvas is at least 4.5:1 for each of those four pairs. Sage, Rose, and Sand in `palettes.dart` are not edited. The Indian mark is a green square with a dot, or a brown square with a triangle. Colour and shape travel together. Missed and locked states stay slate `#6B7785`. Red is not used for diet.

Search uses `FoodMatch` synonyms and a fuzzy score. Recent and frequent foods sort above the rest. Category chips cover breakfast, lunch, dinner, snacks, and drinks. Portion chips offer the household amounts for that dish. Targets stay at least 48 dp. Gentle mode hides the gram and calorie digits.

## Still worth doing, in order

1. Replace the remaining Indian rows that cite FNDDS, CoFID, or SR with a published Indian serving, the way roti, idli, dosa, dal, sambar, and boiled rice were replaced. Do not invent the calories.
2. Stop substring hits such as vindaloo for "dal", and stop Masala dosa ranking under "chai". Keep `CuisineDb.search` strict; the fuzzy path is `FoodMatch`.
3. A real "is this food?" model on the device, if one can run without a new paid service. The current gate only catches a flat gray frame.
4. Multi-item boxes on a thali, a reference object for scale, and a held-out photo set with top-1 and top-3. Those need labeled photos this repo does not have, so they are not claimed here.
5. Barcode and voice remain fallbacks. They are not a substitute for the photo path.
