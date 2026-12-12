import SwiftUI

/// Every five floors the dungeon shifts to a new biome; floor 5, 10, 15… are boss gates.
enum DungeonTheme: Int, CaseIterable, Codable {
    case wellKept = 0
    case decrepit = 1
    case cave = 2
    case flooded = 3
    case underworld = 4
    case hades = 5

    static let floorsPerBlock = 5

    static func forFloor(_ floor: Int) -> DungeonTheme {
        let index = max(0, (floor - 1) / floorsPerBlock)
        return DungeonTheme(rawValue: min(index, Self.allCases.count - 1)) ?? .hades
    }

    static func isBossFloor(_ floor: Int) -> Bool {
        floor > 0 && floor % floorsPerBlock == 0
    }

    var name: String {
        switch self {
        case .wellKept: return "The Well-Kept Dungeons"
        case .decrepit: return "The Crumbling Vaults"
        case .cave: return "The Feral Caves"
        case .flooded: return "The Flooded Depths"
        case .underworld: return "The Demon Underworld"
        case .hades: return "The Gates of Hades"
        }
    }

    var shortName: String {
        switch self {
        case .wellKept: return "Well-Kept"
        case .decrepit: return "Crumbling"
        case .cave: return "Feral Caves"
        case .flooded: return "Flooded"
        case .underworld: return "Underworld"
        case .hades: return "Hades"
        }
    }

    var introduction: String {
        switch self {
        case .wellKept:
            return "Torches burn steady. The masonry is intact, as if someone still tends this place."
        case .decrepit:
            return "Stone splits and mortar crumbles. The air tastes of dust and old death."
        case .cave:
            return "Worked stone gives way to raw caverns. Water drips from unseen heights."
        case .flooded:
            return "Cold water pools knee-deep. Bioluminescent moss paints the walls pale green."
        case .underworld:
            return "Heat rolls up from below. The rock itself seems to sweat sulfur and ash."
        case .hades:
            return "The air is thin and wrong. Distant wailing echoes through obsidian halls."
        }
    }

    var bossName: String {
        switch self {
        case .wellKept: return "The Stone Warden"
        case .decrepit: return "The Crypt Keeper"
        case .cave: return "The Brood Queen"
        case .flooded: return "The Drowned King"
        case .underworld: return "The Pit Lord"
        case .hades: return "Charon, Ferryman of the Dead"
        }
    }

    var bossPortrait: String {
        switch self {
        case .wellKept: return "enemy_bandit"
        case .decrepit: return "enemy_ghoul"
        case .cave: return "enemy_spider"
        case .flooded: return "enemy_wraith"
        case .underworld: return "enemy_drake"
        case .hades: return "enemy_cultist"
        }
    }

    /// Every guardian telegraphs a signature move before using it on its third
    /// turn. Keeping these descriptions beside the biome data makes the combat
    /// UI and the engine agree about what is coming.
    var signatureMoveName: String {
        switch self {
        case .wellKept: return "Hammerfall"
        case .decrepit: return "Grave Drain"
        case .cave: return "Many Fangs"
        case .flooded: return "Undertow"
        case .underworld: return "Hellfire"
        case .hades: return "Death's Due"
        }
    }

    var signatureMoveDescription: String {
        switch self {
        case .wellKept:
            return "A crushing, highly accurate blow."
        case .decrepit:
            return "Damage dealt restores the Keeper's HP."
        case .cave:
            return "Two rapid strikes in a single turn."
        case .flooded:
            return "Ignores armor reduction and breaks Focus."
        case .underworld:
            return "A brutal strike that pierces half your armor."
        case .hades:
            return "Rolls twice, keeps the higher die, and ignores armor."
        }
    }

    var nextTheme: DungeonTheme {
        DungeonTheme(rawValue: min(rawValue + 1, Self.allCases.count - 1)) ?? .hades
    }

    var palette: ThemePalette {
        switch self {
        case .wellKept:
            return ThemePalette(
                backgroundTop: Color(red: 0.12, green: 0.10, blue: 0.08),
                backgroundBottom: Color.black,
                gridStroke: Color.white.opacity(0.04),
                fog: Color(red: 0.05, green: 0.05, blue: 0.06),
                wallTop: Color(red: 0.55, green: 0.52, blue: 0.47),
                wallBottom: Color(red: 0.36, green: 0.33, blue: 0.29),
                floorFresh: (Color(red: 0.28, green: 0.24, blue: 0.18), Color(red: 0.18, green: 0.15, blue: 0.12)),
                floorVisited: (Color(red: 0.22, green: 0.26, blue: 0.24), Color(red: 0.12, green: 0.16, blue: 0.14)),
                doorFresh: (Color(red: 0.62, green: 0.35, blue: 0.13), Color(red: 0.24, green: 0.13, blue: 0.05)),
                doorVisited: (Color(red: 0.42, green: 0.28, blue: 0.12), Color(red: 0.18, green: 0.11, blue: 0.04)),
                stairsFresh: (Color(red: 0.22, green: 0.36, blue: 0.64), Color(red: 0.08, green: 0.13, blue: 0.26)),
                stairsVisited: (Color(red: 0.16, green: 0.28, blue: 0.48), Color(red: 0.07, green: 0.11, blue: 0.20)),
                stairsGuarded: (Color(red: 0.58, green: 0.18, blue: 0.14), Color(red: 0.28, green: 0.06, blue: 0.05)),
                accent: Color(red: 0.85, green: 0.66, blue: 0.25)
            )
        case .decrepit:
            return ThemePalette(
                backgroundTop: Color(red: 0.09, green: 0.07, blue: 0.06),
                backgroundBottom: Color(red: 0.02, green: 0.02, blue: 0.02),
                gridStroke: Color.white.opacity(0.03),
                fog: Color(red: 0.04, green: 0.03, blue: 0.03),
                wallTop: Color(red: 0.42, green: 0.38, blue: 0.34),
                wallBottom: Color(red: 0.22, green: 0.19, blue: 0.17),
                floorFresh: (Color(red: 0.24, green: 0.19, blue: 0.14), Color(red: 0.14, green: 0.11, blue: 0.08)),
                floorVisited: (Color(red: 0.20, green: 0.17, blue: 0.13), Color(red: 0.10, green: 0.08, blue: 0.06)),
                doorFresh: (Color(red: 0.48, green: 0.28, blue: 0.12), Color(red: 0.20, green: 0.10, blue: 0.04)),
                doorVisited: (Color(red: 0.34, green: 0.20, blue: 0.09), Color(red: 0.14, green: 0.08, blue: 0.03)),
                stairsFresh: (Color(red: 0.30, green: 0.28, blue: 0.42), Color(red: 0.12, green: 0.10, blue: 0.18)),
                stairsVisited: (Color(red: 0.22, green: 0.20, blue: 0.32), Color(red: 0.08, green: 0.07, blue: 0.12)),
                stairsGuarded: (Color(red: 0.52, green: 0.14, blue: 0.12), Color(red: 0.24, green: 0.05, blue: 0.04)),
                accent: Color(red: 0.72, green: 0.58, blue: 0.38)
            )
        case .cave:
            return ThemePalette(
                backgroundTop: Color(red: 0.07, green: 0.08, blue: 0.07),
                backgroundBottom: Color(red: 0.02, green: 0.03, blue: 0.02),
                gridStroke: Color.white.opacity(0.025),
                fog: Color(red: 0.03, green: 0.04, blue: 0.03),
                wallTop: Color(red: 0.38, green: 0.34, blue: 0.28),
                wallBottom: Color(red: 0.20, green: 0.17, blue: 0.13),
                floorFresh: (Color(red: 0.22, green: 0.20, blue: 0.15), Color(red: 0.13, green: 0.11, blue: 0.08)),
                floorVisited: (Color(red: 0.18, green: 0.20, blue: 0.14), Color(red: 0.09, green: 0.11, blue: 0.07)),
                doorFresh: (Color(red: 0.40, green: 0.30, blue: 0.16), Color(red: 0.18, green: 0.12, blue: 0.06)),
                doorVisited: (Color(red: 0.30, green: 0.22, blue: 0.11), Color(red: 0.12, green: 0.08, blue: 0.04)),
                stairsFresh: (Color(red: 0.26, green: 0.34, blue: 0.22), Color(red: 0.10, green: 0.14, blue: 0.08)),
                stairsVisited: (Color(red: 0.18, green: 0.26, blue: 0.16), Color(red: 0.07, green: 0.10, blue: 0.06)),
                stairsGuarded: (Color(red: 0.48, green: 0.22, blue: 0.10), Color(red: 0.22, green: 0.09, blue: 0.04)),
                accent: Color(red: 0.62, green: 0.78, blue: 0.48)
            )
        case .flooded:
            return ThemePalette(
                backgroundTop: Color(red: 0.05, green: 0.10, blue: 0.12),
                backgroundBottom: Color(red: 0.01, green: 0.04, blue: 0.06),
                gridStroke: Color.cyan.opacity(0.04),
                fog: Color(red: 0.02, green: 0.05, blue: 0.07),
                wallTop: Color(red: 0.32, green: 0.38, blue: 0.42),
                wallBottom: Color(red: 0.14, green: 0.18, blue: 0.22),
                floorFresh: (Color(red: 0.14, green: 0.22, blue: 0.26), Color(red: 0.08, green: 0.14, blue: 0.18)),
                floorVisited: (Color(red: 0.12, green: 0.20, blue: 0.22), Color(red: 0.06, green: 0.11, blue: 0.13)),
                doorFresh: (Color(red: 0.20, green: 0.36, blue: 0.38), Color(red: 0.08, green: 0.16, blue: 0.18)),
                doorVisited: (Color(red: 0.14, green: 0.26, blue: 0.28), Color(red: 0.06, green: 0.11, blue: 0.12)),
                stairsFresh: (Color(red: 0.12, green: 0.32, blue: 0.48), Color(red: 0.04, green: 0.14, blue: 0.24)),
                stairsVisited: (Color(red: 0.08, green: 0.24, blue: 0.36), Color(red: 0.03, green: 0.10, blue: 0.16)),
                stairsGuarded: (Color(red: 0.16, green: 0.28, blue: 0.52), Color(red: 0.06, green: 0.12, blue: 0.28)),
                accent: Color(red: 0.48, green: 0.82, blue: 0.88)
            )
        case .underworld:
            return ThemePalette(
                backgroundTop: Color(red: 0.14, green: 0.04, blue: 0.02),
                backgroundBottom: Color.black,
                gridStroke: Color.orange.opacity(0.035),
                fog: Color(red: 0.06, green: 0.02, blue: 0.02),
                wallTop: Color(red: 0.48, green: 0.22, blue: 0.16),
                wallBottom: Color(red: 0.22, green: 0.08, blue: 0.06),
                floorFresh: (Color(red: 0.28, green: 0.12, blue: 0.08), Color(red: 0.14, green: 0.05, blue: 0.04)),
                floorVisited: (Color(red: 0.22, green: 0.10, blue: 0.08), Color(red: 0.10, green: 0.04, blue: 0.03)),
                doorFresh: (Color(red: 0.52, green: 0.20, blue: 0.08), Color(red: 0.22, green: 0.08, blue: 0.03)),
                doorVisited: (Color(red: 0.38, green: 0.14, blue: 0.06), Color(red: 0.16, green: 0.05, blue: 0.02)),
                stairsFresh: (Color(red: 0.52, green: 0.18, blue: 0.06), Color(red: 0.22, green: 0.06, blue: 0.02)),
                stairsVisited: (Color(red: 0.40, green: 0.12, blue: 0.04), Color(red: 0.16, green: 0.04, blue: 0.01)),
                stairsGuarded: (Color(red: 0.72, green: 0.12, blue: 0.04), Color(red: 0.32, green: 0.04, blue: 0.01)),
                accent: Color(red: 1.0, green: 0.45, blue: 0.20)
            )
        case .hades:
            return ThemePalette(
                backgroundTop: Color(red: 0.08, green: 0.02, blue: 0.10),
                backgroundBottom: Color.black,
                gridStroke: Color.purple.opacity(0.04),
                fog: Color(red: 0.04, green: 0.01, blue: 0.05),
                wallTop: Color(red: 0.36, green: 0.20, blue: 0.42),
                wallBottom: Color(red: 0.14, green: 0.06, blue: 0.18),
                floorFresh: (Color(red: 0.20, green: 0.08, blue: 0.22), Color(red: 0.08, green: 0.03, blue: 0.10)),
                floorVisited: (Color(red: 0.16, green: 0.08, blue: 0.18), Color(red: 0.06, green: 0.03, blue: 0.08)),
                doorFresh: (Color(red: 0.38, green: 0.12, blue: 0.42), Color(red: 0.14, green: 0.04, blue: 0.16)),
                doorVisited: (Color(red: 0.28, green: 0.08, blue: 0.32), Color(red: 0.10, green: 0.03, blue: 0.12)),
                stairsFresh: (Color(red: 0.44, green: 0.10, blue: 0.52), Color(red: 0.16, green: 0.03, blue: 0.20)),
                stairsVisited: (Color(red: 0.32, green: 0.08, blue: 0.38), Color(red: 0.12, green: 0.02, blue: 0.14)),
                stairsGuarded: (Color(red: 0.62, green: 0.08, blue: 0.72), Color(red: 0.24, green: 0.02, blue: 0.28)),
                accent: Color(red: 0.82, green: 0.52, blue: 1.0)
            )
        }
    }
}

struct ThemePalette {
    let backgroundTop: Color
    let backgroundBottom: Color
    let gridStroke: Color
    let fog: Color
    let wallTop: Color
    let wallBottom: Color
    let floorFresh: (Color, Color)
    let floorVisited: (Color, Color)
    let doorFresh: (Color, Color)
    let doorVisited: (Color, Color)
    let stairsFresh: (Color, Color)
    let stairsVisited: (Color, Color)
    let stairsGuarded: (Color, Color)
    let accent: Color
}
