# The userdata function

A Neon Function that keeps each account's iPhone app data in the Jarvis-Dev database (`production` branch), so it follows the account to another phone and comes back after reinstalling the app.

## How it works

- **`GET /data`** returns your saved data and when it was saved, or `{ "data": null }` if nothing is saved yet.
- **`PUT /data`** with `{ "data": …, "savedAt": "…" }` saves it. An older save never replaces a newer one, so a phone that was offline can't wipe out newer changes from another phone.
- **Only your own data.** Who you are comes from your Neon Auth sign-in token (`Authorization: Bearer …`), never from the request, so nobody can read or change another account's data.
- **Encrypted on the phone.** The app encrypts each account's data with that person's own key (made from their password; `ios/CareerPilot/Shared/DataEncryption.swift`) and sends `{ "v": 1, "alg": "AES-GCM", "ct": "…" }`. This function has no key, so it can't read what it stores, and it refuses unencrypted saves.
- **One row per account** in the `user_data` table (`user_id`, `data` as the encrypted JSON above, `saved_at`). The function creates the table if it's missing.
- Saves over 512 KB are refused. The app's data is a few KB.

The app side is `ios/CareerPilot/Shared/CloudSave.swift`. It saves on the phone first (so it works offline), sends a copy a couple of seconds after a change, and keeps whichever copy is newer when the app opens. The shared demo account and the "near me" city aren't sent.

## Commands (from the project folder)

| Command | What it does |
| --- | --- |
| `npm run prod:deploy` | Deploys production (`neon deploy --branch production --no-env-pull`; no secrets file needed) |
| `npm run dev:deploy` | Deploys the development tier (its own Neon project; reads `.env.development`) |
| `npm run userdata:check` | Checks the TypeScript for mistakes |
| `neon functions get userdata` | Prints the function's URL |
| `neon logs query --source function --since 1h` | Shows recent requests and errors |
