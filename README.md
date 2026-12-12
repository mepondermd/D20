# D20 Descent

A SwiftUI roguelike dungeon crawler for iPhone and iPad by Half-Eaten Toast.

Every unexplored tile rolls two d20s: an **event die** that decides what happens (enemy, trap, treasure, quiet, discovery, rare reward) and a **magnitude die** that decides how much. Every fifth floor is a guardian gate; defeating the guardian on floor 30 wins the run, and the endless depths continue beyond it.

## Features

- Seeded dungeon layouts (SplitMix64): the same seed code always builds the same floors. Event and combat rolls stay random.
- Six biomes, each with its own guardian and telegraphed signature move.
- Tactical combat: Attack builds Focus, Guard halves the next hit, Heavy Attack spends 2 Focus.
- Loot to equip or sell, the Peddler's Camp, and guardian rewards.
- Permadeath with legacy shards that buy permanent boons between runs.
- Autosave after every action; Continue resumes the run.

## Project layout

| File | Contents |
| --- | --- |
| `D20DescentNativeApp.swift` | App entry point |
| `GameEngine.swift` | Rules, dungeon generation, combat, seeds, boons, camp |
| `Models.swift` | Tiles, player, enemies, gear, log entries |
| `DungeonTheme.swift` | Biomes, guardians, palettes |
| `GameSave.swift` | Save format and storage |
| `ContentView.swift` | All SwiftUI screens and layouts |

## Building

Open `D20DescentNative.xcodeproj` in Xcode and run the `D20DescentNative` scheme. Deployment target: iOS 16.6.

## Save compatibility

Saves are JSON in Application Support (`D20Descent/active_game.json`). New fields must be Optional (or decoded with a default) so that saves from earlier versions keep loading after an update. An unreadable save is moved to `active_game.unreadable.json` rather than deleted.

© 2026 Half-Eaten Toast
