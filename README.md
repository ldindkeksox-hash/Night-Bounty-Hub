# Nidal Bounty Hub

Independent Blox Fruits Auto Bounty project with a compact target dashboard and automatic spectate.

## Dashboard

- Compact 553 × 280 dark dashboard with Nidal Bounty Hub branding.
- Session card: bounty earned, elapsed time, kills and total bounty.
- Target card: player avatar, name, level, Sea, distance, bounty and health.
- Actions: Reset, Hop Server and Skip Target.
- Target spectating is enabled by default. The camera follows the selected player while the character chase runs independently.
- No Discord tab, invite link or Discord promotional text is included.

## Gravity F teleport

The long-range teleport uses the Gravity fruit F skill. It does not use a local CFrame warp or a fixed map entrance as its primary teleport method.

- The Gravity fruit must be in Character or Backpack and expose an InFlight state object.
- If the fruit has a Level value, its mastery must be at least 50.
- When the selected target is more than 1,000 studs away, the script equips Gravity and sends the F-skill request through the unnamed RemoteFunctions parented to the local Humanoid, using the target position as the destination.
- It waits for the server to start the Gravity flight, then repeatedly sends F with the current character CFrame to release the flight after the cast.
- A separate monitor handles a delayed server response that starts the flight after the initial wait has ended.
- The normal chase resumes after Gravity F, or continues normally if the fruit, mastery, remote or server response is unavailable.

This is an independent implementation of the Gravity F sequence observed in the public RJRHub AutoBounty source. The complete third-party script is not embedded in this repository.

## Launch configuration

The script accepts the main settings from the supplied getgenv().Config table:

- AutoBounty starts bounty hunting immediately when true.
- GravityTP enables Gravity F teleport.
- AutoEnablePVP, AutoFlee, AutoFleeHP, AutoHaki, AutoKen, AutoV3, AutoSoru and WaterWalk configure the corresponding options.
- HoldWeapon and SelectTeam configure weapon preference and Pirates/Marines selection.
- FastAttack and FruitM1 control automatic M1. MeleeSkills, SwordSkills, FruitSkills and GunSkills configure the skill cycle.
- LockTime, ServerRegion and HopPlayerRange configure target lock and server selection.
- AutoLoadConfig and AutoSaveConfig control local JSON settings loading and saving.

The launch config takes priority over locally saved preferences for the current run. Target spectating is enabled by default.

## Local settings

Preferences are stored in NidalBountyHub.json when the executor supports readfile, writefile and isfile.

## Load

Raw script URL:

```text
https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NightBountyHub.lua
```

Keep your full getgenv().Config table and getgenv().Language = "English" above this loader:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NightBountyHub.lua"))()
```

## Compatibility and limitations

- The RJRHub source imports a UI dependency called WindUI. This project recreates the supplied compact dashboard with Roblox UI primitives rather than loading the reference's separate multi-tab interface.
- Gravity F remote/state names and server behaviour can change with game updates.
- The repository has been statically inspected and its GitHub contents verified, but it has not been run inside Roblox or an executor in this environment.
- Third-party automation and executors may violate Roblox or game rules and can put an account at risk.
