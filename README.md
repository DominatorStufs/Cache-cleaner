# Ultimate Deep Cleaner (Magisk / KernelSU Module)

Deep cache cleaner built on **[MMT-Extended](https://github.com/Zackptg5/MMT-Extended)**.
Clean on demand with the **Action button** or the **WebUI** — every cleaning step is toggleable.

> **Requires:** Magisk 20.4+ / KernelSU 0.6.6+ / APatch, Android 8.0+ (API 26+), root.

---

## Action button

Tap **Action** in the Magisk/KernelSU manager. It prints a progress bar and a short summary — not a wall of text:

```
  Ultimate Deep Cleaner
  --------------------------------

  [=-------------------]   8%  Scanning
  [===-----------------]  16%  App caches (trim off)
  [=====---------------]  25%  App cache
  ...
  [====================] 100%  Memory

  Done in 6s

  Files cleaned     1284
  Folders emptied   96
  Space freed       1.2 GB
```

Per-folder detail goes to the log file instead of the screen:
`/data/local/tmp/ultimate_cleaner.log`

Modes: `sh cleaner.sh` (default, shown above) · `--quiet` (summary only, used by WebUI and boot) · `--full` (everything + log dump, for debugging).

## WebUI

Open from the manager: **Modules → Ultimate Deep Cleaner → WebUI**.

- Toggles grouped into *What gets cleaned* and *How it behaves*, each with one line explaining the trade-off.
- A live progress line during a run, then the last run's file count, space freed and duration.
- Activity log written by the cleaner, viewable in the page.
- Light and dark theme, following your system setting.
- Opened in a normal browser it stays in **preview mode** — toggles work, but change nothing on the device.

## What it cleans (12 steps)

| # | Step | Default | Note |
|---|------|---------|------|
| 1 | Scan | always | free space before |
| 2 | Platform trim (`pm trim-caches 100M`) | OFF | light trim before the sweep |
| 3 | Internal app cache (`/data/user*/*/cache`) | ON | app data untouched |
| 4 | External app cache (`Android/data/*/cache`) | ON | OBB untouched |
| 5 | Code cache DEX/ART | ON | slower first launch |
| 6 | Stale temp files (+7 days) | ON | `.tmp` / `.temp` only |
| 7 | Crash + ANR reports (+7 days) | ON | anr, tombstones, dropbox |
| 8 | Termux `.deb` cache | ON | Termux only |
| 9 | Gallery thumbnails | OFF | rebuilt on next open |
| 10 | Close background apps (`am kill-all`) | ON | apps restart |
| 11 | Filesystem sync | always | — |
| 12 | Drop caches + memory/ZRAM compaction | ON | kernel permitting |

## What was fixed vs the original V13 script

- **`pm trim-caches 999G` did nothing** — it trims *to* 999G, not *by* 999G. Now an optional 100M trim; the real work is the manual per-app sweep.
- **No logging** — everything now goes to `/data/local/tmp/ultimate_cleaner.log`.
- **Silent root exit** — now prints a clear message.
- **No run guard** — lock dir; a second run aborts instead of double-cleaning.
- **`free` may not exist** — falls back to `/proc/meminfo`.
- **Fragile `df` parsing** — now `awk 'NR==2'`.
- **Empty folders left behind** — `clean_dir` removes empty sub-dirs and counts what it deleted.
- **No safety guards** — skips symlinks, empty paths and `/`.
- **Unreadable output** — a thousand `[CLEAN] ... (0 files)` lines replaced by a progress bar and a 3-line summary; detail is kept in the log.
- **Pointless `sleep 5`** removed.

## Install

1. Take `Ultimate-Deep-Cleaner-v13.zip` from this repo.
2. Magisk/KernelSU manager → Modules → **Install from storage** → pick the zip → reboot.
3. Open the module → **Action** to clean, **WebUI** to change settings.

## Troubleshooting

**"Cleaner pehle se chal raha hai" / "already running"**
A earlier run was killed (usually by closing the Action screen) before it could clean up.
From v13.2 the cleaner checks the pid stored in the lock and clears it automatically if that
process is gone. If you still see it, a run really is active — the message shows the pid:

```sh
kill <pid>                       # stop it
rm -rf /data/local/tmp/ultimate_cleaner.lock   # or clear the lock
sh /data/local/tmp/.../cleaner.sh --force       # or force a run
```

## Config (`config.sh`)

```sh
CLEAN_APP_CACHE=1        # internal app cache
CLEAN_EXTERNAL_CACHE=1   # /sdcard/Android/data cache
CLEAN_CODE_CACHE=1       # DEX/ART code cache
CLEAN_TMP=1              # old .tmp/.temp (+7 days)
CLEAN_CRASH=1            # old crash reports (+7 days)
CLEAN_TERMUX=1           # Termux .deb cache
CLEAN_THUMBNAILS=0       # gallery thumbnails
KILL_ALL=1               # am kill-all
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

> MMT-Extended strips `#` comment lines from `*.sh` on install — harmless here, since every script is run through `sh` (the shebang is not required at runtime).

## Safety

- App **data and files** (logins, photos, chats) are never deleted — only `cache` / `code_cache`.
- `Android/obb` (game data) is never touched.
- `package_cache` is never touched (deleting it breaks app updates).
- After a code-cache clean, apps open slightly slower once.
- `KILL_ALL` restarts background apps. Turn it OFF if that bothers you.
- `BOOT_CLEAN` slows boot slightly. OFF by default.

---

## Hindi me

**Action button** — Magisk/KernelSU manager me module ke andar "Action" dabao. Ab bas ek progress bar aur 3 line ka result aayega (kitni files, kitni jagah free, kitna time) — pehle jo hazaaron line ka list aata tha wo ab log file me chala gaya hai.

**WebUI** — manager se WebUI kholo. Do hisson me settings hain: "kya saaf hoga" aur "kaise behave karega". Har option ke saath ek line me likha hai uska asar kya hoga. Phir **Run cleaner** dabao — progress line chalti dikhegi.

**Safe kya hai:** tumhara data (photos, login, chats) aur game data (obb) kabhi delete nahi hota. Sirf cache saaf hota hai.

**Dhyaan do:** "Close background apps" ON hai to background apps band honge aur restart honge. "Clean at boot" ON karne se boot thoda slow hoga.
