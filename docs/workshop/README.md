# Steam Workshop upload

Everything the Workshop item needs, kept with the mod so updates stay consistent.

Workshop item: [https://steamcommunity.com/sharedfiles/filedetails/?id=3838777743](https://steamcommunity.com/sharedfiles/filedetails/?id=3838777743) (ID 3838777743). Always upload updates to this item.

| Field | Value |
|---|---|
| Mod folder to upload | `%LOCALAPPDATA%\Firaxis Games\Sid Meier's Civilization VII\Mods\continuous-civ` (run `tools/deploy.ps1` first so it matches `main`) |
| Title | `Continuous Civilization (Beta)` |
| Preview image | [`docs/images/workshop-preview.jpg`](../images/workshop-preview.jpg): the logo, a carved plaster medallion C with a skyline from castle to skyscrapers on marble, 512 x 512 (rendered by `tools/blender/cc_logo_medallion.py`; see `tools/blender/README.md`). Replaces the 2026-11-14 "C of the Ages" art |
| Description | [`description.txt`](description.txt), in Steam's formatting codes (paste it as is) |
| Gallery images | No title card (the logo and the description banner already show the name and slogan). All 16:9 at native resolution (about 1780 x 1000), in this order: `empire.jpg`, `tech-tree.jpg`, `overbuild.jpg`, `triumphs.jpg`, `dedications.jpg`, `victories.jpg` |
| Banner in the description | `description.txt` starts with `docs/images/workshop-banner.jpg` (the slogan over the city on its gold line; `tools/blender/cc_banner.py --mode wide`). The name is not repeated in the description: Steam's title and the logo show it, loaded from the public GitHub repo |
| Visibility | The uploader offers Public, Friends Only and Private. **Friends Only** for a closed beta with Steam friends, **Public** to open it up (visibility can be changed later on the item's Steam page) |
| Change note (first upload) | `0.1.0-beta: first public beta.` |
| Change note (0.2.0) | `0.2.0-beta: World Age (costs rise for everyone together), Test of Time and every civilization's own civic tree, Triumphs and Dedications from all Ages, overbuilding, Military victory, Culture target 350 and Economic 8,000. Start a new game. Full list: github.com/ElChapoJoe/Continuous-Civilization/blob/main/CHANGELOG.md` |
| Change note (0.2.1) | `0.2.1-beta: fixes "Content Configuration Validation Failed" with the Ottomans DLC (BUILDING_CAMII); games with DLC or mod combinations never tested now start instead of failing; files reorganized, no gameplay change. Start a new game. Full list: github.com/ElChapoJoe/Continuous-Civilization/blob/main/CHANGELOG.md` |
| Change note (0.2.2) | `0.2.2-beta: Fleet, Squadron and Carrier Commanders can be built again; the Economic victory target now follows the game speed (16,000 on Standard, 24,000 on Epic); a new-Age banner when you reach your own Exploration or Modern. Start a new game. Full list: github.com/ElChapoJoe/Continuous-Civilization/blob/main/CHANGELOG.md` |
| Change note (0.2.3) | `0.2.3-beta: every civilization gets a free Fleet Commander on entering its Exploration (the AI never built its own); Mexico's Revolución no longer stacks its Happiness bonus from all three Ages; AI towns can't buy later-Age buildings early; the nine remaining civilization-pack wonders (Globe Theatre, Himeji Castle, Hwaseong and others). Start a new game. Full list: github.com/ElChapoJoe/Continuous-Civilization/blob/main/CHANGELOG.md` |
| Change note (0.2.4) | `0.2.4-beta: every land unit can now cross the Ocean once you have Cartography (military units used to need the Shipbuilding mastery). Start a new game. Full list: github.com/ElChapoJoe/Continuous-Civilization/blob/main/CHANGELOG.md` |
| Change note (0.2.5) | `0.2.5-beta: fixed units never being able to cross the Ocean when the Tonga DLC is active. Start a new game. Full list: github.com/ElChapoJoe/Continuous-Civilization/blob/main/CHANGELOG.md` |

## First upload
1. In Steam, open **Library**, switch the filter to **Tools**, and install **Sid Meier's Civilization VII Development Tools**.
2. Run `tools/deploy.ps1` so the Mods folder copy matches `main`.
3. Run `python -I tools/workshop_placeholders.py`. The uploader checks that every file the `.modinfo` lists exists inside the mod folder, but it doesn't understand references to the game's own files (`{age-exploration}data/...`), so it reports "Mod references files that are missing". The script adds empty placeholders at those paths; the game ignores them and still loads the real files from the player's install (verified: all test suites pass with them in place). `deploy.ps1` removes them again, so run this after every deploy.
4. Start the **Mod Uploader** from the development tools.
5. Point it at the mod folder above, then fill in the title, description, preview image and visibility from the table.
6. Upload, then open the item's page on Steam to check the description and add the extra screenshots.

## Updates
`tools/release.ps1` runs this list: with no switch it only checks (on `main`, clean and up to date, CHANGELOG top entry matching the modinfo version, a change-note row below, tag unused, `check_mod.py`); `-Prepare` deploys, adds the placeholders, tags locally and prints the change note to paste; after the upload, `-Publish` pushes the tag and creates the GitHub pre-release from the CHANGELOG entry.

- Bump `version` in `continuous-civ.modinfo` and add a `CHANGELOG.md` entry.
- Update the main `README.md` first (it is the source of truth), then bring `description.txt` in line: same tagline, features, victory targets and limitations, in Steam's formatting codes and kept shorter.
- Deploy, run `tools/workshop_placeholders.py`, then upload to the **same** Workshop item, with the changelog entry as the change note.
  In the uploader (development tools, `SteamWorkshopUploader.exe`): click **Begin**, select the row of item 3838777743, then click the **Upload a new version** link that appears under the list. The **Upload...** button at the top always creates a new item (it did on 2026-12-01: duplicate item 3849407452). The update form loads the item's title, description, preview, visibility and tags; only the change note needs typing. A signed-out view of the item page may show "hidden" for a minute or two after the upload.
- Subscribers get the update automatically; remind testers to start a new game.
