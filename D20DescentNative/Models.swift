import Foundation

enum TileType: String, Codable {
    case wall
    case floor
    case door
    case stairs
}

struct DungeonTile: Equatable {
    var type: TileType = .wall
    var explored: Bool = false
    var visible: Bool = false
    var eventResolved: Bool = false
    var roomId: Int? = nil
}

struct DungeonRoom: Identifiable, Codable {
    var id: Int
    var x: Int
    var y: Int
    var width: Int
    var height: Int

    var center: GridPoint {
        GridPoint(x: x + width / 2, y: y + height / 2)
    }
}

struct GridPoint: Hashable, Codable {
    var x: Int
    var y: Int
}

enum Direction: String, CaseIterable, Identifiable {
    case northwest = "NW"
    case north = "N"
    case northeast = "NE"
    case west = "W"
    case east = "E"
    case southwest = "SW"
    case south = "S"
    case southeast = "SE"

    var id: String { rawValue }

    /// Builds a direction from a grid delta. Returns nil for a zero delta or
    /// a delta larger than one tile in either axis.
    static func from(dx: Int, dy: Int) -> Direction? {
        switch (dx.signum(), dy.signum()) {
        case (0, -1): return .north
        case (0, 1): return .south
        case (-1, 0): return .west
        case (1, 0): return .east
        case (-1, -1): return .northwest
        case (1, -1): return .northeast
        case (-1, 1): return .southwest
        case (1, 1): return .southeast
        default: return nil
        }
    }

    var dx: Int {
        switch self {
        case .north, .south: return 0
        case .northwest, .west, .southwest: return -1
        case .northeast, .east, .southeast: return 1
        }
    }

    var dy: Int {
        switch self {
        case .west, .east: return 0
        case .northwest, .north, .northeast: return -1
        case .southwest, .south, .southeast: return 1
        }
    }

    var arrow: String {
        switch self {
        case .northwest: return "↖"
        case .north: return "↑"
        case .northeast: return "↗"
        case .west: return "←"
        case .east: return "→"
        case .southwest: return "↙"
        case .south: return "↓"
        case .southeast: return "↘"
        }
    }

    var facing: Facing {
        switch self {
        case .north: return .north
        case .northeast: return .northeast
        case .east: return .east
        case .southeast: return .southeast
        case .south: return .south
        case .southwest: return .southwest
        case .west: return .west
        case .northwest: return .northwest
        }
    }
}

enum Facing: String, Codable {
    case north
    case northeast
    case east
    case southeast
    case south
    case southwest
    case west
    case northwest

    func frameName(_ frame: Int) -> String {
        switch self {
        case .north: return "player_north_\(frame)"
        case .northeast: return "player_northeast_\(frame)"
        case .east: return "player_east_\(frame)"
        case .southeast: return "player_southeast_\(frame)"
        case .south: return "player_south_\(frame)"
        case .southwest: return "player_southwest_\(frame)"
        case .west: return "player_west_\(frame)"
        case .northwest: return "player_northwest_\(frame)"
        }
    }
}

struct Weapon: Codable, Equatable {
    var name: String
    var hit: Int
    var dice: Int
    var damage: Int
    var rarity: String
    var value: Int

    var score: Int {
        hit * 2 + dice + damage * 2
    }
}

struct Armor: Codable, Equatable {
    var name: String
    var defense: Int
    var reduction: Int
    var rarity: String
    var value: Int

    var score: Int {
        defense * 2 + reduction * 4
    }
}

struct Player: Codable, Equatable {
    var x: Int = 1
    var y: Int = 1
    var hp: Int = 24
    var maxHp: Int = 24
    var attack: Int = 2
    var baseDefense: Int = 10
    var weapon: Weapon = Weapon(
        name: "Rusty Short Sword",
        hit: 1,
        dice: 6,
        damage: 0,
        rarity: "Worn",
        value: 8
    )
    var armor: Armor = Armor(
        name: "Padded Armor",
        defense: 2,
        reduction: 0,
        rarity: "Worn",
        value: 8
    )
    var gold: Int = 0
    var xp: Int = 0
    var level: Int = 1
    var potions: Int = 2
    var bossesSlain: Int = 0
    var heartstonesBought: Int = 0
    var whetstonesBought: Int = 0
    var tributesGiven: Int = 0
    var facing: Facing = .south
    var stepFrame: Int = 0

    var totalAttack: Int { attack + weapon.hit }
    var totalDefense: Int { baseDefense + armor.defense }
    var damageText: String { "1d\(weapon.dice)+\(weapon.damage)" }
    var frameImageName: String { facing.frameName(stepFrame) }
}

/// Tolerant decoding: Swift's synthesized Decodable ignores default values, so
/// any field added to Player later would make every older save fail to load.
/// Each key falls back to the fresh-player default when it is missing.
/// (Declared in an extension so Player keeps its synthesized initializers.)
extension Player {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Player()
        x = try c.decodeIfPresent(Int.self, forKey: .x) ?? d.x
        y = try c.decodeIfPresent(Int.self, forKey: .y) ?? d.y
        hp = try c.decodeIfPresent(Int.self, forKey: .hp) ?? d.hp
        maxHp = try c.decodeIfPresent(Int.self, forKey: .maxHp) ?? d.maxHp
        attack = try c.decodeIfPresent(Int.self, forKey: .attack) ?? d.attack
        baseDefense = try c.decodeIfPresent(Int.self, forKey: .baseDefense) ?? d.baseDefense
        weapon = try c.decodeIfPresent(Weapon.self, forKey: .weapon) ?? d.weapon
        armor = try c.decodeIfPresent(Armor.self, forKey: .armor) ?? d.armor
        gold = try c.decodeIfPresent(Int.self, forKey: .gold) ?? d.gold
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? d.xp
        level = try c.decodeIfPresent(Int.self, forKey: .level) ?? d.level
        potions = try c.decodeIfPresent(Int.self, forKey: .potions) ?? d.potions
        bossesSlain = try c.decodeIfPresent(Int.self, forKey: .bossesSlain) ?? d.bossesSlain
        heartstonesBought = try c.decodeIfPresent(Int.self, forKey: .heartstonesBought) ?? d.heartstonesBought
        whetstonesBought = try c.decodeIfPresent(Int.self, forKey: .whetstonesBought) ?? d.whetstonesBought
        tributesGiven = try c.decodeIfPresent(Int.self, forKey: .tributesGiven) ?? d.tributesGiven
        facing = try c.decodeIfPresent(Facing.self, forKey: .facing) ?? d.facing
        stepFrame = try c.decodeIfPresent(Int.self, forKey: .stepFrame) ?? d.stepFrame
    }
}

struct Enemy: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var tier: String
    var level: Int
    var hp: Int
    var maxHp: Int
    var attack: Int
    var defense: Int
    var damage: Int
    var xp: Int
    var gold: Int

    /// Elite prefixes added to ordinary foe names. Kept here so the portrait
    /// lookup can ignore them (e.g. "Black-Boned" must not match "bone").
    static let elitePrefixes = ["Scarred", "Giant", "Blood-Eyed", "Ancient", "Howling", "Black-Boned"]

    /// The name without any elite prefix, used for portrait matching.
    var baseName: String {
        var result = name
        if result.hasPrefix("The ") {
            result.removeFirst(4)
        }
        for prefix in Self.elitePrefixes where result.hasPrefix(prefix + " ") {
            result.removeFirst(prefix.count + 1)
            break
        }
        return result
    }

    var portraitAssetName: String {
        let lower = baseName.lowercased()

        if lower.contains("stone warden") { return "enemy_bandit" }
        if lower.contains("crypt keeper") { return "enemy_ghoul" }
        if lower.contains("brood queen") { return "enemy_spider" }
        if lower.contains("drowned king") { return "enemy_wraith" }
        if lower.contains("pit lord") { return "enemy_drake" }
        if lower.contains("charon") || lower.contains("ferryman") { return "enemy_cultist" }

        if lower.contains("drake") || lower.contains("furnace") || lower.contains("cinder") {
            return "enemy_drake"
        }
        if lower.contains("wraith") || lower.contains("shade") || lower.contains("whisper") || lower.contains("wight")
            || lower.contains("page eater") {
            return "enemy_wraith"
        }
        if lower.contains("skeleton") || lower.contains("bone") || lower.contains("marrow") {
            return "enemy_skeleton"
        }
        if lower.contains("goblin") {
            return "enemy_goblin"
        }
        if lower.contains("rat") || lower.contains("gnawer") || lower.contains("worm") || lower.contains("hound") || lower.contains("leech")
            || lower.contains("bat") {
            return "enemy_rat"
        }
        if lower.contains("ghoul") || lower.contains("zombie") || lower.contains("drowned") || lower.contains("horror") || lower.contains("hag") {
            return "enemy_ghoul"
        }
        if lower.contains("imp") || lower.contains("ash") || lower.contains("smoke") {
            return "enemy_imp"
        }
        if lower.contains("spider") || lower.contains("moth") || lower.contains("venom") || lower.contains("crawler") {
            return "enemy_spider"
        }
        if lower.contains("brute") || lower.contains("ogre") || lower.contains("golem") || lower.contains("stalker") {
            return "enemy_ogre"
        }
        if lower.contains("priest") || lower.contains("acolyte") || lower.contains("scholar") || lower.contains("oracle")
            || lower.contains("lich") || lower.contains("cultist") || lower.contains("jailer") || lower.contains("sentinel")
            || lower.contains("kingling") || lower.contains("fate") || lower.contains("unlucky") {
            return "enemy_cultist"
        }
        if lower.contains("thief") || lower.contains("bandit") || lower.contains("guard") || lower.contains("mimic") || lower.contains("fiend") {
            return "enemy_bandit"
        }
        return "enemy_skeleton"
    }
}

/// A run-defining reward chosen after each guardian falls. The three options
/// deliberately trade long-term power against immediate survival, so the best
/// choice depends on the state of the current expedition.
enum GuardianReward: String, CaseIterable, Codable, Identifiable {
    case vitality
    case edge
    case provisions

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .vitality: return "🩸"
        case .edge: return "⚔️"
        case .provisions: return "🎒"
        }
    }

    var title: String {
        switch self {
        case .vitality: return "Guardian's Heart"
        case .edge: return "Tempered Edge"
        case .provisions: return "Deep Delver's Pack"
        }
    }

    var effectText: String {
        switch self {
        case .vitality: return "+4 max HP and recover 35% HP"
        case .edge: return "+1 permanent attack this run"
        case .provisions: return "+2 potions and a cache of gold"
        }
    }
}

struct Rarity {
    var name: String
    var power: Int
    var value: Int
}

struct WeaponBase {
    var name: String
    var hit: Int
    var dice: Int
    var damage: Int
}

struct ArmorBase {
    var name: String
    var defense: Int
    var reduction: Int
}

struct LogEntry: Identifiable {
    enum Kind: String, Codable {
        case normal
        case good
        case bad
        case roll
        case system
    }

    let id = UUID()
    var text: String
    var kind: Kind = .normal
}

/// Gear found during exploration; the player chooses equip or sell before continuing.
enum PendingLoot: Equatable, Codable {
    case weapon(Weapon)
    case armor(Armor)

    var isWeapon: Bool {
        if case .weapon = self { return true }
        return false
    }
}

enum CombatFlash: Equatable {
    case none
    case playerHit
    case enemyHit
    case crit
}
