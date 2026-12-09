# Ultimate Deep Cleaner (Magisk / KernelSU Module)

Deep cache cleaner built on **[MMT-Extended](https://github.com/Zackptg5/MMT-Extended)**.
Clean on demand with the **Action button** or the **WebUI** — every cleaning step is toggleable.

> **Requires:** Magisk 20.4+ / KernelSU 0.6.6+ / APatch, Android 8.0+ (API 26+), root.

---

## Features

- **Action button** — tap it in Magisk/KernelSU manager whenever you want a deep clean. Output shows in the manager.
- **WebUI** — open it from the manager (Module → WebUI). Toggle each step, Save, Run, and watch the live log.
- **Config file** (`config.sh`) — the cleaner reads toggles on every run. WebUI writes this file.
- **Logging** — full log at `/data/local/tmp/ultimate_cleaner.log`, status (freed MB, file count) for WebUI.
- **Safe by design** — never touches app data/files, `Android/obb` (game data), or `package_cache`.

## What it cleans (15 steps)

| # | Step | Default | Risk |
|---|------|---------|------|
| 1 | Storage & RAM snapshot (before) | ON | Safe |
| 2 | `pm trim-caches` (light trim to 100M/app) | OFF | Caution |
| 3 | Internal app cache (`/data/user/*/cache`) | ON | Safe |
| 4 | External app cache (`/sdcard/Android/data/*/cache`) | ON | Safe |
| 5 | Code cache DEX/ART (`code_cache`) | ON | Safe |
| 6 | Old temp files (`/data/local/tmp`, +7 days) | ON | Safe |
| 7 | Crash reports (`/data/anr`, tombstones, dropbox, +7 days) | ON | Safe |
| 8 | Termux `.deb` cache | ON | Safe |
| 9 | Gallery thumbnails (`.thumbnails`) | OFF | Caution |
| 10 | Kill background apps (`am kill-all`) | ON | Aggressive |
| 11 | Filesystem sync | ON | Safe |
| 12 | Kernel cache drop (`drop_caches=3`) | ON | Caution |
| 13 | Memory compaction (`compact_memory=1`) | ON | Safe |
| 14 | ZRAM compaction | ON | Safe |
| 15 | Final report (storage diff, RAM, ZRAM, PSI) | ON | Safe |

## What was fixed vs the original V13 script

- **`pm trim-caches 999G` did nothing** — it trims *to* 999G, not *by* 999G. Now optional light trim to 100M; the real work is the per-app manual delete.
- **No logging** — now every line goes to stdout *and* `/data/local/tmp/ultimate_cleaner.log`.
- **Silent root exit** — now prints a clear error.
- **No run guard** — added lock dir; second run aborts with a message instead of double-cleaning.
- **`free` may not exist** — falls back to `/proc/meminfo`.
- **Fragile `df` parsing** — now `awk 'NR==2'`.
- **Empty dirs left behind** — `clean_dir` also removes empty sub-dirs and counts deleted files.
- **No safety guards** — skips symlinks, empty paths, and `/`.
- **Pointless `sleep 5`** — removed. `am kill-all` kept but toggleable (default ON, as in original).

## Install

1. Download `Ultimate-Deep-Cleaner-v13.zip` from this repo (or build it yourself, see below).
2. Magisk/KernelSU manager → Modules → **Install from storage** → pick the zip → Reboot.
3. Open the module → tap **Action** to clean, or open **WebUI** to change toggles.

## WebUI

- Open from the manager: **Modules → Ultimate Deep Cleaner → WebUI**.
- Each toggle has an English label, a Hindi hint, and a **Safe / Caution / Aggressive** badge.
- **Save settings** writes `config.sh`. **Run cleaner now** runs in the background and streams the log.
- If you open `webroot/index.html` in a normal browser, it runs in **demo mode** (no bridge): toggles are preview-only and Save downloads `config.sh` — copy it to `/data/adb/modules/ultimate-deep-cleaner/config.sh`.

## Config (`config.sh`)

```sh
CLEAN_APP_CACHE=1        # internal app cache
CLEAN_EXTERNAL_CACHE=1   # /sdcard/Android/data cache
CLEAN_CODE_CACHE=1       # DEX/ART code cache
CLEAN_TMP=1              # old .tmp/.temp (+7 days)
CLEAN_CRASH=1            # old crash reports (+7 days)
CLEAN_TERMUX=1           # Termux .deb cache
CLEAN_THUMBNAILS=0       # gallery thumbnails (regenerate on next open)
KILL_ALL=1               # am kill-all (apps restart)
DROP_CACHES=1            # drop_caches=3
COMPACT_MEMORY=1         # compact_memory=1
ZRAM_COMPACT=1           # zram compact
PM_TRIM=0                # pm trim-caches 100M
BOOT_CLEAN=0             # auto-clean after boot (service.sh)
```

## Build the zip yourself

```bash
zip -r Ultimate-Deep-Cleaner-v13.zip \
  module.prop customize.sh action.sh cleaner.sh config.sh service.sh uninstall.sh \
  META-INF common webroot system
```

> MMT-Extended strips `#` comment lines from `*.sh` on install — harmless here, since every script is run via `sh` (shebang not required).

## Safety notes

- App **data/files** (logins, photos, chats) are never deleted — only `cache` / `code_cache`.
- `Android/obb` (game data) is never touched.
- `package_cache` is never touched (deleting it breaks app updates).
- After a code-cache clean, apps open slightly slower the first time (they recompile).
- `KILL_ALL` restarts background apps. Turn it OFF if that annoys you.
- `BOOT_CLEAN` slows boot a little. OFF by default.

---

## Hindi me samjho

Ye ek **Magisk/KernelSU module** hai (MMT-Extended template se bana hai). Isme 2 cheezein hain:

1. **Action button** — Magisk/KernelSU manager me module ke andar "Action" button hoga. Jab marzi ho, dabao — deep clean chal jayega aur result screen par dikhega.
2. **WebUI** — manager se WebUI kholo. Har cleaning step ka toggle hai, Hindi me samjhaya hai ki kya hoga. Jo chahiye ON rakho, baaki OFF. Phir **Save** → **Run cleaner now**.

**Kya saaf hota hai:** apps ka cache, code cache, purani temp files, crash reports, Termux cache, RAM/ZRAM compaction.

**Kya safe hai:** tumhara data (photos, login, chats), game data (obb), kuch delete nahi hota. Sirf cache saaf hota hai.

**Dhyaan do:** "Kill background apps" ON hai to saare background apps band honge aur restart honge. Pasand na ho to WebUI se OFF kar do.
