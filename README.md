# Nidal Bounty Hub

Independent Blox Fruits bounty-hunting project with a compact target dashboard and automatic spectate.

## Dashboard

- Compact 553 × 280 dark dashboard based on the provided reference.
- Session card: bounty earned, elapsed time, kills and total bounty.
- Target card: avatar, player name, level, Sea, distance, bounty and health.
- Actions: Reset, Hop Server and Skip Target.
- Target spectating is enabled by default and follows the selected player while character chase runs independently.
- No Discord tab, invite, or Discord promotion.
- Auto Bounty starts automatically on load. The top Hunting/Idle status pill can pause/resume immediately; the ⚙ OPTIONS button opens a separate options window with dedicated START and PAUSE controls. The compact main panel keeps Reset, Hop Server and Skip Target.

## RJRHub-style options

The main dashboard design remains compact; the top **OPTIONS** button opens a separate configuration window with the same option groups used by the RJRHub AutoBounty reference:

- **Bounty:** Auto Bounty, Lock Time, Hold Weapon and Select Team.
- **Attacks:** Fast Attack, Fruit M1, Dragonstorm, Void Fruit M1, Auto Enable PvP, Auto Haki, Auto Ken, Auto V3, Auto Soru, Gravity F Teleport, Auto Flee and its HP threshold.
- **Skills:** Melee, Sword, Fruit and Gun skill-key selections, per-category V4-only gating, and per-key hold durations.
- **ESP:** enable/disable, name, level, health, distance, PvP state and font size.
- **Server:** region, player-count range, bounty range, max stay, manual hop and current server ID.
- **Settings:** Water Walk, FPS Boost, Auto Save and Auto Load.

START and PAUSE are separate buttons in the options header. The dashboard status pill remains a quick pause/resume control. Option changes are stored in `NidalBountyHub.json` when executor file APIs are available.

## Gravity F teleport

The long-range teleport uses the Gravity fruit's F skill. It does not use a local target-CFrame warp or a fixed map entrance as its primary teleport method.

- The Gravity fruit must be in Character or Backpack and expose an InFlight state object.
- If the fruit has a Level value, its mastery must be at least 50.
- Beyond 1,000 studs, the script equips Gravity and sends the F-skill request through the unnamed RemoteFunctions parented to the local Humanoid, using the target position as destination.
- It waits for the server to start Gravity flight, then repeatedly sends F with the current character CFrame to release the flight after the cast.
- A separate monitor handles a delayed server response that starts the flight after the initial wait has ended.
- If Gravity, mastery, the remote, or the server response is unavailable, the normal chase continues.

The Gravity F flow is an independent implementation of the sequence observed in the public RJRHub AutoBounty reference. The complete third-party script is not embedded in this repository.

## Integrated settings from the supplied RJR configuration

The settings are built into the script; no separate getgenv().Config table is required. Defaults are aligned with the supplied values where applicable, while AutoBounty intentionally remains paused until START is pressed.

- **Combat and movement:** AutoEnablePVP, AutoFlee, AutoFleeHP, GravityFleeRecoverHP, AutoHaki, AutoKen, AutoV3, AutoSoru, GravityTP, WaterWalk, HoldWeapon and SelectTeam.
- **Skill configuration:** MeleeSkills, SwordSkills, FruitSkills, GunSkills, per-weapon Hold durations and per-weapon V4Only gates. Hold values are clamped to 0.1–1.0 seconds; V4Only categories cast only while RaceTransformed is true.
- **ESP:** ESP toggle plus name, level, health, distance, PvP status and font-size settings. Player highlights and billboards are created locally and cleaned up when disabled.
- **Performance:** FPSBoost uses queued, reversible local visual changes. It avoids player characters, tools, GUI and hitboxes, and restores properties when disabled or the script is stopped.
- **Optional weapons:** Dragonstorm uses the game's current client combat validator when its debug upvalue signature is available. VoidFruitM1 uses the fruit LeftClickRemote. Both are disabled by default and depend on the current game build.
- **Server selection:** ServerRegion, HopPlayerRange, HopBountyRange, LockTime and MaxStaySeconds. Strict server candidates match region, player count and minimum bounty; relaxed region/any-server fallback remains available if there is no strict match. MaxStaySeconds requests a hop only after combat/bounty-risk status clears.
- **Config file:** AutoLoadConfig and AutoSaveConfig control NidalBountyHub.json when executor file APIs are available. Nested Hold, V4Only and skill lists are preserved.

### Defaults

| Setting | Default |
|---|---:|
| AutoBounty | On at launch |
| AutoEnablePVP / AutoHaki / AutoKen | On |
| AutoFlee / AutoFleeHP | On / 20% |
| GravityFleeRecoverHP | 90% |
| AutoV3 / AutoSoru / GravityTP | On |
| WaterWalk / FPSBoost / ESP | On |
| FastAttack / FruitM1 / Dragonstorm / VoidFruitM1 | Off |
| HopPlayerRange / HopBountyRange | 1–12 / >3m |
| LockTime / MaxStaySeconds | 98s / 360s |
| SelectTeam / ServerRegion | Pirates / Random |

## Load

Use this single loader; no RJRHub Config table or separate WindUI script is required:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NightBountyHub.lua"))()
```

## Compatibility and limitations

- The dashboard is recreated with Roblox UI primitives to match the supplied compact layout. It does not load RJRHub's separate multi-tab WindUI dependency.
- Gravity F, Dragonstorm and fruit remotes are game-version dependent. Dragonstorm also requires compatible debug upvalue APIs.
- FPSBoost is local visual optimization, not a server performance change. It avoids destructive edits to characters and tools and restores saved properties where possible.
- The code has been statically inspected and its GitHub contents verified, but it has not been executed inside Roblox or an executor in this environment.
- Third-party automation and executors may violate Roblox or game rules and can put an account at risk.
