# Night Bounty Hub

A separate Blox Fruits Auto Bounty prototype, based on the visible workflow in the supplied MP4 and a clean-room review of the public `RJRHub/AutoBounty` reference.

## Included

- Compact Nidal-inspired Liquid Glass HUD with a deep navy glass surface, violet/cyan accents, 22 px panel radius, luminous gradient outlines, and spring-like hover/press feedback.
- The window remains exactly 520 × 356 px; the existing cards, button rows, positions and control dimensions are retained while the visual skin and micro-animations are updated.
- Settings persistence follows the Nidal Hub pattern: loads from `NightBountyHub.json`, saves option changes automatically, and restores them on the next launch. `AutoBounty` always resets to paused; active target/session state is never restored.
- Session bounty, elapsed time, kills and current target details remain on the same compact dashboard.
- Cinematic target acquisition: smooth camera pan/zoom to a three-quarter view of the selected player, followed by continuous spectate tracking while the local character independently approaches using the Nidal-style WalkSpeed+jump controller.
- Target profile headshot, animated lock ring, status transitions, animated accent line, panel entrance and button hover/press feedback.
- `VIEW ON/OFF` button to toggle spectating without disabling target selection or chase.
- Optional long-range Fast TP using the game's `requestEntrance` server mechanism and a fixed allowlist of known entrances for the detected Sea; lookup is keyed by Sea rather than a single PlaceId, and recognizes the known current PlaceIds for all three Seas. It activates beyond 1,000 studs only when an entrance meaningfully shortens the route, then the regular Nidal-style WalkSpeed chase takes over. `TP ON/OFF` toggles it.
- Target filtering for living players, PvP-enabled status, safe-zone markers, same-team players and configurable level/distance limits.
- Target lock timeout and temporary skip list.
- Auto-equip preference for a selected weapon family (Melee by default).
- Target chase uses Nidal Hub's WalkSpeed enforcement pattern at `250`, with continuous forward movement and an automatic jump on landing. Movement input is applied at `PreSimulation` while Roblox's default movement controls are temporarily disabled, then restored on pause/cleanup. While START is active, Nidal-style character noclip is enforced through `PreSimulation` and new-part/respawn hooks, and High Jump is set to `100` (`JumpPower` or `JumpHeight`, according to the Humanoid setting). Original collisions and jump settings are restored on pause or script cleanup. Normal chase no longer uses `LinearVelocity`, anti-gravity or forced CFrame steering.
- Optional PvP enable, Buso, Ken, V3, Soru, fast attack, skill-key input and low-health escape.
- Server-browser hop with staggered parallel page scanning, one retry per failed page, random selection from matching servers, fallback filters when the preferred player/region range has no match, and a visited-server list to reduce repeat hops.
- Hop execution is asynchronous so the UI does not freeze; bounty scanning pauses while a hop is in progress, and teleport-init failures/timeouts are surfaced in the HUD.
- Auto-reexecution is queued with the repository's raw GitHub URL by default when the executor exposes `queue_on_teleport`, `queueonteleport`, `syn.queue_on_teleport` or `fluxus.queue_on_teleport`.
- Start/Pause, Skip Target, Hop Server and Reset HUD controls.

## Settings persistence

Night Bounty stores its preferences in `NightBountyHub.json` in the executor's file workspace. It uses the executor file APIs (`readfile`, `writefile`, `isfile`) with Roblox `HttpService` JSON encoding, loads settings before creating the menu, and automatically saves detected changes. The aimbot options and selected skill keys are included. `AutoBounty` is intentionally excluded so a new launch never starts hunting automatically. `Walk on Water` is restored when it was enabled at the previous exit.

Persistence requires the executor to support the file APIs. Without them, the menu still runs but preferences cannot be retained across launches.

## Load

Raw script URL:

```text
https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NightBountyHub.lua
```

Executor load string:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NightBountyHub.lua"))()
```

To allow the script to queue itself after a hop, set the loader URL before execution:

```lua
getgenv().NIGHT_BOUNTY_LOADER = "https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NightBountyHub.lua"
loadstring(game:HttpGet(getgenv().NIGHT_BOUNTY_LOADER))()
```

## Camera behaviour

When a target is acquired, the camera temporarily enters Scriptable mode and eases toward a camera position behind and above that target. After the initial lock-on, it continues following their current position while `UpdateChase` independently steers the local character toward them. Clearing/skipping a target restores the original camera subject and camera type. The `VIEW ON/OFF` button disables only the spectate camera; target selection and chase remain active.

While spectating on PC, **hold right mouse button and drag** to orbit around the target. Use the **mouse wheel** to zoom in or out. The orbit sta## Long-range approach

When `TP` is enabled and the selected target is more than 1,000 studs away, the script detects the current Sea and finds its nearest known entrance before calling the game's `CommF_:InvokeServer("requestEntrance", position)` mechanism. Entrance lists are keyed by `Sea 1`, `Sea 2` and `Sea 3`, not by one PlaceId, because Roblox uses multiple PlaceIds for the same Sea. Sea detection includes the known IDs `2753915549`, `85211729168715`, `113741252407134` and `114279672983750` for Sea 1; `4442272183` and `79091703265657` for Sea 2; and `7449423635` and `100117331123089` for Sea 3. It only makes the request when that known entrance is at least 500 studs closer to the target than the current position. The script then verifies that the character actually moved before handing the final approach back to the normal Nidal-style WalkSpeed chase. It does not set the character's CFrame to an arbitrary player position, does not call Gravity F, and falls back to normal chase if the game does not accept or complete the entrance request.e entrance request. The supported entrance allowlist currently covers the three standard Blox Fruits Sea PlaceIds.

## Combat and race options

The chase uses the same WalkSpeed reapplication pattern as Nidal Hub, with a default of `250`. While START is active, character noclip is enabled so the avatar can pass through walls, and High Jump is set to `100` using the Humanoid's active jump property (`JumpPower` or `JumpHeight`). The noclip and jump assists remain active while the bounty search runs, including brief periods without a locked target; they are restored when START is paused or the script is stopped. On respawn, both are rebound to the new character. While a target is selected, Night Bounty continually moves toward it and triggers a jump when grounded, imitating the forward+jump use described for Nidal Hub. Older saved ChaseSpeed values above `250` are clamped when loaded. The old flight-based chase and its forced root CFrame rotation are not used for normal pursuit.

- **ALL SKILLS** rotates through the skill keys of the tools found in Character/Backpack: Melee (Z/X/C), Sword (Z/X), Blox Fruit (Z/X/C/V) and Gun (Z/X). The fruit F skill is deliberately excluded from automatic cycling. Only one Roblox Tool can be equipped at a time, so Night Bounty equips each item in turn. Skills are attempted when the selected target is within 140 studs; unavailable mastery/cooldown moves are ignored by the game.
- The normal M1/register-hit attack is limited to targets within 35 studs, but it is skipped entirely while a Melee tool is equipped, so automatic punches are disabled. Automatic M1 remains available for Blox Fruit and Gun tools; melee abilities Z/X/C continue through ALL SKILLS.
- **V3** sends the game's `ActivateAbility` request every two seconds while enabled.
- **V4** checks `RaceEnergy` and `RaceTransformed`, then calls the `Awakening` RemoteFunction when it is available. The character must have the required race state/energy.
- **INSTINCT / Observation Haki** is enabled by default. While Auto Bounty is running, Night Bounty checks the local `KenActive` state and presses `E` at a 1.5-second retry interval only when Instinct is not active. The `INSTINCT ON/OFF` button controls this separately; turning it off does not press `E` and therefore does not intentionally deactivate an already-active Instinct.
- **WATER** applies the Nidal Hub-style local `WaterBase-Plane` size change while enabled and restores the original size when disabled.

## Aim options

The **AIMBOT MENU** button opens a separate settings page inside the same 520 × 356 px window; it does not resize the Night Bounty panel. The page mirrors the options visible in the supplied Nidal-style settings reference:

- **M1 R Aimbot** redirects local Mouse Hit/Target reads while the M1/R input window is active.
- **Skill Aimbot** redirects the game's shared Mouse module and Mouse Hit/Target reads during the selected skill-key activation window. Skill-key presses are tracked separately from M1/R input.
- **Aimbot Skills** is a multi-select list for Z, X, C, V and F. All five are selected by default.
- **Silent Aim Method** offers **Closest Player** (default) and **Selected Player**. Selected Player uses the player currently locked by Night Bounty. There is no cursor-relative targeting mode.
- **360° Aim** allows the Closest Player and Selected Player methods to lock players outside the camera view. When disabled, those methods are limited to on-screen targets.
- **Aim Prediction** estimates movement from recent position samples, distance and network ping. Prediction applies to skills only.
- **Target Players** enables or disables player candidates.
- **Team Check** skips player names in the game's Allies list and players on the same Marines team, following Nidal Hub's team-check logic. It is off by default and is saved with the other aimbot options.

The defaults match the supplied settings screenshot: M1/R, Skill Aim, 360° Aim, Aim Prediction and Target Players are enabled; all five skill keys are selected; method is Closest Player. The cursor-following FOV circle and automatic camera rotation have been removed from the silent-aim path.

Aim redirection is executor- and game-version-dependent. It requires compatible hook support (notably `hookmetamethod` and raw metatable access for the shared Mouse-module path). The settings page can appear even when a particular executor does not expose those APIs.

## Important limitations

- This is a prototype, not a verified production Auto Bounty. Blox Fruits remotes, anti-cheat checks, server-browser behaviour and PvP rules can change. Fast attack and skill aim may require version-specific work.
- The script has not been run inside Roblox or an executor in this environment. Only static source review is possible here.
- It does not duplicate the source code of `RJRHub/AutoBounty`. The reference repository currently declares no license, so this project reimplements the observed features instead of republishing its code.
- Use responsibly and understand that third-party executors and automation may violate Roblox or game rules and can put an account at risk.
