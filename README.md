# Night Bounty Hub

A separate Blox Fruits Auto Bounty prototype, based on the visible workflow in the supplied MP4 and a clean-room review of the public `RJRHub/AutoBounty` reference.

## Included

- Compact animated dark HUD with session bounty, elapsed time, kills and current target details.
- Cinematic target acquisition: smooth camera pan/zoom to a three-quarter view of the selected player, followed by continuous spectate tracking while the local character independently flies toward them.
- Target profile headshot, animated lock ring, status transitions, animated accent line, panel entrance and button hover/press feedback.
- `VIEW ON/OFF` button to toggle spectating without disabling target selection or chase.
- Optional long-range Gravity F rush when a Gravity fruit is equipped, with normal flight taking over once close; `G-TP ON/OFF` toggles it.
- Target filtering for living players, PvP-enabled status, safe-zone markers, same-team players and configurable level/distance limits.
- Target lock timeout and temporary skip list.
- Auto-equip preference for a selected weapon family (Melee by default).
- Chase flight controller using `LinearVelocity` and anti-gravity force, plus temporary noclip restoration.
- Optional PvP enable, Buso, Ken, V3, Soru, fast attack, skill-key input and low-health escape.
- Server-browser-based hop helper with a region/player-count filter.
- Start/Pause, Skip Target, Hop Server and Reset HUD controls.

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

While spectating on PC, **hold right mouse button and drag** to orbit around the target. Use the **mouse wheel** to zoom in or out. The orbit stays centered on the target while the character chase runs independently. Camera distance is limited to 7–55 studs.

## Long-range approach

When `G-TP` is enabled and a Gravity fruit with its `InFlight` state is present, the script requests the Gravity F movement for targets beyond 1,000 studs. Once the fruit movement ends, ordinary flight continues to close the final gap. Without that fruit, the regular high-speed flight controller remains in use. The ability/remote contract can change with game updates.

## Important limitations

- This is a prototype, not a verified production Auto Bounty. Blox Fruits remotes, anti-cheat checks, server-browser behaviour and PvP rules can change. Fast attack and skill aim may require version-specific work.
- The script has not been run inside Roblox or an executor in this environment. Only static source review is possible here.
- It does not duplicate the source code of `RJRHub/AutoBounty`. The reference repository currently declares no license, so this project reimplements the observed features instead of republishing its code.
- Use responsibly and understand that third-party executors and automation may violate Roblox or game rules and can put an account at risk.
