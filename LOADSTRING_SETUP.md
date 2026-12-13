# Publishing the obfuscated hub

## Files produced

- `dat_hub.luau` — original source (3572 lines, 119 KB). KEEP PRIVATE.
- `dat_hub_obf.luau` — obfuscated loader (478 KB, ~4x source size). Publish this.
- `build_obf.ps1` — the obfuscator. Re-run whenever you update the source.

## What the obfuscation does

1. **Triple-XOR byte cipher** — every byte of source XORed against three
   independent rotating keys (lengths 37 / 41 / 43 — coprime, so the
   combined period is 37×41×43 = 65,231 bytes before repeat).
2. **`\xFF`-escaped payload** — bytes are stored as hex escapes inside a
   Luau string, split into 4KB chunks concatenated at runtime. No obvious
   base64 signature for scrapers to pattern-match.
3. **Keys inlined as separate hex strings** — not a single master key.
4. **Anti-dump check** — refuses to run if `loadstring`'s C-closure source
   location is anything other than `[C]`, which catches most
   `hookfunction(loadstring, ...)` captures.
5. **Pre-zero cleanup** — the decoded source is overwritten to `nil` right
   after `loadstring` consumes it, so a late `getgc()` dump doesn't find it.
6. **No identifying metadata** — stripped the `--[[ dat_hub ]]--` banner and
   the `print("[dat_hub] loaded...")`. Loader runs silently.

## What this does NOT stop

- An executor with `hookfunction` applied BEFORE your loader runs (user
  pastes a dumper first, then your loadstring) — will capture plaintext.
- A patient reverse engineer with Synapse/Solara dumping `getgc()` snapshots.
- `getrenv`-based script enumeration if you call a global that references
  your functions.

If this matters, paste `dat_hub_obf.luau`'s CONTENT into Luraph.net
(their obfuscator) and use their output instead of this file. Takes
~2 minutes and gives bytecode-VM-grade protection.

## Hosting setup (GitHub Raw)

1. Create a new PRIVATE GitHub repo (keep it private so you can swap
   content without breaking users' loadstrings — same URL, different file).
2. Upload `dat_hub_obf.luau` as `main.lua` in the repo root.
3. Make the repo **public** (needs to be public for raw.githubusercontent).
4. Get the raw URL:
   `https://raw.githubusercontent.com/<you>/<repo>/main/main.lua`
5. Test with executor:
   ```lua
   loadstring(game:HttpGet("https://raw.githubusercontent.com/<you>/<repo>/main/main.lua"))()
   ```
6. Users paste that one-liner into their executor.

## Updating

When you change `dat_hub.luau`:
1. Run `.\build_obf.ps1` in PowerShell.
2. Commit + push `dat_hub_obf.luau` → repo as `main.lua`.
3. Every user's next launch picks up the new version automatically.

## Optional hardening

- **Key rotation per release**: edit `build_obf.ps1`, change the seed on
  line 7 (`[System.Random]::new(0x1A2B3C4D)` → any 32-bit int). Re-run.
  Old dumps using old keys stop decoding.
- **URL rotation**: use a redirector (bit.ly / tinyurl) that you can
  change the target of without users re-pasting.
- **Discord-gated loader**: write a small intermediate loader that pings
  your Discord bot for a per-user token before HttpGet'ing the real
  payload. Can revoke access per user. Not built here — would need a
  Discord bot host.
