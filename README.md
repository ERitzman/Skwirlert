# Skwirlert — Buff & Event Alerts

**Current version: v0.9.6-beta** · WoW Forever 1.60.1 · Interface 16001 · Author: ERitzFoto

Skwirlert is an alert addon for WoW Forever. It helps you keep track of buffs, timers, combat warnings and party needs without automatically casting spells or managing your character.

## What's new in v0.9.6-beta

- Purple screen flash when **Shadow Trance** is applied, with an adjustable color and applied/removal/both trigger.
- Optional orange flash for the existing **Aspect of the Cheetah/Pack combat warning**.
- Up to 30 custom buff/debuff screen-flash rules per profile, each with its own color, enable switch and trigger.
- Match a rule by aura name or spell ID; preview the color before using it.
- Visual alerts glow along all four screen edges and fade inward, leaving the central viewport clear.
- Readable aura changes only; hidden aura data is not mistaken for an expired buff.
- Optional gamepad vibration, with independent alert-category switches, adjustable strength and warning/urgent tests in **Alerts → Controller feedback**. DualShock hardware and controller-only navigation still need live testing.

Existing expiration reminders, sounds, profiles, Group Sync, minimap and pause controls remain available.

## Install or update

1. [Download the current source ZIP](https://github.com/ERitzman/Skwirlert/archive/refs/heads/main.zip).
2. Close WoW, extract the ZIP, and open the extracted `Skwirlert-main` folder.
3. Copy the inner `Skwirlert` folder (the one containing `Skwirlert.toc`) to `_forever_/Interface/AddOns/`.
4. Start WoW and type `/skwirlert`. Open **Alerts → Manage custom flashes** to configure screen flashes.

When updating, keep the WTF folder and existing SavedVariables. Do not nest one Skwirlert folder inside another.

![Skwirlert Reminders settings — v0.9.3 screenshot](media/skwirlert-settings-0.9.3.jpg)

*Historical screenshot of the Reminders tab from v0.9.3; the current build adds configurable screen flashes in the Alerts tab.*

## Documentation

- [Complete user guide and installation instructions](Skwirlert/README.md)
- [Version-by-version changelog](Skwirlert/CHANGELOG.md)
- [Developer guide](Skwirlert/DEVELOPER_GUIDE.md)
- [API compatibility](Skwirlert/API_COMPATIBILITY.md) and [testing status](Skwirlert/UNVERIFIED.md)
- [MIT licence](Skwirlert/LICENSE.txt) and [credits](Skwirlert/CREDITS.md)

## Beta status

Lua syntax and targeted mock tests passed for v0.9.6-beta. Live Forever testing of the new screen flashes, color picker and combat-aura visibility, perimeter glow and gamepad feedback/navigation is still pending. Report problems with `/skwirlert report`.

This repository's main branch contains the current beta source. The changelog inside the addon folder is the source of truth for release history.
