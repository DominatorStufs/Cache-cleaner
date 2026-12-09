### v13.2 - stale lock fix
* Fixed "Cleaner pehle se chal raha hai" after a run was killed: the lock folder is no longer trusted on its own
* The lock now stores its pid. If that pid is dead, the stale lock is removed automatically and the run continues
* Locks left by v13 (no pid file) are detected as stale after a 1 second grace period
* Added `--force` to clear the lock manually; while a run is genuinely active it now shows the pid and how to stop it
* The cleaner survives the manager closing the Action screen (SIGPIPE) instead of dying and leaving the lock behind
* Cleaning is ~2x faster: file counting and deletion happen in a single `find` pass
* `uninstall.sh` now removes the log, status, progress and lock files

### v13.1 - cleaner output + WebUI rebuilt
* Action button no longer dumps one line per folder (thousands of `[CLEAN] ... (0 files)`); it now shows a progress bar and a 3-line summary
* Added three output modes: default (progress + summary), `--quiet` (summary only, used by WebUI and boot), `--full` (detail + log dump)
* Per-folder detail moved to `/data/local/tmp/ultimate_cleaner.log`; zero-file folders are no longer logged
* Added a machine-readable progress file so the WebUI can show a live progress line
* WebUI redesigned: light/dark paper theme, serif headings, mono labels, two logical groups, one plain-English line per toggle
* Replaced fake `input::after` switches with real track + knob markup (worked in Chrome, invisible elsewhere)
* Fixed WebUI hanging on KernelSU: `ksu.exec` is synchronous — the bridge now covers sync, Promise and callback APIs
* Added "last run" stats (files, space freed, duration) read from the status file
* Still no network requests, no external fonts, no telemetry

### v13 - initial module
* Rebuilt the V13 script into an MMT-Extended Magisk/KernelSU module
* Action button, WebUI, `config.sh` toggles, `service.sh` boot option
* Fixed `pm trim-caches 999G` (it trimmed *to* 999G, i.e. did nothing) — now optional 100M trim
* Added logging, run lock, root error message, `free` fallback, `df` parse fix, empty-dir cleanup, safety guards
