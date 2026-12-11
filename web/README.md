# 日本語 Dojo — web version (PWA)

Plain HTML/CSS/JS, no build step. Uses the same JSON content as the iOS app (`data/` is a copy of `NihongoDojo/Resources/*.json`).

Run locally: `python3 -m http.server 8077 --directory web` then open http://localhost:8077

Install on iPhone: open the hosted URL in Safari → Share → Add to Home Screen. Works offline after first load.

Progress is stored in the browser (`localStorage`); clearing site data erases it.

Refresh data after content changes: `cp NihongoDojo/Resources/*.json web/data/` and bump `V` in `sw.js`.
