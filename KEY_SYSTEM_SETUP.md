# Key system setup

## How it works end-to-end

1. **You maintain** a GitHub repo with a plain-text file of valid keys, one per line.
2. **User clicks** your Linkvertise/Lootlabs shortener link (`LINK_URL` in the hub).
3. **Linkvertise** makes them watch ads / complete tasks → pays you per completion.
4. **At the end**, Linkvertise's custom destination page shows them a current valid key.
5. **User pastes** the key into the hub's Key tab and clicks Validate.
6. The hub **fetches** your `KEY_URL` (the raw keys list), checks the pasted key is in it, and if so flips `Config.Premium = true` and saves the key to disk for next session.

## Setup steps

### 1. Create the keys repo

- Make a **public** GitHub repo (or reuse your main one with a separate file).
  - Example: `https://github.com/SpamInhaler237/dathub-keys`
- Create a file `keys.txt` with one key per line:
  ```
  DATHUB-ALPHA-2026-ABCD1234
  DATHUB-ALPHA-2026-WXYZ5678
  DATHUB-TIER1-WINTER-XY99Z
  ```
- Commit.

### 2. Get the raw URL

- Open the file on GitHub → click the Raw button.
- URL looks like:
  `https://raw.githubusercontent.com/SpamInhaler237/dathub-keys/main/keys.txt`
- Paste this into `dat_hub.luau` line where `KEY_URL` is declared.

### 3. Set up the shortener (Linkvertise)

- Make a free account at linkvertise.com.
- Create a new link. Set the destination URL to a small landing page you
  control (GitHub Pages, Carrd, Pastebin, anything that can display text).
- On the landing page, display **ONE** of your current valid keys.
- Grab the Linkvertise URL (looks like `https://linkvertise.com/0/abc123`).
- Paste it into `dat_hub.luau` as `LINK_URL`.

### 4. Alternative shorteners

Same idea for Lootlabs, LootDestiny, Workink, etc. All of them:
- Pay per completion (fractions of a cent)
- Let you set a custom destination
- Can route through multiple ad steps

### 5. Rotate keys

- Edit `keys.txt`, remove old keys, add new ones.
- Update the Linkvertise landing page to show a new key.
- Old keys stop working for new users immediately.
- Users with the old key saved locally keep access until you rotate again
  AND they're forced to re-validate (currently they re-validate only if
  they clear and re-enter).

### 6. Rebuild + publish

After every change to `dat_hub.luau`:

```powershell
cd C:\Users\Hayden\AppData\Local\Temp\claude\s\747057832746\scratchpad
.\build_obf.ps1
```

Then upload `dat_hub_obf.luau` → your repo as `main.lua` (or whatever
your public loadstring URL points to).

## What users paste into their executor

```
loadstring(game:HttpGet("https://raw.githubusercontent.com/SpamInhaler237/dahtrainer/main/main.lua"))()
```

## Threat model — HONEST

Any client-side key check CAN be bypassed. Common dodges:

- `hookfunction(game.HttpGet, function() return "VALIDKEY" end)` → every
  key check returns a value they control.
- Edit `Config.Premium = true` with an executor's getgenv / eval.
- Write a fake `DatHub/key.txt` that passes your validator.

Our obfuscation (XOR cipher + anti-dump check) stops drive-by thieves
but NOT a serious RE. Standard Roblox cheat-hub key systems have the
same limitation — they rely on most users not knowing how to bypass.

## Earnings reality

- Linkvertise ~$0.50-$2.00 per 1000 completions depending on region.
- Lootlabs similar.
- If your hub gets 10K users in a month and they each re-key weekly →
  ~40K link completions → ~$20-80/month.
- Scale with promotion, Discord server, YouTube videos, etc.

## Files involved

- `dat_hub.luau` — source. Edit `KEY_URL` and `LINK_URL` near the top.
- `dat_hub_obf.luau` — obfuscated output. Publish this.
- `build_obf.ps1` — obfuscator script.
- `keys.txt` — your GitHub-hosted key list (NOT in this folder — lives
  in your public GitHub repo).
