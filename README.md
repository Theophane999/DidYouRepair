# Did you repair ?

**Never raid with broken gear again.**

Did you repair ? is a lightweight addon for **World of Warcraft: Forever** that keeps an eye on your gear durability and reminds you to repair before it matters.

## Features

### Armor figure
A small, movable armor figure colors each piece on a smooth green > yellow > orange > red gradient, so you can spot the weak piece at a glance. Below it: your total durability and the time since your last repair.

### Repair reminder
A large **"Did you repair ?"** warning tells you how long it has been since your last repair and how low your gear is. You choose when it shows up:

- when you join a raid group (on by default)
- when you enter a raid instance (on by default)
- when you enter a dungeon (off by default)
- on ready check (off by default)

It only appears when your durability is below your threshold (50% by default).

### Repair cost history
See what you spent today, over the last 7 days and since installing the addon, plus your last 200 repairs. Guild bank repairs are labelled and left out of your totals.

### Minimap button
- **Left-click:** show or hide the armor figure
- **Right-click:** open the options
- **Shift-click:** open the repair cost history
- **Drag:** move it around the minimap

## Commands

| Command | Effect |
|---|---|
| `/dyr` | Open the options |
| `/dyr history` | Repair cost history |
| `/dyr test` | Preview the alert |
| `/dyr toggle` | Show or hide the armor figure |
| `/dyr lock` | Lock or unlock the armor window |
| `/dyr reset` | Reset the window position |
| `/dyr blizz` | Show or hide the default armor figure |
| `/dyr minimap` | Show or hide the minimap button |
| `/dyr threshold 70` | Set the alert threshold (10-100) |

## Installation

Install with the CurseForge app, or copy the `DidYouRepair` folder into `World of Warcraft/_forever_/Interface/AddOns/`, then restart the game.

## Good to know

The repair timer and the cost history start when you install the addon: earlier repairs can't be recovered. Data is saved per character.
