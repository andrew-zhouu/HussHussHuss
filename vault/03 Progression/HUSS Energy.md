---
area: progression
status: implemented
updated: 2026-12-01
sources:
  - ServerScriptService/Server/HussService.luau
  - StarterPlayerScripts/Client/HussController.luau
  - ReplicatedStorage/Shared/Formulas.luau
---
# HUSS Energy

> [!success] Implemented

HUSS Energy is what a player builds by HUSSing and spends, all at once, on a show-off.

## How a HUSS becomes energy

Each HUSS is worth a base amount multiplied by:

- the **Lung Power** upgrade
- the **ball** and the **LOCK IN level** (one combined multiplier that also scales capacity)
- any **energy pass or timed boost**
- the **lock-in meter**, if the player is training in a zone. See [[Training Zones]]

> [!warning] Built on `rc-economy` (2026-12-01), not on `main`
> Outside every training zone (on a stage, in the street) a HUSS is worth `TOWN_HUSS_MULT`, Auto-HUSS's too: 1 for the launch, the proposal's quarter left off until something on screen explains it; in a zone, earned or not, it is as above (`HussService.apply`). The client predicts the bar with the same test of where the player stands (`HussController.placeMult`). Lung Power grows by `LUNG_POWER_GROWTH` a level (1.10; 1.08 before). Why, and the rest of that economy: [[Balancing]].

Energy stops at **capacity**, which grows with the Lung Capacity upgrade, the ball and the LOCK IN level. The combined result is computed in `Formulas.derive`.

## The HUSS HUSS HUSS rhythm

Every third HUSS in a row is the big one and counts extra. The streak resets if the player pauses for longer than `STREAK_TIMEOUT`. The client shows it as three escalating pops; the animation side is in [[HUSS Animation]].

## Input

- Tap or click anywhere, press F, or hold: holding repeats at `HOLD_REPEAT_RATE`.
- On touch screens there is a large HUSS button; taps on the world also count.
- The client predicts the gain immediately and sends taps to the server in small batches.

## Limits

- The server refills a token bucket at `MAX_HUSS_PER_SECOND`, so faster clicking than that earns nothing.
- **Auto-HUSS** (an upgrade, plus a pass) HUSSes without input, even while walking. It never fills the lock-in meter, so it does not earn a zone's bonus by itself. It runs on the server; since `ui-polish-2` (2026-11-30) the player's own client shows each automatic HUSS (the body, the ball, a tab on the energy bar with what it adds a second: [[HUD and Panels]]), and before that only other players saw it. Showing it changes nothing that is earned.
- HUSSing is blocked during a show-off.

## Spending it

A show-off spends all the energy the player has, and needs a minimum. Arriving with a full tank is a **FULL SEND**, which pays a bonus and reaches more of the crowd. See [[HUSS Power and Upgrades]].

**The minimum.** On `main` it is `SHOWOFF_MIN_FRACTION` of capacity.

> [!warning] Built on `progression-fixes`, not merged (2026-11-30)
> The minimum is `SHOWOFF_MIN_FRACTION` of the **driven tank** (`showMin` in `Formulas.derive`): the tank, or the tank Lung Capacity would give at the player's Lung Power level if that is smaller, without the Giant Lungs pass. With Lung Capacity no further on than Lung Power that is the same amount as before. With it further on, the tank holds more for a bigger show-off and SHOW OFF still opens where it would have without the extra levels. The server computes it and sends it with the other derived stats; the SHOW OFF button, the stage's glow, the tutorial and the server's check all read that one number. The reason, the trap it removes and its rollback are in [[Balancing]].

## Source

- [ServerScriptService/Server/HussService.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ServerScriptService/Server/HussService.luau)
- [StarterPlayerScripts/Client/HussController.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/StarterPlayerScripts/Client/HussController.luau)
- Settings: the `HUSS` section of [Config.luau](https://github.com/andrew-zhouu/HussHussHuss/blob/main/ReplicatedStorage/Shared/Config.luau)
