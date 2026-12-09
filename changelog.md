### v13 - Ultimate Deep Cleaner (Improved)
* Rebuilt from the original V13 script into a proper MMT-Extended Magisk/KernelSU module
* Added Magisk/KernelSU **Action button** (`action.sh`) - tap to clean on demand
* Added **WebUI** (`webroot/index.html`) with toggles for every cleaning step (English + Hindi hints, Safe/Caution/Aggressive badges), Save / Run / Log viewer
* Added `config.sh` - cleaner reads toggles on every run (WebUI writes it)
* Fixed `pm trim-caches 999G` (it trims *to* 999G, i.e. does nothing) - now optional light trim to 100M
* Added file logging (`/data/local/tmp/ultimate_cleaner.log`) + status file for WebUI
* Added lock file with already-running guard, root check message, `free` fallback to `/proc/meminfo`
* `clean_dir` now also removes empty sub-dirs and counts deleted files
* `df` parsing hardened (`awk NR==2`), guards against empty/`/` paths and symlinks
* New optional steps: gallery thumbnails, boot auto-clean (`service.sh`, OFF by default)
* Removed pointless `sleep 5`; `am kill-all` kept but toggleable (default ON, as in original)
