import Foundation

struct SavedTile: Codable, Equatable {
    var type: TileType
    var explored: Bool
    var visible: Bool
    var eventResolved: Bool
    var roomId: Int?

    init(from tile: DungeonTile) {
        type = tile.type
        explored = tile.explored
        visible = tile.visible
        eventResolved = tile.eventResolved
        roomId = tile.roomId
    }

    func makeTile() -> DungeonTile {
        var tile = DungeonTile(type: type)
        tile.explored = explored
        tile.visible = visible
        tile.eventResolved = eventResolved
        tile.roomId = roomId
        return tile
    }
}

struct SavedEnemy: Codable, Equatable {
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

    init(from enemy: Enemy) {
        name = enemy.name
        tier = enemy.tier
        level = enemy.level
        hp = enemy.hp
        maxHp = enemy.maxHp
        attack = enemy.attack
        defense = enemy.defense
        damage = enemy.damage
        xp = enemy.xp
        gold = enemy.gold
    }

    func makeEnemy() -> Enemy {
        Enemy(
            name: name,
            tier: tier,
            level: level,
            hp: hp,
            maxHp: maxHp,
            attack: attack,
            defense: defense,
            damage: damage,
            xp: xp,
            gold: gold
        )
    }
}

struct SavedLogEntry: Codable, Equatable {
    var text: String
    var kind: LogEntry.Kind

    init(from entry: LogEntry) {
        text = entry.text
        kind = entry.kind
    }

    func makeEntry() -> LogEntry {
        LogEntry(text: text, kind: kind)
    }
}

struct SavedGameState: Codable {
    static let currentVersion = 5

    var version: Int
    var savedAt: Date
    var width: Int
    var height: Int
    var floorNumber: Int
    var baseSeed: UInt64
    var floorBossDefeated: Bool
    var grid: [[SavedTile]]
    var rooms: [DungeonRoom]
    var player: Player
    var combat: SavedEnemy?
    /// Optional so version-5 saves created before the tactical combat update
    /// continue to decode with safe defaults.
    var combatFocus: Int?
    var isGuarding: Bool?
    var combatRound: Int?
    var guardianRewardPending: Bool?
    var gameOver: Bool
    var victory: Bool
    var eventDieText: String
    var magnitudeDieText: String
    var diceText: String
    var logEntries: [SavedLogEntry]
    var pendingLoot: PendingLoot?
    var shardsEarnedThisRun: Int?

    @MainActor
    init(from engine: GameEngine) {
        version = Self.currentVersion
        savedAt = Date()
        width = engine.width
        height = engine.height
        floorNumber = engine.floorNumber
        baseSeed = engine.baseSeed
        floorBossDefeated = engine.floorBossDefeated
        grid = engine.grid.map { row in row.map(SavedTile.init(from:)) }
        rooms = engine.rooms
        player = engine.player
        combat = engine.combat.map(SavedEnemy.init(from:))
        combatFocus = engine.combatFocus
        isGuarding = engine.isGuarding
        combatRound = engine.combatRound
        guardianRewardPending = engine.guardianRewardPending
        gameOver = engine.gameOver
        victory = engine.victory
        eventDieText = engine.eventDieText
        magnitudeDieText = engine.magnitudeDieText
        diceText = engine.diceText
        logEntries = engine.logEntries.map(SavedLogEntry.init(from:))
        pendingLoot = engine.pendingLoot
        shardsEarnedThisRun = engine.shardsEarnedThisRun
    }

    @MainActor
    func apply(to engine: GameEngine) {
        engine.width = width
        engine.height = height
        engine.floorNumber = floorNumber
        engine.baseSeed = baseSeed
        engine.floorBossDefeated = floorBossDefeated
        engine.grid = grid.map { row in row.map { $0.makeTile() } }
        engine.rooms = rooms
        engine.player = player
        engine.combat = combat?.makeEnemy()
        engine.combatFocus = min(GameEngine.maxCombatFocus, max(0, combatFocus ?? 0))
        engine.isGuarding = (isGuarding ?? false) && engine.combat != nil
        engine.combatRound = max(0, combatRound ?? 0)
        engine.guardianRewardPending = guardianRewardPending ?? false
        engine.gameOver = gameOver
        engine.victory = victory
        engine.eventDieText = eventDieText
        engine.magnitudeDieText = magnitudeDieText
        engine.diceText = diceText
        engine.logEntries = logEntries.map { $0.makeEntry() }
        engine.pendingLoot = pendingLoot
        engine.shardsEarnedThisRun = shardsEarnedThisRun ?? 0
    }
}

enum GameSaveStore {
    private static let directoryName = "D20Descent"
    private static let fileName = "active_game.json"

    private static var saveURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent(directoryName, isDirectory: true).appendingPathComponent(fileName)
    }

    static func save(_ state: SavedGameState) {
        do {
            let directory = saveURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(state)
            try data.write(to: saveURL, options: .atomic)
        } catch {
            // Saving should never interrupt gameplay.
        }
    }

    static func load() -> SavedGameState? {
        guard FileManager.default.fileExists(atPath: saveURL.path) else { return nil }

        do {
            let data = try Data(contentsOf: saveURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let state = try decoder.decode(SavedGameState.self, from: data)
            guard state.version == SavedGameState.currentVersion else {
                delete()
                return nil
            }
            return state
        } catch {
            delete()
            return nil
        }
    }

    static func delete() {
        try? FileManager.default.removeItem(at: saveURL)
    }

    static var hasSavedGame: Bool {
        FileManager.default.fileExists(atPath: saveURL.path)
    }
}
