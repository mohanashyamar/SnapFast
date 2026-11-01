# Optional Gemini cloud vision

1. Get an API key from Google AI Studio.
2. Either paste it in Settings → AI analyzer → Gemini API key (stored only on the device), or for your own builds add to `local.properties` (git-ignored, never committed):
   ```
   GEMINI_API_KEY=your-key
   GEMINI_MODEL=gemini-2.5-flash   # optional
   ```
   Environment variables of the same name also work (CI).
3. Choose "Gemini cloud vision" as the analyzer.

The photo is sent to `generativelanguage.googleapis.com` (model `generateContent`, JSON output). Returned dish names are matched to the bundled dish database and its macros are scaled to Gemini's gram estimate (source `gemini+db`); unmatched items keep Gemini's numbers. Any network/parse error falls back to the on-device analyzer. Do not ship a production app with an embedded key — use a server proxy.
