# Backup, export and restore (0.7)

Settings → Backup & export.

- **Encrypted backup** (`.sfbackup`): the user picks a location with the system file picker (Storage Access Framework), so it can go to Downloads, Drive and so on. The password must be at least 8 characters.
- **Restore**: opens a `.sfbackup` file (or a plain JSON file). Meals and fasts are de-duplicated (meals by timestamp+name, fasts by start time), so restoring twice does not double anything. A wrong password or a damaged file shows an error and changes nothing.
- **Export CSV**: a zip containing `meals.csv` and `fasts.csv` (UTF-8, RFC 4180 quoting, local ISO times).

## Contents
JSON `{version, exportedAt, meals[], fasts[], water[], weights[], prefs{}}`.
`prefs` covers only `Backup.PREF_KEYS`, which are targets, protocol, theme, profile, cycle settings and program state. **It does not include** the Gemini API key, the Premium flag (Play restores purchases) or meal photos.

## File format
```
"SNAPFAST1" (9 bytes ASCII) | salt (16 bytes) | IV (12 bytes) | AES-256-GCM ciphertext+tag
key = PBKDF2WithHmacSHA256(password, salt, 210 000 iterations, 256 bit)
```
The salt and IV are random for every backup. GCM authenticates the data, so a wrong password or a modified file fails to decrypt. Without the password a backup cannot be recovered; the app says so.

## Tested
- Unit test: JSON → encrypt → decrypt round trip, wrong password throws, ciphertext contains no plaintext, CSV quoting.
- Emulator: backup to Downloads (8,854 bytes, header `SNAPFAST1`); `pm clear`, then restore gave "Restored 39 meals and 13 fasts"; a wrong password showed the error; the CSV zip contents were checked.
