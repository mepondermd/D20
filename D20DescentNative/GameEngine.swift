import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum HapticKind {
    case light, heavy, success, warning, error
}

/// Deterministic PRNG (SplitMix64). Used ONLY for dungeon layout generation so
/// a seed reproduces the same maps. Event and combat rolls stay on the live RNG.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Human-friendly run seeds shown as short uppercase base-36 codes.
enum RunSeed {
    /// 36^7 — codes are up to seven characters.
    static let space: UInt64 = 78_364_164_096
    static let maxCodeLength = 7

    static func random() -> UInt64 {
        UInt64.random(in: 0..<space)
    }

    static func code(for seed: UInt64) -> String {
        let digits = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        var value = seed % space
        if value == 0 { return "0" }
        var chars: [Character] = []
        while value > 0 {
            chars.append(digits[Int(value % 36)])
            value /= 36
        }
        return String(chars.reversed())
    }

    static func parse(_ text: String) -> UInt64? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        // Codes are at most seven characters; longer input would wrap around
        // and start a run whose displayed code differs from what was typed.
        guard !trimmed.isEmpty, trimmed.count <= maxCodeLength else { return nil }

        var value: UInt64 = 0
        for ch in trimmed {
            guard let ascii = ch.asciiValue else { return nil }
            let digit: UInt64
            switch ascii {
            case 48...57: digit = UInt64(ascii - 48)        // 0-9
            case 65...90: digit = UInt64(ascii - 65) + 10   // A-Z
            default: return nil
            }
            value = value &* 36 &+ digit
        }
        return value % space
    }
}

/// Permanent between-run upgrades bought with legacy shards earned at the end
/// of each expedition. Ranks persist in UserDefaults across runs.
enum Boon: String, CaseIterable, Identifiable {
    case vitality
    case fortune
    case edge

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vitality: return "Vitality"
        case .fortune: return "Fortune"
        case .edge: return "Edge"
        }
    }

    var effectText: String {
        switch self {
        case .vitality: return "+4 max HP per rank"
        case .fortune: return "+1 starting potion per rank"
        case .edge: return "+1 attack per rank"
        }
    }

    var maxRank: Int {
        switch self {
        case .vitality: return 5
        case .fortune: return 3
        case .edge: return 3
        }
    }

    func cost(atRank rank: Int) -> Int {
        switch self {
        case .vitality: return 20 + rank * 15
        case .fortune: return 25 + rank * 20
        case .edge: return 40 + rank * 30
        }
    }

    var storageKey: String { "d20.boon.\(rawValue)" }
}

@MainActor
final class GameEngine: ObservableObject {
    @Published var width: Int = 15
    @Published var height: Int = 15
    @Published var floorNumber: Int = 1
    @Published var grid: [[DungeonTile]] = []
    @Published var rooms: [DungeonRoom] = []
    @Published var player = Player()
    @Published var combat: Enemy? {
        didSet {
            if combat != nil, oldValue == nil {
                lockCombatInput()
            }
        }
    }

    /// Brief guard right after a fight begins, so a movement tap that opened the
    /// encounter (or a follow-up tap) doesn't immediately trigger a combat action.
    @Published var combatInputLocked = false
    private var combatInputUnlockTask: Task<Void, Never>?

    private func lockCombatInput() {
        combatInputUnlockTask?.cancel()
        combatInputLocked = true
        combatInputUnlockTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 450_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            combatInputLocked = false
        }
    }
    @Published var gameOver = false
    @Published var victory = false
    @Published var floorBossDefeated = false

    // MARK: Tactical combat state

    /// Measured attacks and guarding build Focus; Heavy Attack spends it.
    /// This turns Heavy Attack into a payoff instead of an always-better button.
    static let maxCombatFocus = 2
    @Published var combatFocus = 0
    @Published var isGuarding = false
    @Published var combatRound = 0

    /// Pauses exploration after a guardian fight until the player chooses one
    /// of three run rewards.
    @Published var guardianRewardPending = false
    @Published var bestDepth: Int = UserDefaults.standard.integer(forKey: "d20.bestDepth")

    /// Legacy meta-progression: shards persist across runs and buy permanent boons.
    @Published var legacyShards: Int = UserDefaults.standard.integer(forKey: "d20.shards")
    @Published var boonRanks: [Boon: Int] = Dictionary(
        uniqueKeysWithValues: Boon.allCases.map { ($0, UserDefaults.standard.integer(forKey: $0.storageKey)) }
    )
    @Published var shardsEarnedThisRun = 0
    /// Progress already paid out in shards this run (set when the run is won),
    /// so dying later in the endless depths only pays for what came after.
    var shardCreditedFloor = 0
    var shardCreditedBosses = 0

    /// Floor on which the final guardian waits; defeating it wins the run.
    static let victoryFloor = 30

    /// Base seed for the run's dungeon layouts. Persisted so descending always
    /// reproduces the same floors for a given seed.
    @Published var baseSeed: UInt64 = RunSeed.random()

    /// Layout-only RNG, re-seeded per floor from (baseSeed, floorNumber).
    private var mapRNG = SeededGenerator(seed: 1)

    var seedCode: String { RunSeed.code(for: baseSeed) }

    private func mapInt(_ range: ClosedRange<Int>) -> Int {
        Int.random(in: range, using: &mapRNG)
    }

    private func mapBool() -> Bool {
        Bool.random(using: &mapRNG)
    }

    private func mapChance(_ percent: Int) -> Bool {
        Int.random(in: 1...100, using: &mapRNG) <= percent
    }

    @Published var eventDieText = "—"
    @Published var magnitudeDieText = "—"
    @Published var diceText = "Step into unexplored rooms to roll the event die and the magnitude die."
    @Published var logEntries: [LogEntry] = []
    /// Bumps whenever dice change so the UI can tumble before settling.
    @Published var diceRollToken = 0
    /// Gear awaiting Equip / Sell — blocks exploration until resolved.
    @Published var pendingLoot: PendingLoot?
    /// Brief combat feedback for HP bar / portrait pulses.
    @Published var combatFlash: CombatFlash = .none
    private var combatFlashTask: Task<Void, Never>?

    private let enemyNamesByTheme = [
        ["Dungeon Guard", "Dust Goblin", "Patrol Skeleton", "Mold Hound", "Lesser Spider"],
        ["Cellar Thief", "Bone Rat", "Ragged Ghoul", "Crypt Crawler", "Goblin Cutter"],
        ["Cave Bat", "Spore Crawler", "Root Horror", "Grave Moth", "Murk Stalker"],
        ["Drowned Guard", "Leech Swarm", "Silt Wraith", "Ink Wraith", "Page Eater"],
        ["Cinder Brute", "Ash Imp", "Furnace Knight", "Smoke Hound", "Rust Imp"],
        ["Fate Eater", "D20 Lich", "Bone Die Oracle", "The Unlucky One", "Stair Sentinel"]
    ]

    private let rarities = [
        Rarity(name: "Worn", power: 0, value: 8),
        Rarity(name: "Sturdy", power: 1, value: 18),
        Rarity(name: "Fine", power: 2, value: 34),
        Rarity(name: "Runed", power: 3, value: 60),
        Rarity(name: "Relic", power: 4, value: 100)
    ]

    private let weaponBases = [
        WeaponBase(name: "Dagger", hit: 3, dice: 4, damage: 0),
        WeaponBase(name: "Short Sword", hit: 2, dice: 6, damage: 0),
        WeaponBase(name: "Axe", hit: 1, dice: 8, damage: 1),
        WeaponBase(name: "Mace", hit: 1, dice: 8, damage: 2),
        WeaponBase(name: "Long Sword", hit: 2, dice: 8, damage: 1),
        WeaponBase(name: "War Hammer", hit: 0, dice: 10, damage: 3),
        WeaponBase(name: "Great Blade", hit: -1, dice: 12, damage: 4)
    ]

    private let armorBases = [
        ArmorBase(name: "Cloth", defense: 1, reduction: 0),
        ArmorBase(name: "Padded Armor", defense: 2, reduction: 0),
        ArmorBase(name: "Leather Armor", defense: 3, reduction: 1),
        ArmorBase(name: "Ring Mail", defense: 4, reduction: 1),
        ArmorBase(name: "Scale Mail", defense: 5, reduction: 2),
        ArmorBase(name: "Plate Armor", defense: 6, reduction: 3)
    ]

    var currentTheme: DungeonTheme { DungeonTheme.forFloor(floorNumber) }

    var isBossFloor: Bool { DungeonTheme.isBossFloor(floorNumber) }

    var depthName: String { currentTheme.name }

    /// Safe tile lookup — avoids out-of-bounds crashes if width/height ever drift from grid.
    func tileAt(x: Int, y: Int) -> DungeonTile? {
        guard y >= 0, y < grid.count, x >= 0, x < grid[y].count else { return nil }
        return grid[y][x]
    }

    var playerStandingOnStairs: Bool {
        tileAt(x: player.x, y: player.y)?.type == .stairs
    }

    /// True while exploring (not in combat, not choosing loot/reward, not ended).
    var canExplore: Bool {
        !gameOver && !victory && combat == nil && pendingLoot == nil && !guardianRewardPending
    }

    var canHeavyAttack: Bool {
        combat != nil && !combatInputLocked && combatFocus >= Self.maxCombatFocus && pendingLoot == nil
    }

    var bossIntentIsImminent: Bool {
        combat?.tier == "boss" && turnsUntilBossSignature == 1
    }

    /// Boss moves are deterministic and visible. The player always gets a turn
    /// to respond to the warning with Guard instead of losing to a surprise spike.
    var bossIntentText: String? {
        guard combat?.tier == "boss" else { return nil }
        let turns = turnsUntilBossSignature
        if turns == 1 {
            return "⚠ Next: \(currentTheme.signatureMoveName) — \(currentTheme.signatureMoveDescription)"
        }
        return "\(currentTheme.signatureMoveName) in \(turns) turns"
    }

    private var turnsUntilBossSignature: Int {
        let remainder = combatRound % 3
        return remainder == 0 ? 3 : 3 - remainder
    }

    @Published var hasResumableGame = false

    init() {
        if let saved = GameSaveStore.load() {
            saved.apply(to: self)
            // Dead runs are cleared on death; anything still on disk is continuable
            // (including a victory screen awaiting "Descend Forever").
            hasResumableGame = !gameOver
            if gameOver {
                GameSaveStore.delete()
                hasResumableGame = false
            } else {
                addLog("Your expedition resumes where you left off.", .system)
            }
        } else {
            // Valid placeholder layout; a real run begins when the player chooses
            // New Game or enters a seed from the title screen.
            generateFloor()
        }
    }

    func saveGame() {
        // Don't persist a fallen run — title Continue should only resume live expeditions.
        if gameOver {
            GameSaveStore.delete()
            hasResumableGame = false
            return
        }
        GameSaveStore.save(SavedGameState(from: self))
        hasResumableGame = true
    }

    func newGame(seed: UInt64? = nil) {
        GameSaveStore.delete()
        combatInputUnlockTask?.cancel()
        combatFlashTask?.cancel()
        baseSeed = seed ?? RunSeed.random()
        floorNumber = 1
        player = Player()
        combat = nil
        combatInputLocked = false
        gameOver = false
        victory = false
        resetCombatState()
        guardianRewardPending = false
        pendingLoot = nil
        combatFlash = .none
        shardsEarnedThisRun = 0
        shardCreditedFloor = 0
        shardCreditedBosses = 0
        logEntries = []
        eventDieText = "—"
        magnitudeDieText = "—"
        diceText = "Step into unexplored rooms to roll the event die and the magnitude die."
        diceRollToken = 0
        applyBoons()
        generateFloor()
        addLog("You enter the first chamber. Seed \(seedCode). Every step is a wager.", .system)
        hasResumableGame = true
        saveGame()
    }

    func generateFloor() {
        // Deterministic layout for this (seed, floor): same seed = same maps,
        // while events and combat below stay on the live RNG.
        mapRNG = SeededGenerator(seed: baseSeed &+ UInt64(floorNumber) &* 0x9E37_79B9_7F4A_7C15)

        width = mapInt(12...20)
        height = width
        rooms = []
        combat = nil
        resetCombatState()
        guardianRewardPending = false
        floorBossDefeated = false

        grid = Array(
            repeating: Array(repeating: DungeonTile(type: .wall), count: width),
            count: height
        )

        let roomTarget = mapInt(5...min(10, max(5, width * height / 28)))
        var attempts = 0

        while rooms.count < roomTarget && attempts < 400 {
            attempts += 1
            let roomWidth = mapInt(3...min(7, width - 4))
            let roomHeight = mapInt(3...min(7, height - 4))
            let x = mapInt(1...(width - roomWidth - 2))
            let y = mapInt(1...(height - roomHeight - 2))

            let newRoom = DungeonRoom(id: rooms.count, x: x, y: y, width: roomWidth, height: roomHeight)
            if roomOverlaps(newRoom) {
                continue
            }

            carveRoom(newRoom)

            if let previous = rooms.last {
                connectRooms(previous, newRoom)
            }

            rooms.append(newRoom)
        }

        if rooms.count < 2 {
            grid = Array(
                repeating: Array(repeating: DungeonTile(type: .wall), count: width),
                count: height
            )

            let first = DungeonRoom(id: 0, x: 1, y: 1, width: 5, height: 5)
            let second = DungeonRoom(id: 1, x: width - 7, y: height - 7, width: 5, height: 5)
            carveRoom(first)
            carveRoom(second)
            connectRooms(first, second)
            rooms = [first, second]
        }

        for index in 0..<max(0, rooms.count - 2) {
            if mapChance(28), let target = rooms[(index + 1)..<rooms.count].randomElement(using: &mapRNG) {
                connectRooms(rooms[index], target)
            }
        }

        let start = rooms[0].center
        player.x = start.x
        player.y = start.y
        player.facing = .south
        player.stepFrame = 0

        let reachable = floodFill(fromX: start.x, y: start.y)
        let farTiles = reachable.sorted {
            manhattan($0, start) > manhattan($1, start)
        }

        if let stair = farTiles.prefix(9).randomElement(using: &mapRNG) ?? farTiles.first {
            grid[stair.y][stair.x].type = .stairs
        }

        for y in 0..<height {
            for x in 0..<width {
                grid[y][x].explored = false
                grid[y][x].visible = false
                grid[y][x].eventResolved = false
            }
        }

        grid[player.y][player.x].explored = true
        grid[player.y][player.x].eventResolved = true

        updateVisibility()

        if (floorNumber - 1) % DungeonTheme.floorsPerBlock == 0 {
            addLog("You enter \(currentTheme.name). \(currentTheme.introduction)", .system)
        }

        if isBossFloor {
            addLog("A guardian blocks the descent—\(currentTheme.bossName) must fall before you can go deeper.", .system)
        }
    }

    func attemptMove(_ direction: Direction) {
        guard canExplore else { return }

        let nx = player.x + direction.dx
        let ny = player.y + direction.dy

        guard canMoveTo(x: nx, y: ny, dx: direction.dx, dy: direction.dy) else {
            addLog("A wall blocks your path.", .bad)
            haptic(.light)
            return
        }

        player.facing = direction.facing
        player.stepFrame = player.stepFrame == 0 ? 1 : 0
        player.x = nx
        player.y = ny

        let wasUnresolved = !grid[ny][nx].eventResolved
        if wasUnresolved {
            resolveStepEvent(atX: nx, y: ny)
        } else {
            addLog("You move through familiar ground.")
            maybeWanderingDanger(percent: 1)
        }

        if grid[ny][nx].type == .stairs, combat == nil {
            if isBossFloor && !floorBossDefeated {
                // The first arrival already announces the ward in
                // resolveStepEvent; only repeat the reminder on later visits.
                if !wasUnresolved {
                    addLog("The stairwell is sealed by \(currentTheme.bossName). You must defeat the guardian to descend.", .bad)
                }
            } else {
                addLog("A stairway descends into the dark. You can go deeper.", .system)
            }
        }

        updateVisibility()
        saveGame()
    }

    /// Handles a tap on a map cell: move to an adjacent tile, or descend when
    /// tapping the stairs the player is already standing on.
    func tap(x: Int, y: Int) {
        guard canExplore else { return }

        let dx = x - player.x
        let dy = y - player.y

        if dx == 0 && dy == 0 {
            if grid[player.y][player.x].type == .stairs {
                descend()
            }
            return
        }

        if let direction = Direction.from(dx: dx, dy: dy),
           abs(dx) <= 1, abs(dy) <= 1 {
            attemptMove(direction)
        }
    }

    func waitTurn() {
        guard canExplore else { return }
        addLog("You wait and listen.")
        maybeWanderingDanger(percent: 12)
        saveGame()
    }

    func drinkPotion() {
        guard !gameOver, !victory, !guardianRewardPending, pendingLoot == nil, !combatInputLocked else { return }

        guard player.potions > 0 else {
            addLog("You have no potions.", .bad)
            return
        }

        guard player.hp < player.maxHp else {
            addLog("You are already at full HP.")
            return
        }

        player.potions -= 1
        let heal = Int.random(in: 6...10) + Int(Double(player.maxHp) * 0.12)
        let actual = min(heal, player.maxHp - player.hp)
        player.hp += actual
        addLog("You drink a potion and recover \(actual) HP.", .good)

        if combat != nil {
            enemyTurn()
        }
        saveGame()
    }

    func descend() {
        guard canExplore else { return }
        guard playerStandingOnStairs else {
            addLog("You are not standing on stairs.", .bad)
            return
        }

        if isBossFloor && !floorBossDefeated {
            startBossEncounter()
            return
        }

        floorNumber += 1
        recordDepth()
        player.hp = min(player.maxHp, player.hp + 4)
        addLog("You descend to floor \(floorNumber)—\(currentTheme.name).", .system)
        haptic(.success)
        generateFloor()
        saveGame()
    }

    func playerAttack(isHeavy: Bool = false) {
        guard !gameOver, !victory, pendingLoot == nil, !combatInputLocked, var enemy = combat else { return }

        if isHeavy {
            guard combatFocus >= Self.maxCombatFocus else {
                addLog("Heavy Attack requires \(Self.maxCombatFocus) Focus.", .bad)
                haptic(.light)
                return
            }
            combatFocus -= Self.maxCombatFocus
        }

        let attackRoll = rollD20()
        let heavyPenalty = isHeavy ? 2 : 0
        let critThreshold = isHeavy ? 19 : 20
        let total = attackRoll + player.attack + player.weapon.hit - heavyPenalty
        let label = isHeavy ? "Heavy attack" : "Attack"

        setDice(event: "\(attackRoll)", magnitude: "—", text: "\(label) roll: \(total) vs defense \(enemy.defense).")

        // A natural 1 always misses. Once high-level bonuses climb, preserving
        // that rule keeps every visible d20 meaningful.
        if attackRoll != 1 && (attackRoll >= critThreshold || total >= enemy.defense) {
            var damage = rollWeaponDamage(multiplier: isHeavy ? 1.8 : 1.0)
            if attackRoll >= critThreshold {
                damage *= 2
            }
            enemy.hp -= damage
            combat = enemy
            addLog("You hit \(enemy.name) with \(player.weapon.name) for \(damage) damage.", .good)
            flashCombat(attackRoll >= critThreshold ? .crit : .enemyHit)

            if !isHeavy {
                let oldFocus = combatFocus
                let focusGain = attackRoll >= critThreshold ? 2 : 1
                combatFocus = min(Self.maxCombatFocus, combatFocus + focusGain)
                if combatFocus > oldFocus {
                    addLog("Your measured strike builds Focus (\(combatFocus)/\(Self.maxCombatFocus)).", .system)
                }
            }
            haptic(attackRoll >= critThreshold ? .heavy : .light)
        } else {
            addLog(attackRoll == 1 ? "Natural 1 — your attack goes wide." : "You miss \(enemy.name).")
        }

        if let currentEnemy = combat, currentEnemy.hp <= 0 {
            defeatEnemy(currentEnemy)
        } else {
            enemyTurn()
        }
        saveGame()
    }

    /// Trades the player's action for a protected enemy turn and one Focus.
    /// Guard is especially valuable when a boss signature is telegraphed.
    func playerGuard() {
        guard !gameOver, !victory, pendingLoot == nil, !combatInputLocked, combat != nil else { return }

        let oldFocus = combatFocus
        combatFocus = min(Self.maxCombatFocus, combatFocus + 1)
        isGuarding = true
        setDice(event: "🛡", magnitude: "—", text: "Guard: +4 defense and half damage for the next enemy turn.")

        if combatFocus > oldFocus {
            addLog("You brace behind your guard and gain Focus (\(combatFocus)/\(Self.maxCombatFocus)).", .system)
        } else {
            addLog("You brace behind your guard.", .system)
        }
        haptic(.light)
        enemyTurn()
        saveGame()
    }

    func flee() {
        guard !gameOver, !victory, pendingLoot == nil, !combatInputLocked, let enemy = combat else { return }

        let fleeRoll = rollD20()
        let target = 9 + enemy.level / 2
        setDice(event: "\(fleeRoll)", magnitude: "—", text: "Flee roll: \(fleeRoll) vs \(target).")

        if fleeRoll >= target {
            addLog("You escape from \(enemy.name).", .system)
            resetCombatState()
            combat = nil
        } else {
            addLog("You fail to get away.", .bad)
            enemyTurn()
        }
        saveGame()
    }

    private func resolveStepEvent(atX x: Int, y: Int) {
        let eventRoll = rollD20()
        let magnitudeRoll = rollD20()
        setDice(event: "\(eventRoll)", magnitude: "\(magnitudeRoll)", text: describeEventRoll(eventRoll))
        addLog("D20 event roll \(eventRoll); magnitude roll \(magnitudeRoll).", .roll)

        if grid[y][x].type == .stairs {
            addLog("You find the down-stair chamber.", .system)
            if isBossFloor && !floorBossDefeated {
                addLog("\(currentTheme.bossName) wards the passage below.", .bad)
                grid[y][x].eventResolved = true
                startBossEncounter()
                return
            }
            if eventRoll <= 10 {
                addLog("For once, fate leaves the stairs unguarded.")
                grid[y][x].eventResolved = true
                return
            }
        }

        switch eventRoll {
        case 1:
            startEnemyEncounter(tier: "dangerous", magnitudeRoll: magnitudeRoll)
        case 2...4:
            startEnemyEncounter(tier: "normal", magnitudeRoll: magnitudeRoll)
        case 5...6:
            triggerTrap(magnitudeRoll: magnitudeRoll)
        case 7...8:
            findTreasure(magnitudeRoll: magnitudeRoll, quality: "ordinary")
        case 9...15:
            addLog(randomQuietText())
        case 16...18:
            findMinorDiscovery(magnitudeRoll: magnitudeRoll)
        case 19:
            findTreasure(magnitudeRoll: magnitudeRoll, quality: "good")
        default:
            findRareReward(magnitudeRoll: magnitudeRoll)
        }

        grid[y][x].eventResolved = true
    }

    private func startEnemyEncounter(tier: String, magnitudeRoll: Int) {
        let themeIndex = min(enemyNamesByTheme.count - 1, currentTheme.rawValue)
        let names = enemyNamesByTheme[themeIndex]
        var name = names.randomElement() ?? "Dungeon Thing"

        var strengthMod = 0
        if tier == "dangerous" {
            strengthMod = 3
        } else if tier == "wandering" {
            strengthMod = 1
        }

        if magnitudeRoll >= 18 || tier == "dangerous" {
            // "The Unlucky One" becomes "The Ancient Unlucky One", not "Ancient The…".
            if name.hasPrefix("The ") {
                name = "The \(elitePrefix()) \(name.dropFirst(4))"
            } else {
                name = "\(elitePrefix()) \(name)"
            }
        }

        let level = max(1, floorNumber + strengthMod + (magnitudeRoll - 1) / 6)
        // Ordinary encounters should be sharp, not spongey. Floor frequency
        // supplies the attrition; individual fights do not need boss-sized HP.
        let hp = 5 + level * 3 + Int.random(in: 0...3)

        resetCombatState()

        combat = Enemy(
            name: name,
            tier: tier,
            level: level,
            hp: hp,
            maxHp: hp,
            attack: 2 + level / 3,
            defense: 9 + level / 3,
            damage: 3 + (level * 2) / 3,
            xp: 8 + level * 5,
            gold: max(0, Int.random(in: 1...6) + level * 2)
        )

        addLog("\(withArticle(name)) blocks your path!", .bad)
    }

    private func startBossEncounter() {
        guard combat == nil else { return }

        let theme = currentTheme
        let level = floorNumber + 4
        // Guardians remain longer tactical fights, but the old 9 HP per level
        // curve made the first gate a 100+ HP wall against a low-level hero.
        let hp = 24 + level * 6

        resetCombatState()

        combat = Enemy(
            name: theme.bossName,
            tier: "boss",
            level: level,
            hp: hp,
            maxHp: hp,
            attack: 2 + level / 3,
            defense: 11 + level / 3,
            damage: 5 + (level * 2) / 3,
            xp: 30 + level * 10,
            gold: 25 + level * 6
        )

        addLog("\(theme.bossName) rises to block your descent!", .bad)
        addLog("Watch its rhythm: \(theme.signatureMoveName) comes every third turn.", .system)
        haptic(.warning)
    }

    private func enemyTurn() {
        guard !gameOver, !victory, let enemy = combat else { return }

        combatRound += 1
        let usesSignature = enemy.tier == "boss" && combatRound % 3 == 0

        if usesSignature {
            performBossSignature(enemy)
        } else {
            resolveEnemyStrike(enemy, label: "attack")
        }

        isGuarding = false
        checkDeath()
    }

    /// Each guardian has one readable rule that changes how its third turn is
    /// answered. These moves share the ordinary d20 resolution, so defense,
    /// natural 1s, natural 20s, and Guard remain consistent.
    private func performBossSignature(_ enemy: Enemy) {
        let move = currentTheme.signatureMoveName
        addLog("\(enemy.name) unleashes \(move)!", .bad)
        haptic(.heavy)

        switch currentTheme {
        case .wellKept:
            resolveEnemyStrike(enemy, label: move, hitBonus: 3, damageMultiplier: 1.55)

        case .decrepit:
            let dealt = resolveEnemyStrike(enemy, label: move, hitBonus: 1)
            if dealt > 0, var keeper = combat {
                let restored = min(max(1, dealt / 2), keeper.maxHp - keeper.hp)
                if restored > 0 {
                    keeper.hp += restored
                    combat = keeper
                    addLog("Grave energy restores \(restored) HP to \(keeper.name).", .bad)
                }
            }

        case .cave:
            resolveEnemyStrike(enemy, label: "\(move) I", damageMultiplier: 0.65)
            if player.hp > 0 {
                resolveEnemyStrike(enemy, label: "\(move) II", damageMultiplier: 0.65)
            }

        case .flooded:
            let dealt = resolveEnemyStrike(
                enemy,
                label: move,
                hitBonus: 2,
                damageMultiplier: 1.15,
                armorIgnored: player.armor.reduction
            )
            if dealt > 0, combatFocus > 0 {
                combatFocus -= 1
                addLog("The undertow scatters your footing. Focus falls to \(combatFocus).", .bad)
            }

        case .underworld:
            resolveEnemyStrike(
                enemy,
                label: move,
                hitBonus: 2,
                damageMultiplier: 1.7,
                armorIgnored: max(1, player.armor.reduction / 2)
            )

        case .hades:
            resolveEnemyStrike(
                enemy,
                label: move,
                hitBonus: 1,
                damageMultiplier: 1.35,
                armorIgnored: player.armor.reduction,
                advantage: true
            )
        }
    }

    /// Resolves one enemy strike and returns damage actually dealt.
    @discardableResult
    private func resolveEnemyStrike(
        _ enemy: Enemy,
        label: String,
        hitBonus: Int = 0,
        damageMultiplier: Double = 1.0,
        armorIgnored: Int = 0,
        advantage: Bool = false
    ) -> Int {
        let firstRoll = rollD20()
        let secondRoll = advantage ? rollD20() : firstRoll
        let roll = max(firstRoll, secondRoll)
        let rollDisplay = advantage ? "\(firstRoll)/\(secondRoll)" : "\(roll)"
        let guardedDefense = player.totalDefense + (isGuarding ? 4 : 0)
        let total = roll + enemy.attack + hitBonus

        setDice(
            event: rollDisplay,
            magnitude: "—",
            text: "\(label): \(total) vs defense \(guardedDefense)."
        )

        guard roll != 1 && (roll == 20 || total >= guardedDefense) else {
            let reason = roll == 1 ? " Natural 1." : ""
            addLog("\(enemy.name)'s \(label) misses.\(reason)")
            return 0
        }

        let effectiveReduction = max(0, player.armor.reduction - max(0, armorIgnored))
        let afterArmor = max(1, enemy.damage + Int.random(in: 0...3) - effectiveReduction)
        var damage = max(1, Int((Double(afterArmor) * damageMultiplier).rounded()))
        if isGuarding {
            damage = max(1, (damage + 1) / 2)
        }

        player.hp -= damage
        let guardText = isGuarding ? " through your guard" : ""
        addLog("\(enemy.name)'s \(label) hits for \(damage) damage\(guardText).", .bad)
        flashCombat(.playerHit)
        haptic(.warning)
        return damage
    }

    private func defeatEnemy(_ enemy: Enemy) {
        addLog("You defeat \(enemy.name).", .good)
        player.gold += enemy.gold
        gainXp(enemy.xp)
        addLog("You gain \(enemy.xp) XP and \(enemy.gold) gold.", .good)

        if enemy.tier == "boss" {
            floorBossDefeated = true
            player.bossesSlain += 1

            if floorNumber == Self.victoryFloor && !victory {
                resetCombatState()
                combat = nil
                recordDepth()
                addLog("\(enemy.name) falls. The final gate stands open — you have conquered the descent!", .good)
                awardLegacyShards(victoryBonus: true)
                victory = true
                haptic(.success)
                saveGame()
                return
            }

            let next = currentTheme.nextTheme
            if next != currentTheme {
                addLog("The guardian falls. The stairs open toward \(next.name).", .good)
            } else {
                addLog("The guardian falls. The abyss yields, for now.", .good)
            }
            guardianRewardPending = true
            addLog("The guardian's power fractures into three spoils. Choose what this run needs most.", .system)
            haptic(.success)
        } else if chance(min(35, 12 + floorNumber / 2)) {
            player.potions += 1
            addLog("The enemy drops a potion.", .good)
        }

        resetCombatState()
        combat = nil
    }

    func chooseGuardianReward(_ reward: GuardianReward) {
        guard guardianRewardPending, !gameOver, !victory, combat == nil else { return }

        switch reward {
        case .vitality:
            player.maxHp += 4
            let recovery = max(8, Int((Double(player.maxHp) * 0.35).rounded()))
            let actual = min(recovery, player.maxHp - player.hp)
            player.hp += actual
            addLog("You claim the Guardian's Heart: max HP +4 and \(actual) HP restored.", .good)

        case .edge:
            player.attack += 1
            addLog("You temper your weapon in the guardian's essence. Attack +1 for this run.", .good)

        case .provisions:
            let cache = max(30, floorNumber * 8)
            player.potions += 2
            player.gold += cache
            addLog("You take the delver's pack: 2 potions and \(cache) gold.", .good)
        }

        guardianRewardPending = false
        haptic(.success)
        saveGame()
    }

    private func triggerTrap(magnitudeRoll: Int) {
        let trapRoll = rollD20()
        let severity = Int(ceil(Double(magnitudeRoll + floorNumber) / 6.0))
        let damage = max(1, severity + Int.random(in: 0...3) - player.armor.reduction)

        setDice(event: "\(trapRoll)", magnitude: "\(magnitudeRoll)", text: "Trap resolution.")

        switch trapRoll {
        case 1...5:
            player.hp -= damage
            addLog("Dart trap! You take \(damage) damage.", .bad)
        case 6...9:
            let loss = min(player.gold, severity * Int.random(in: 2...6))
            player.gold -= loss
            addLog("A false stone drops your coin pouch. You lose \(loss) gold.", .bad)
        case 10...13:
            player.hp -= damage + 1
            addLog("A pit opens beneath you. You climb out, battered for \(damage + 1) damage.", .bad)
        case 14...17:
            addLog("An alarm bell rings somewhere in the dark. The next danger may be worse.", .bad)
            if chance(50) {
                startEnemyEncounter(tier: "wandering", magnitudeRoll: magnitudeRoll)
            }
        default:
            addLog("You spot the trap at the last second and jam it with a loose stone.", .good)
            gainXp(2 + floorNumber)
        }

        checkDeath()
    }

    private func findTreasure(magnitudeRoll: Int, quality: String) {
        var gold = magnitudeRoll + Int.random(in: 2...8) + floorNumber * 2
        if quality == "good" {
            gold *= 2
        }

        player.gold += gold
        addLog("You find \(gold) gold.", .good)

        if magnitudeRoll >= 9 || quality == "good" {
            let rewardRoll = rollD20()
            switch rewardRoll {
            case 1...5:
                player.potions += 1
                addLog("You also find a healing potion.", .good)
            case 6...12:
                findWeapon(magnitudeRoll: magnitudeRoll, quality: quality)
            case 13...18:
                findArmor(magnitudeRoll: magnitudeRoll, quality: quality)
            default:
                let hpGain = 2 + floorNumber / 2
                player.maxHp += hpGain
                player.hp += hpGain
                addLog("You find a heartstone. Max HP increases by \(hpGain).", .good)
            }
        }
    }

    private func findMinorDiscovery(magnitudeRoll: Int) {
        let roll = rollD20()
        setDice(event: "\(roll)", magnitude: "\(magnitudeRoll)", text: "Discovery resolution.")

        switch roll {
        case 1...5:
            let heal = min(player.maxHp - player.hp, 2 + magnitudeRoll / 5)
            player.hp += heal
            addLog("You find a quiet shrine and recover \(heal) HP.", .good)
        case 6...10:
            let xp = 2 + magnitudeRoll + floorNumber
            gainXp(xp)
            addLog("You decipher old markings and gain \(xp) XP.", .good)
        case 11...15:
            revealMoreMap()
            addLog("You find a charcoal map scratched into the wall. More of the floor is revealed.", .good)
        default:
            player.potions += 1
            addLog("You find a sealed flask tucked under a loose tile. Potion gained.", .good)
        }
    }

    private func findRareReward(magnitudeRoll: Int) {
        let rareRoll = rollD20()
        setDice(event: "\(rareRoll)", magnitude: "\(magnitudeRoll)", text: "Rare reward.")

        switch rareRoll {
        case 1...5:
            let weapon = generateWeapon(magnitudeRoll: magnitudeRoll + 8, forcedTier: "relic")
            addLog("Natural 20! You uncover a weapon that hums with stored lightning.", .good)
            offerWeapon(weapon, forceEquip: true)
        case 6...10:
            let armor = generateArmor(magnitudeRoll: magnitudeRoll + 8, forcedTier: "relic")
            addLog("Natural 20! You find armor etched with old protective marks.", .good)
            offerArmor(armor, forceEquip: true)
        case 11...15:
            let gain = 5 + magnitudeRoll / 2
            player.maxHp += gain
            player.hp = player.maxHp
            addLog("Natural 20! A golden shrine restores you and raises max HP by \(gain).", .good)
        default:
            let gold = 60 + magnitudeRoll * floorNumber
            player.gold += gold
            addLog("Natural 20! A hidden cache spills open: \(gold) gold.", .good)
        }

        gainXp(10 + floorNumber * 2)
    }

    private func findWeapon(magnitudeRoll: Int, quality: String) {
        let bonus = quality == "good" ? 4 : 0
        let weapon = generateWeapon(magnitudeRoll: magnitudeRoll + bonus)
        addLog("You find a \(describeWeapon(weapon)).", .good)
        offerWeapon(weapon)
    }

    private func findArmor(magnitudeRoll: Int, quality: String) {
        let bonus = quality == "good" ? 4 : 0
        let armor = generateArmor(magnitudeRoll: magnitudeRoll + bonus)
        addLog("You find \(describeArmor(armor)).", .good)
        offerArmor(armor)
    }

    private func offerWeapon(_ weapon: Weapon, forceEquip: Bool = false) {
        // forceEquip relics still present a choice — sell pays full value if declined.
        pendingLoot = .weapon(weapon)
        if forceEquip {
            addLog("A relic awaits your judgment: \(weapon.name).", .system)
        } else {
            addLog("Choose: equip \(weapon.name), or sell it.", .system)
        }
    }

    private func offerArmor(_ armor: Armor, forceEquip: Bool = false) {
        pendingLoot = .armor(armor)
        if forceEquip {
            addLog("A relic awaits your judgment: \(armor.name).", .system)
        } else {
            addLog("Choose: equip \(armor.name), or sell it.", .system)
        }
    }

    /// Resolves the pending loot choice. Equip swaps and sells the old piece;
    /// sell converts the find to gold (full value for relics that lost the score race).
    func resolveLoot(equip: Bool) {
        guard let loot = pendingLoot else { return }
        pendingLoot = nil

        switch loot {
        case .weapon(let weapon):
            let current = player.weapon
            if equip {
                player.weapon = weapon
                let sale = max(1, current.value / 2)
                player.gold += sale
                addLog("Equipped \(weapon.name). Sold \(current.name) for \(sale) gold.", .good)
                haptic(.success)
            } else {
                let fullValue = weapon.score <= current.score && weapon.rarity == "Relic"
                let sale = fullValue ? weapon.value : max(1, weapon.value / 2)
                player.gold += sale
                addLog("Sold \(weapon.name) for \(sale) gold.", .good)
                haptic(.light)
            }
        case .armor(let armor):
            let current = player.armor
            if equip {
                player.armor = armor
                let sale = max(1, current.value / 2)
                player.gold += sale
                addLog("Equipped \(armor.name). Sold \(current.name) for \(sale) gold.", .good)
                haptic(.success)
            } else {
                let fullValue = armor.score <= current.score && armor.rarity == "Relic"
                let sale = fullValue ? armor.value : max(1, armor.value / 2)
                player.gold += sale
                addLog("Sold \(armor.name) for \(sale) gold.", .good)
                haptic(.light)
            }
        }

        saveGame()
    }

    private func generateWeapon(magnitudeRoll: Int, forcedTier: String = "") -> Weapon {
        let rarity = rarityForRoll(magnitudeRoll, forcedTier: forcedTier)
        let floorBias = min(weaponBases.count - 1, max(0, (floorNumber - 1) / 2))
        let maxIndex = min(weaponBases.count - 1, max(0, floorBias + Int.random(in: 1...3)))
        let base = weaponBases[Int.random(in: 0...maxIndex)]

        let hit = base.hit + rarity.power / 2
        let dice = base.dice + (rarity.power >= 3 ? 2 : 0)
        let damage = base.damage + rarity.power + floorNumber / 4
        let value = rarity.value + base.dice * 3 + damage * 8 + max(0, hit) * 6

        return Weapon(
            name: "\(rarity.name) \(base.name)",
            hit: hit,
            dice: dice,
            damage: damage,
            rarity: rarity.name,
            value: value
        )
    }

    private func generateArmor(magnitudeRoll: Int, forcedTier: String = "") -> Armor {
        let rarity = rarityForRoll(magnitudeRoll, forcedTier: forcedTier)
        let floorBias = min(armorBases.count - 1, max(0, (floorNumber - 1) / 2))
        let maxIndex = min(armorBases.count - 1, max(0, floorBias + Int.random(in: 1...3)))
        let base = armorBases[Int.random(in: 0...maxIndex)]

        let defense = base.defense + rarity.power
        let reduction = base.reduction + rarity.power / 2 + floorNumber / 6
        let value = rarity.value + defense * 8 + reduction * 14

        return Armor(
            name: "\(rarity.name) \(base.name)",
            defense: defense,
            reduction: reduction,
            rarity: rarity.name,
            value: value
        )
    }

    private func rarityForRoll(_ magnitudeRoll: Int, forcedTier: String) -> Rarity {
        if forcedTier == "relic" {
            return rarities[4]
        }

        let adjusted = magnitudeRoll + floorNumber / 2
        switch adjusted {
        case 23...:
            return rarities[4]
        case 18...:
            return rarities[3]
        case 13...:
            return rarities[2]
        case 8...:
            return rarities[1]
        default:
            return rarities[0]
        }
    }

    private func gainXp(_ amount: Int) {
        player.xp += amount
        while player.xp >= player.level * 40 {
            player.xp -= player.level * 40
            player.level += 1
            player.maxHp += 5
            player.hp = player.maxHp
            player.attack += 1
            addLog("Level up! You are now level \(player.level). HP restored, attack increased.", .good)
            haptic(.success)
        }
    }

    private func maybeWanderingDanger(percent: Int) {
        // Backtracking should carry tension without becoming a fresh encounter
        // every few squares. Depth pressure rises slowly and caps at +7%.
        let depthPressure = min(7, max(0, (floorNumber - 1) / 4))
        if chance(percent + depthPressure) {
            let magnitude = rollD20()
            setDice(event: "—", magnitude: "\(magnitude)", text: "Something heard you.")
            addLog("The dungeon answers your hesitation.", .bad)
            startEnemyEncounter(tier: "wandering", magnitudeRoll: magnitude)
        }
    }

    private func checkDeath() {
        if player.hp <= 0 {
            player.hp = 0
            gameOver = true
            guardianRewardPending = false
            pendingLoot = nil
            resetCombatState()
            combat = nil
            recordDepth()
            addLog("You fall. The dungeon keeps your name.", .bad)
            awardLegacyShards(victoryBonus: false)
            setDice(event: "☠", magnitude: "☠", text: "Game over. Start a new game to try again.")
            haptic(.error)
            // Clear the active save so Continue does not reopen a dead run.
            GameSaveStore.delete()
            hasResumableGame = false
        }
    }

    private func rollWeaponDamage(multiplier: Double = 1.0) -> Int {
        let base = Int.random(in: 1...player.weapon.dice) + player.weapon.damage + player.level / 2
        return max(1, Int(Double(base) * multiplier))
    }

    private func rollD20() -> Int {
        Int.random(in: 1...20)
    }

    private func chance(_ percent: Int) -> Bool {
        Int.random(in: 1...100) <= min(100, max(0, percent))
    }

    private func resetCombatState() {
        combatFocus = 0
        isGuarding = false
        combatRound = 0
    }

    private func recordDepth() {
        if floorNumber > bestDepth {
            bestDepth = floorNumber
            UserDefaults.standard.set(bestDepth, forKey: "d20.bestDepth")
        }
    }

    // MARK: - Legacy (meta-progression)

    /// Awards legacy shards at the end of a run: depth plus a bonus per boss
    /// slain, plus a large bonus for winning outright.
    private func awardLegacyShards(victoryBonus: Bool) {
        // Only pay for progress not already paid out at victory.
        let newFloors = max(0, floorNumber - shardCreditedFloor)
        let newBosses = max(0, player.bossesSlain - shardCreditedBosses)
        var earned = newFloors + newBosses * 5
        if victoryBonus {
            earned += 30
        }
        shardCreditedFloor = max(shardCreditedFloor, floorNumber)
        shardCreditedBosses = max(shardCreditedBosses, player.bossesSlain)
        // Cumulative, so the end screen shows the whole run's total.
        shardsEarnedThisRun += earned
        legacyShards += earned
        UserDefaults.standard.set(legacyShards, forKey: "d20.shards")
        addLog("Your legend endures: +\(earned) legacy shards.", .system)
    }

    func rank(of boon: Boon) -> Int {
        boonRanks[boon] ?? 0
    }

    func canBuyBoon(_ boon: Boon) -> Bool {
        let rank = rank(of: boon)
        return rank < boon.maxRank && legacyShards >= boon.cost(atRank: rank)
    }

    func buyBoon(_ boon: Boon) {
        let currentRank = rank(of: boon)
        guard currentRank < boon.maxRank else { return }
        let cost = boon.cost(atRank: currentRank)
        guard legacyShards >= cost else { return }

        legacyShards -= cost
        boonRanks[boon] = currentRank + 1
        UserDefaults.standard.set(legacyShards, forKey: "d20.shards")
        UserDefaults.standard.set(currentRank + 1, forKey: boon.storageKey)
        haptic(.success)
    }

    /// Applies purchased boons to a freshly created player at run start.
    private func applyBoons() {
        let vitality = rank(of: .vitality)
        let fortune = rank(of: .fortune)
        let edge = rank(of: .edge)

        player.maxHp += vitality * 4
        player.hp = player.maxHp
        player.potions += fortune
        player.attack += edge

        if vitality + fortune + edge > 0 {
            addLog("Your legacy strengthens you before the descent.", .system)
        }
    }

    // MARK: - Camp (gold sinks)

    var campPotionCost: Int { 15 + floorNumber * 3 }
    var campHealCost: Int { 12 + floorNumber * 2 + player.maxHp / 6 }
    var campHeartstoneCost: Int { 45 + floorNumber * 6 + player.heartstonesBought * 55 }
    var campWhetstoneCost: Int { 60 + floorNumber * 8 + player.whetstonesBought * 70 }
    var campTributeCost: Int { 120 + player.tributesGiven * 40 }

    func campBuyPotion() {
        guard canExplore else { return }
        guard player.gold >= campPotionCost else {
            addLog("Not enough gold for a potion (\(campPotionCost)).", .bad)
            return
        }
        player.gold -= campPotionCost
        player.potions += 1
        addLog("A shrouded peddler sells you a potion for \(campPotionCost) gold.", .good)
        haptic(.light)
        saveGame()
    }

    func campBuyHealing() {
        guard canExplore else { return }
        guard player.hp < player.maxHp else {
            addLog("You are already at full HP.")
            return
        }
        guard player.gold >= campHealCost else {
            addLog("Not enough gold to rest (\(campHealCost)).", .bad)
            return
        }
        player.gold -= campHealCost
        let heal = min(player.maxHp - player.hp, max(6, Int(Double(player.maxHp) * 0.3)))
        player.hp += heal
        addLog("You pay \(campHealCost) gold for a rest and recover \(heal) HP.", .good)
        haptic(.light)
        saveGame()
    }

    func campBuyHeartstone() {
        guard canExplore else { return }
        guard player.gold >= campHeartstoneCost else {
            addLog("Not enough gold for a heartstone (\(campHeartstoneCost)).", .bad)
            return
        }
        player.gold -= campHeartstoneCost
        player.maxHp += 4
        player.hp += 4
        player.heartstonesBought += 1
        addLog("You buy a heartstone for \(campHeartstoneCost) gold. Max HP +4. The next will cost more.", .good)
        haptic(.success)
        saveGame()
    }

    func campBuyWhetstone() {
        guard canExplore else { return }
        guard player.gold >= campWhetstoneCost else {
            addLog("Not enough gold for a whetstone (\(campWhetstoneCost)).", .bad)
            return
        }
        player.gold -= campWhetstoneCost
        player.attack += 1
        player.whetstonesBought += 1
        addLog("You buy a whetstone for \(campWhetstoneCost) gold. Attack +1. The next will cost more.", .good)
        haptic(.success)
        saveGame()
    }

    func campBuyTribute() {
        guard canExplore else { return }
        guard player.gold >= campTributeCost else {
            addLog("Not enough gold to offer tribute (\(campTributeCost)).", .bad)
            return
        }
        player.gold -= campTributeCost
        player.tributesGiven += 1
        legacyShards += 1
        UserDefaults.standard.set(legacyShards, forKey: "d20.shards")
        addLog("You melt \(campTributeCost) gold into a legacy shard ⬡. It endures beyond this run.", .good)
        haptic(.success)
        saveGame()
    }

    /// Ends the victory celebration and lets the run continue into the endless depths.
    func continueAfterVictory() {
        victory = false
        addLog("You press on past the ferryman's post. The abyss has no floor.", .system)
        saveGame()
    }

    func haptic(_ kind: HapticKind) {
        #if canImport(UIKit)
        switch kind {
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .heavy:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        #endif
    }

    private func setDice(event: String, magnitude: String, text: String) {
        eventDieText = event
        magnitudeDieText = magnitude
        diceText = text
        diceRollToken &+= 1
    }

    private func flashCombat(_ kind: CombatFlash) {
        combatFlashTask?.cancel()
        combatFlash = kind
        combatFlashTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 320_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            if combatFlash == kind {
                combatFlash = .none
            }
        }
    }

    private func addLog(_ text: String, _ kind: LogEntry.Kind = .normal) {
        logEntries.append(LogEntry(text: text, kind: kind))
        if logEntries.count > 120 {
            logEntries.removeFirst(logEntries.count - 120)
        }
    }

    private func roomOverlaps(_ room: DungeonRoom) -> Bool {
        rooms.contains { existing in
            !(room.x + room.width + 1 < existing.x ||
              room.x > existing.x + existing.width + 1 ||
              room.y + room.height + 1 < existing.y ||
              room.y > existing.y + existing.height + 1)
        }
    }

    private func carveRoom(_ room: DungeonRoom) {
        for y in room.y..<(room.y + room.height) {
            for x in room.x..<(room.x + room.width) {
                grid[y][x] = DungeonTile(type: .floor, roomId: room.id)
            }
        }
    }

    private func connectRooms(_ a: DungeonRoom, _ b: DungeonRoom) {
        let ca = a.center
        let cb = b.center

        if mapBool() {
            carveHorizontal(from: ca.x, to: cb.x, y: ca.y)
            carveVertical(from: ca.y, to: cb.y, x: cb.x)
        } else {
            carveVertical(from: ca.y, to: cb.y, x: ca.x)
            carveHorizontal(from: ca.x, to: cb.x, y: cb.y)
        }
    }

    private func carveHorizontal(from x1: Int, to x2: Int, y: Int) {
        for x in min(x1, x2)...max(x1, x2) {
            carveCorridorTile(x: x, y: y)
        }
    }

    private func carveVertical(from y1: Int, to y2: Int, x: Int) {
        for y in min(y1, y2)...max(y1, y2) {
            carveCorridorTile(x: x, y: y)
        }
    }

    private func carveCorridorTile(x: Int, y: Int) {
        guard inBounds(x: x, y: y) else { return }

        if grid[y][x].type == .wall {
            grid[y][x] = DungeonTile(type: .floor)
        }

        // A door only belongs where a corridor tile (not part of any room)
        // meets a room — an actual entrance, never mid-room.
        if grid[y][x].roomId == nil, touchesRoom(x: x, y: y), mapChance(45) {
            grid[y][x].type = .door
        }
    }

    private func touchesRoom(x: Int, y: Int) -> Bool {
        let cardinals = [Direction.north, .east, .south, .west]
        return cardinals.contains { direction in
            let nx = x + direction.dx
            let ny = y + direction.dy
            return inBounds(x: nx, y: ny) && grid[ny][nx].roomId != nil
        }
    }

    private func inBounds(x: Int, y: Int) -> Bool {
        x >= 0 && y >= 0 && x < width && y < height
    }

    private func isPassable(x: Int, y: Int) -> Bool {
        inBounds(x: x, y: y) && grid[y][x].type != .wall
    }

    private func canMoveTo(x nx: Int, y ny: Int, dx: Int, dy: Int) -> Bool {
        guard isPassable(x: nx, y: ny) else { return false }

        if dx != 0 && dy != 0 {
            let sideA = isPassable(x: player.x + dx, y: player.y)
            let sideB = isPassable(x: player.x, y: player.y + dy)
            if !sideA || !sideB {
                return false
            }
        }

        return true
    }

    private func floodFill(fromX startX: Int, y startY: Int) -> [GridPoint] {
        var queue = [GridPoint(x: startX, y: startY)]
        var seen: Set<GridPoint> = [GridPoint(x: startX, y: startY)]
        var result: [GridPoint] = []

        while !queue.isEmpty {
            let current = queue.removeFirst()
            result.append(current)

            for direction in [Direction.north, .east, .south, .west] {
                let next = GridPoint(x: current.x + direction.dx, y: current.y + direction.dy)
                if !seen.contains(next), isPassable(x: next.x, y: next.y) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }

        return result
    }

    private func updateVisibility() {
        for y in 0..<height {
            for x in 0..<width {
                grid[y][x].visible = false
            }
        }

        let radius = 3
        for y in (player.y - radius)...(player.y + radius) {
            for x in (player.x - radius)...(player.x + radius) {
                guard inBounds(x: x, y: y) else { continue }
                let distance = max(abs(x - player.x), abs(y - player.y))
                if distance <= radius {
                    grid[y][x].visible = true
                    grid[y][x].explored = true
                }
            }
        }
    }

    private func revealMoreMap() {
        let radius = 4
        for y in (player.y - radius)...(player.y + radius) {
            for x in (player.x - radius)...(player.x + radius) {
                guard inBounds(x: x, y: y) else { continue }
                if abs(x - player.x) + abs(y - player.y) <= radius + 1 {
                    grid[y][x].visible = true
                    grid[y][x].explored = true
                }
            }
        }
    }

    private func manhattan(_ a: GridPoint, _ b: GridPoint) -> Int {
        abs(a.x - b.x) + abs(a.y - b.y)
    }

    private func describeEventRoll(_ roll: Int) -> String {
        switch roll {
        case 1:
            return "Dangerous enemy."
        case 2...4:
            return "Enemy."
        case 5...6:
            return "Trap or hazard."
        case 7...8:
            return "Treasure."
        case 9...15:
            return "Quiet."
        case 16...18:
            return "Discovery."
        case 19:
            return "Good treasure."
        default:
            return "Rare reward."
        }
    }

    private func randomQuietText() -> String {
        [
            "The chamber is quiet except for your footsteps.",
            "Dust stirs, but nothing else moves.",
            "You find old scratches on the wall. They look like tally marks.",
            "A cold draft moves through the stones.",
            "The floor creaks, but holds.",
            "You hear something far below. It does not hear you."
        ].randomElement() ?? "The area is quiet."
    }

    private func elitePrefix() -> String {
        Enemy.elitePrefixes.randomElement() ?? "Ancient"
    }

    /// "A Dust Goblin", "An Ancient Ghoul", "The Unlucky One".
    private func withArticle(_ name: String) -> String {
        if name.hasPrefix("The ") { return name }
        let startsWithVowel = name.first.map { "AEIOU".contains($0) } ?? false
        return (startsWithVowel ? "An " : "A ") + name
    }

    private func describeWeapon(_ weapon: Weapon) -> String {
        "\(weapon.name) (+\(weapon.hit) hit, d\(weapon.dice)+\(weapon.damage) damage)"
    }

    private func describeArmor(_ armor: Armor) -> String {
        "\(armor.name) (+\(armor.defense) defense, \(armor.reduction) reduction)"
    }
}
