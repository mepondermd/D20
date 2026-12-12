import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum AppScreen {
    case title
    case game
}

struct RootView: View {
    @StateObject private var engine = GameEngine()
    @State private var screen: AppScreen = .title

    var body: some View {
        Group {
            switch screen {
            case .title:
                TitleView(engine: engine) { screen = .game }
            case .game:
                ContentView(engine: engine, onMenu: { screen = .title })
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct TitleView: View {
    @ObservedObject var engine: GameEngine
    var onPlay: () -> Void

    @State private var showSeedEntry = false
    @State private var showRules = false
    @State private var showLegacy = false
    @State private var seedInput = ""
    @State private var seedError = false
    @State private var confirmAbandon = false
    @State private var pendingStart: PendingStart?

    private enum PendingStart {
        case random
        case seed(UInt64)
    }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                Image("TitleBackground")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                    .clipped()
            }
            .ignoresSafeArea()

            // Darken the lower area so the menu stays legible over the art.
            LinearGradient(
                colors: [.clear, .black.opacity(0.15), .black.opacity(0.7), .black.opacity(0.92)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            GeometryReader { geo in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 14) {
                        // TEMP: round-trip test marker. Remove after testing.
                        Text("TEST")
                            .font(.system(size: 72, weight: .black, design: .serif))
                            .foregroundStyle(.red)
                            .shadow(color: .black, radius: 4)

                        VStack(spacing: 12) {
                            if engine.hasResumableGame {
                                Button("Continue") {
                                    onPlay()
                                }
                                .goldButton()
                            }

                            Button(engine.hasResumableGame ? "New Game" : "Descend") {
                                if engine.hasResumableGame {
                                    pendingStart = .random
                                    confirmAbandon = true
                                } else {
                                    engine.newGame()
                                    onPlay()
                                }
                            }
                            .controlButton()

                            Button("Enter Seed") {
                                seedInput = ""
                                seedError = false
                                showSeedEntry = true
                            }
                            .controlButton()

                            Button(showLegacy ? "Hide Legacy" : "Legacy Shop  ⬡ \(engine.legacyShards)") {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showLegacy.toggle()
                                }
                            }
                            .controlButton()

                            Button("How to Play") {
                                showRules = true
                            }
                            .controlButton()
                        }
                        .frame(maxWidth: 320)

                        if showLegacy {
                            LegacyPanel(engine: engine)
                                .frame(maxWidth: 360)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        if engine.hasResumableGame {
                            Text("Current seed  \(engine.seedCode)")
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.parchment.opacity(0.9))
                        }

                        Text("Best depth: Floor \(max(1, engine.bestDepth))  ·  Legacy ⬡ \(engine.legacyShards)")
                            .font(.caption)
                            .foregroundStyle(.parchmentMuted)
                            .multilineTextAlignment(.center)

                        Text("© 2026 Half-Eaten Toast")
                            .font(.caption2)
                            .foregroundStyle(.parchmentMuted.opacity(0.8))
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 42)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: geo.size.height, alignment: .bottom)
                }
            }

            if showSeedEntry {
                seedEntryOverlay
            }

            if showRules {
                rulesOverlay
            }
        }
        .alert("Abandon this expedition?", isPresented: $confirmAbandon) {
            Button("Keep Going", role: .cancel) {
                pendingStart = nil
            }
            Button("Start New Run", role: .destructive) {
                switch pendingStart {
                case .random:
                    engine.newGame()
                    onPlay()
                case .seed(let seed):
                    engine.newGame(seed: seed)
                    showSeedEntry = false
                    onPlay()
                case .none:
                    break
                }
                pendingStart = nil
            }
        } message: {
            Text("Your current run on seed \(engine.seedCode) will be lost. Legacy shards and boons are kept.")
        }
    }

    private var seedEntryOverlay: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()

            VStack(spacing: 16) {
                Text("Enter Seed")
                    .font(.system(size: 26, weight: .black, design: .serif))
                    .foregroundStyle(.goldLight)

                Text("Type a seed code to generate its dungeon. The same seed always builds the same maps.")
                    .font(.caption)
                    .foregroundStyle(.parchmentMuted)
                    .multilineTextAlignment(.center)

                TextField("e.g. 4F8A2K", text: $seedInput)
                    .onChange(of: seedInput) { newValue in
                        if newValue.count > RunSeed.maxCodeLength {
                            seedInput = String(newValue.prefix(RunSeed.maxCodeLength))
                        }
                        seedError = false
                    }
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(.parchmentLight)
                    .multilineTextAlignment(.center)
                    .padding(12)
                    .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(seedError ? Color(red: 1, green: 0.4, blue: 0.35) : Color.gold.opacity(0.4), lineWidth: 1)
                    )

                if seedError {
                    Text("That isn't a valid seed code.")
                        .font(.caption)
                        .foregroundStyle(Color(red: 1, green: 0.5, blue: 0.4))
                }

                Button("Descend") {
                    if let seed = RunSeed.parse(seedInput) {
                        if engine.hasResumableGame {
                            pendingStart = .seed(seed)
                            confirmAbandon = true
                        } else {
                            engine.newGame(seed: seed)
                            showSeedEntry = false
                            onPlay()
                        }
                    } else {
                        seedError = true
                    }
                }
                .goldButton()

                Button("Cancel") {
                    showSeedEntry = false
                }
                .controlButton()
            }
            .padding(24)
            .frame(maxWidth: 360)
            .background(.panelGradient, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gold.opacity(0.4), lineWidth: 2))
            .padding(20)
        }
    }

    private var rulesOverlay: some View {
        ZStack {
            Color.black.opacity(0.94).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    Text("How to Play")
                        .font(.system(size: 26, weight: .black, design: .serif))
                        .foregroundStyle(.goldLight)

                    RulesPanel()

                    Button("Close") {
                        showRules = false
                    }
                    .controlButton()
                }
                .padding(24)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private enum PlayTab: String, CaseIterable, Identifiable {
    case controls = "Play"
    case log = "Log"
    case hero = "Hero"
    case info = "Info"

    var id: String { rawValue }
}

struct ContentView: View {
    @ObservedObject var engine: GameEngine
    var onMenu: () -> Void = {}
    @State private var playTab: PlayTab = .controls
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.width < 980
            let landscape = proxy.size.width > proxy.size.height

            ZStack {
                DungeonBackground(theme: engine.currentTheme)

                if compact {
                    if landscape {
                        CompactLandscapeLayout(
                            engine: engine,
                            playTab: $playTab,
                            size: proxy.size,
                            onMenu: onMenu
                        )
                    } else {
                        CompactPortraitLayout(
                            engine: engine,
                            playTab: $playTab,
                            size: proxy.size,
                            onMenu: onMenu
                        )
                    }
                } else {
                    // Legend now sits below the map, so the map row gets the full
                    // panel width. Bound the sidebar's height explicitly so it scrolls.
                    let sidebarWidth: CGFloat = 340
                    let regularMapSide = max(380, min(proxy.size.width - sidebarWidth - 90, proxy.size.height * 0.46))
                    let contentHeight = max(300, proxy.size.height - 184)

                    VStack(spacing: 10) {
                        HeaderView(engine: engine, onMenu: onMenu)
                        ThemeBanner(engine: engine, compact: false)

                        HStack(alignment: .top, spacing: 10) {
                            MapPanel(engine: engine, compact: false, regularMapSide: regularMapSide)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                            ScrollView {
                                SidebarView(engine: engine)
                                    .padding(.bottom, 22)
                            }
                            .frame(width: sidebarWidth, height: contentHeight)
                            .overlay(alignment: .bottom) {
                                HStack(spacing: 8) {
                                    Image(systemName: "chevron.compact.down")
                                    Text("scroll for log, foes & rules")
                                        .font(.system(size: 11, weight: .semibold, design: .serif))
                                    Image(systemName: "chevron.compact.down")
                                }
                                .foregroundStyle(.gold.opacity(0.5))
                                .frame(maxWidth: .infinity)
                                .padding(.top, 14)
                                .padding(.bottom, 4)
                                .background(
                                    LinearGradient(
                                        colors: [.clear, .black.opacity(0.65)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .allowsHitTesting(false)
                            }
                        }
                        .frame(maxHeight: .infinity, alignment: .top)
                    }
                    .padding(10)
                }

                if engine.guardianRewardPending {
                    GuardianRewardView(engine: engine)
                }

                if let loot = engine.pendingLoot, !engine.gameOver, !engine.victory {
                    LootChoiceOverlay(engine: engine, loot: loot)
                }

                if engine.gameOver {
                    GameOverView(engine: engine)
                }

                if engine.victory {
                    VictoryView(engine: engine)
                }
            }
            .onChange(of: engine.combat?.id) { combatID in
                if combatID != nil {
                    playTab = .controls
                }
            }
            .onChange(of: scenePhase) { phase in
                if phase == .background || phase == .inactive {
                    engine.saveGame()
                }
            }
        }
    }
}

// MARK: - Compact Layouts

private struct CompactPortraitLayout: View {
    @ObservedObject var engine: GameEngine
    @Binding var playTab: PlayTab
    let size: CGSize
    var onMenu: () -> Void = {}

    private var mapSide: CGFloat {
        // Fill the panel width edge-to-edge; only shrink if there isn't enough
        // vertical room left for the controls beneath it.
        let widthFit = size.width - 44
        let heightFit = size.height - 460
        return max(240, min(widthFit, heightFit))
    }

    var body: some View {
        VStack(spacing: 4) {
            HeaderView(engine: engine, compact: true, onMenu: onMenu)
            ThemeBanner(engine: engine)

            DungeonGridView(engine: engine, side: mapSide)
                .padding(.horizontal, 6)
                .padding(8)
                .background(.panelGradient, in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.32), lineWidth: 2))

            LatestEventBanner(engine: engine)

            PlayTabBar(selection: $playTab, inCombat: engine.combat != nil)

            tabContent
                .frame(maxHeight: .infinity)
        }
        .padding(8)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch playTab {
        case .controls:
            HStack(alignment: .top, spacing: 8) {
                Group {
                    if engine.combat != nil {
                        CombatOffensePad(engine: engine)
                    } else {
                        MovePad(engine: engine, compact: true, fill: true)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                DicePanel(engine: engine, compact: true, fill: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        case .log:
            LogPanel(engine: engine, flex: true)
        case .hero:
            ScrollView {
                if let enemy = engine.combat {
                    CombatPanel(engine: engine, enemy: enemy, compact: true, showActions: false)
                } else {
                    HeroPanel(engine: engine, compact: true)
                }
            }
        case .info:
            ScrollView {
                VStack(spacing: 10) {
                    SeedPanel(engine: engine)
                    EnemyCompendium(compact: true)
                }
            }
        }
    }
}

private struct CompactLandscapeLayout: View {
    @ObservedObject var engine: GameEngine
    @Binding var playTab: PlayTab
    let size: CGSize
    var onMenu: () -> Void = {}

    private var mapSide: CGFloat {
        min(size.height - 72, size.width * 0.48, 420)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(spacing: 4) {
                HeaderView(engine: engine, compact: true, onMenu: onMenu)
                ThemeBanner(engine: engine)

                DungeonGridView(engine: engine, side: mapSide)
                    .padding(8)
                    .background(.panelGradient, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.32), lineWidth: 2))

                LatestEventBanner(engine: engine)

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: 6) {
                PlayTabBar(selection: $playTab, inCombat: engine.combat != nil)

                tabContent
                    .frame(maxHeight: .infinity)
            }
            .frame(width: min(340, size.width * 0.44))
        }
        .padding(8)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch playTab {
        case .controls:
            VStack(spacing: 8) {
                DicePanel(engine: engine, compact: true)
                Group {
                    if engine.combat != nil {
                        CombatOffensePad(engine: engine)
                    } else {
                        MovePad(engine: engine, compact: true, fill: true)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        case .log:
            LogPanel(engine: engine, flex: true)
        case .hero:
            ScrollView {
                if let enemy = engine.combat {
                    CombatPanel(engine: engine, enemy: enemy, compact: true, showActions: false)
                } else {
                    HeroPanel(engine: engine, compact: true)
                }
            }
        case .info:
            ScrollView {
                VStack(spacing: 10) {
                    SeedPanel(engine: engine)
                    EnemyCompendium(compact: true)
                }
            }
        }
    }
}

private struct LatestEventBanner: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        if let latest = engine.logEntries.last {
            Text(latest.text)
                .font(.system(size: 13, weight: .medium, design: .serif))
                .foregroundStyle(color(for: latest.kind))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.50), in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.20), lineWidth: 1))
                .animation(.easeOut(duration: 0.15), value: latest.id)
        }
    }

    private func color(for kind: LogEntry.Kind) -> Color {
        switch kind {
        case .normal: return .parchment
        case .good: return Color(red: 0.86, green: 0.82, blue: 0.36)
        case .bad: return Color(red: 1.0, green: 0.40, blue: 0.36)
        case .roll: return .parchmentLight
        case .system: return Color(red: 0.62, green: 0.73, blue: 1.0)
        }
    }
}

private struct PlayTabBar: View {
    @Binding var selection: PlayTab
    let inCombat: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(PlayTab.allCases) { tab in
                Button {
                    selection = tab
                } label: {
                    HStack(spacing: 4) {
                        Text(tab.rawValue)
                        if tab == .hero && inCombat {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 7, height: 7)
                        }
                    }
                    .font(.system(size: 13, weight: selection == tab ? .bold : .semibold, design: .serif))
                    .foregroundStyle(selection == tab ? .goldLight : .parchmentMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        selection == tab
                            ? Color.gold.opacity(0.18)
                            : Color.black.opacity(0.25),
                        in: RoundedRectangle(cornerRadius: 5)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(selection == tab ? Color.gold.opacity(0.45) : Color.gold.opacity(0.15), lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct ThemeBanner: View {
    @ObservedObject var engine: GameEngine
    var compact: Bool = true

    var body: some View {
        HStack(spacing: 8) {
            Text(engine.currentTheme.name)
                .font(.system(size: compact ? 11 : 14, weight: .bold, design: .serif))
                .foregroundStyle(engine.currentTheme.palette.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Spacer(minLength: 4)

            if engine.isBossFloor && !engine.floorBossDefeated {
                Text("⚔ BOSS GATE")
                    .font(.system(size: compact ? 9 : 11, weight: .black, design: .serif))
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.33))
            }

            Text("Floor \(engine.floorNumber)")
                .font(.system(size: compact ? 10 : 12, weight: .semibold, design: .serif))
                .foregroundStyle(.parchmentMuted)
        }
        .padding(.horizontal, compact ? 8 : 12)
        .padding(.vertical, compact ? 4 : 6)
        .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 4))
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(engine.currentTheme.palette.accent.opacity(0.35), lineWidth: 1)
        )
    }
}

struct DungeonBackground: View {
    let theme: DungeonTheme

    var body: some View {
        let palette = theme.palette
        ZStack {
            Color.black.ignoresSafeArea()

            LinearGradient(
                colors: [palette.backgroundTop, palette.backgroundBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            GridPattern()
                .stroke(palette.gridStroke, lineWidth: 1)
                .ignoresSafeArea()
        }
    }
}

struct GridPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 42

        var x: CGFloat = 0
        while x <= rect.width {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
            x += step
        }

        var y: CGFloat = 0
        while y <= rect.height {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
            y += step
        }

        return path
    }
}

struct HeaderView: View {
    @ObservedObject var engine: GameEngine
    var compact: Bool = false
    var onMenu: () -> Void = {}

    private var bestShown: Int { max(1, max(engine.bestDepth, engine.floorNumber)) }

    var body: some View {
        Group {
            if compact {
                compactHeader
            } else {
                wideHeader
            }
        }
        .background(.panelGradient, in: RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.32), lineWidth: 2))
        .shadow(color: .black.opacity(compact ? 0.35 : 0.55), radius: compact ? 6 : 18, y: compact ? 3 : 8)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("D20 Descent")
                .font(.system(size: compact ? 24 : 30, weight: .black, design: .serif))
                .foregroundStyle(.goldLight)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var restartButton: some View {
        Button {
            onMenu()
        } label: {
            Image(systemName: "line.3.horizontal")
                .font(compact ? .body.weight(.semibold) : .title3)
                .foregroundStyle(.parchment)
                .frame(width: compact ? 34 : 46, height: compact ? 34 : 46)
                .background(Color.blue.opacity(0.22), in: RoundedRectangle(cornerRadius: compact ? 6 : 8))
                .overlay(
                    RoundedRectangle(cornerRadius: compact ? 6 : 8)
                        .stroke(Color.gold.opacity(0.45), lineWidth: 1)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Menu")
    }

    private var hpContent: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("❤ \(engine.player.hp)/\(engine.player.maxHp)")
            ProgressView(value: Double(max(0, engine.player.hp)), total: Double(max(1, engine.player.maxHp)))
                .tint(.red)
        }
        .scaleEffect(engine.combatFlash == .playerHit ? 1.06 : 1.0)
        .animation(.easeOut(duration: 0.18), value: engine.combatFlash)
    }

    private var wideHeader: some View {
        HStack(spacing: 0) {
            titleBlock
                .frame(width: 230, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

            Divider()
                .background(Color.gold.opacity(0.35))

            HeaderStat(title: "HP") { hpContent }
            HeaderStat(title: "Floor") { Text("Floor \(engine.floorNumber)") }
            HeaderStat(title: "Gold / XP") { Text("🪙 \(engine.player.gold) / ★ \(engine.player.xp)") }
            HeaderStat(title: "Best") { Text("Floor \(bestShown)") }

            restartButton
                .padding(.trailing, 10)
        }
        .frame(height: 84)
    }

    private var compactHeader: some View {
        HStack(spacing: 4) {
            statChip(title: "HP", value: "❤ \(engine.player.hp)/\(engine.player.maxHp)", tight: true)
                .scaleEffect(engine.combatFlash == .playerHit ? 1.08 : 1.0)
                .animation(.easeOut(duration: 0.18), value: engine.combatFlash)
            statChip(title: "Floor", value: "\(engine.floorNumber)", tight: true)
            statChip(title: "Gold", value: "🪙 \(engine.player.gold)", tight: true)
            statChip(title: "Best", value: "\(bestShown)", tight: true)

            restartButton
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
    }

    private func statChip(title: String, value: String, tight: Bool = false) -> some View {
        VStack(spacing: tight ? 1 : 2) {
            Text(title.uppercased())
                .font(.system(size: tight ? 7 : 9, weight: .semibold))
                .tracking(tight ? 0.6 : 1)
                .foregroundStyle(.parchmentMuted)

            Text(value)
                .font(.system(size: tight ? 11 : 14, weight: .bold, design: .serif))
                .foregroundStyle(.parchmentLight)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, tight ? 3 : 6)
        .background(Color.black.opacity(0.30), in: RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.22), lineWidth: 1))
    }
}

struct HeaderStat<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(.parchmentMuted)

            content
                .font(.system(size: 17, weight: .bold, design: .serif))
                .foregroundStyle(.parchmentLight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
    }
}

struct MapPanel: View {
    @ObservedObject var engine: GameEngine
    let compact: Bool
    var maxMapSide: CGFloat? = nil
    var regularMapSide: CGFloat? = nil

    private var mapSide: CGFloat {
        compact ? (maxMapSide ?? 340) : (regularMapSide ?? 460)
    }

    var body: some View {
        VStack(spacing: 10) {
            if compact {
                DungeonGridView(engine: engine, side: mapSide)
            } else {
                DungeonGridView(engine: engine, side: mapSide)
                    .frame(maxWidth: .infinity)

                LegendStrip()

                Spacer(minLength: 0)
            }

            ControlsPanel(engine: engine, compact: compact)
        }
        .padding(10)
        .background(.panelGradient, in: RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.32), lineWidth: 2))
    }
}

struct LegendStrip: View {
    private let items: [(String, String)] = [
        ("🧙", "Player"),
        ("#", "Wall"),
        ("·", "Floor"),
        ("▪", "Visited"),
        ("+", "Door"),
        (">", "Stairs"),
        ("?", "Unseen")
    ]

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 5) {
                    Text(item.0)
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .frame(width: 22, height: 22)
                        .background(Color.black.opacity(0.35), in: Rectangle())
                        .overlay(Rectangle().stroke(Color.gold.opacity(0.32), lineWidth: 1))

                    Text(item.1)
                        .font(.system(size: 13, weight: .medium, design: .serif))
                        .foregroundStyle(.parchment)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.26), lineWidth: 1.5))
    }
}

struct LegendView: View {
    private let items: [(String, String)] = [
        ("🧙", "Player"),
        ("#", "Wall"),
        ("·", "Floor"),
        ("▪", "Visited"),
        ("+", "Door"),
        (">", "Stairs Down"),
        ("?", "Unseen")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 10) {
                    Text(item.0)
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .frame(width: 26, height: 26)
                        .background(Color.black.opacity(0.35), in: Rectangle())
                        .overlay(Rectangle().stroke(Color.gold.opacity(0.32), lineWidth: 1))

                    Text(item.1)
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundStyle(.parchment)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(13)
        .frame(minHeight: 320)
        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.26), lineWidth: 2))
    }
}

struct DungeonGridView: View {
    @ObservedObject var engine: GameEngine
    let side: CGFloat

    @State private var settledScale: CGFloat = 1
    @State private var settledOffset: CGSize = .zero
    @GestureState private var gestureScale: CGFloat = 1
    @GestureState private var gestureOffset: CGSize = .zero

    private let minimumScale: CGFloat = 0.65
    private let maximumScale: CGFloat = 4

    var body: some View {
        let cols = max(1, min(engine.width, engine.grid.first?.count ?? engine.width))
        let rows = max(1, min(engine.height, engine.grid.count))
        let cell = max(1, side / CGFloat(cols))

        let displayedScale = clampedScale(settledScale * gestureScale)
        let proposedOffset = CGSize(
            width: settledOffset.width + gestureOffset.width,
            height: settledOffset.height + gestureOffset.height
        )
        let displayedOffset = clampedOffset(proposedOffset, at: displayedScale)

        return ZStack(alignment: .topTrailing) {
            VStack(spacing: 0) {
                ForEach(Array(0..<rows), id: \.self) { y in
                    HStack(spacing: 0) {
                        ForEach(Array(0..<cols), id: \.self) { x in
                            let tile = engine.tileAt(x: x, y: y) ?? DungeonTile(type: .wall)
                            DungeonCellView(
                                tile: tile,
                                theme: engine.currentTheme,
                                stairsGuarded: engine.isBossFloor && !engine.floorBossDefeated && tile.type == .stairs,
                                isPlayer: engine.player.x == x && engine.player.y == y,
                                playerImageName: engine.player.frameImageName,
                                size: cell
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                engine.tap(x: x, y: y)
                            }
                        }
                    }
                }
            }
            .frame(width: cell * CGFloat(cols), height: cell * CGFloat(rows))
            .scaleEffect(displayedScale)
            .offset(displayedOffset)

            if hasCustomView {
                Button {
                    resetView(animated: true)
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.parchmentLight)
                        .frame(width: 30, height: 30)
                        .background(Color.black.opacity(0.78), in: Circle())
                        .overlay(Circle().stroke(Color.gold.opacity(0.65), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .padding(7)
                .accessibilityLabel("Reset map zoom")
                .accessibilityHint("Returns the dungeon floor to its original size and position")
            }
        }
        .frame(width: side, height: side)
        .contentShape(Rectangle())
        .simultaneousGesture(magnificationGesture)
        .simultaneousGesture(panGesture)
        .background(Color.black.opacity(0.60), in: RoundedRectangle(cornerRadius: 4))
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.30), lineWidth: 2))
        .frame(maxWidth: .infinity)
        .onChange(of: engine.floorNumber) { _ in
            resetView(animated: false)
        }
        .onChange(of: side) { _ in
            resetView(animated: false)
        }
    }

    private var hasCustomView: Bool {
        abs(settledScale - 1) > 0.01 ||
            abs(settledOffset.width) > 1 ||
            abs(settledOffset.height) > 1
    }

    private var magnificationGesture: some Gesture {
        MagnificationGesture()
            .updating($gestureScale) { value, state, _ in
                state = value
            }
            .onEnded { value in
                let newScale = clampedScale(settledScale * value)
                settledScale = newScale
                settledOffset = clampedOffset(settledOffset, at: newScale)
            }
    }

    private var panGesture: some Gesture {
        DragGesture(minimumDistance: 8, coordinateSpace: .local)
            .updating($gestureOffset) { value, state, _ in
                state = value.translation
            }
            .onEnded { value in
                let proposed = CGSize(
                    width: settledOffset.width + value.translation.width,
                    height: settledOffset.height + value.translation.height
                )
                settledOffset = clampedOffset(proposed, at: settledScale)
            }
    }

    private func clampedScale(_ scale: CGFloat) -> CGFloat {
        min(maximumScale, max(minimumScale, scale))
    }

    private func clampedOffset(_ offset: CGSize, at scale: CGFloat) -> CGSize {
        // Keep at least the map's original viewport covered while zoomed in.
        // When zoomed out, the smaller board remains centered.
        let overflow = max(0, side * (scale - 1) / 2)
        return CGSize(
            width: min(overflow, max(-overflow, offset.width)),
            height: min(overflow, max(-overflow, offset.height))
        )
    }

    private func resetView(animated: Bool) {
        let changes = {
            settledScale = 1
            settledOffset = .zero
        }

        if animated {
            withAnimation(.easeOut(duration: 0.2), changes)
        } else {
            changes()
        }
    }
}

struct DungeonCellView: View {
    let tile: DungeonTile
    let theme: DungeonTheme
    let stairsGuarded: Bool
    let isPlayer: Bool
    let playerImageName: String
    let size: CGFloat

    @State private var playerIsSettled = true

    private var palette: ThemePalette { theme.palette }
    private var seen: Bool { tile.visible || tile.explored }
    private var visited: Bool { tile.eventResolved }

    var body: some View {
        ZStack {
            background

            if isPlayer {
                Circle()
                    .fill(Color.goldLight.opacity(0.35))
                    .frame(width: size * 0.95, height: size * 0.95)
                    .blur(radius: size * 0.14)

                Image(playerImageName)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(width: size * 0.9, height: size * 0.9)
                    .scaleEffect(playerIsSettled ? 1 : 0.92)
                    .offset(y: playerIsSettled ? 0 : size * 0.10)
                    .shadow(color: .black.opacity(0.6), radius: 1, y: 1)
            } else if seen {
                symbol
            }

            if tile.visible && !visited && tile.type != .wall {
                Circle()
                    .fill(Color.gold.opacity(0.8))
                    .frame(width: size * 0.2, height: size * 0.2)
            }
        }
        .frame(width: size, height: size)
        .overlay(Rectangle().stroke(Color.white.opacity(0.06), lineWidth: 0.5))
        .opacity(tile.visible ? 1.0 : (tile.explored ? 0.72 : 1.0))
        .onChange(of: isPlayer) { nowPlayer in
            if nowPlayer {
                animatePlayerArrival()
            }
        }
    }

    private func animatePlayerArrival() {
        playerIsSettled = false
        DispatchQueue.main.async {
            withAnimation(.spring(response: 0.18, dampingFraction: 0.58)) {
                playerIsSettled = true
            }
        }
    }

    @ViewBuilder private var background: some View {
        if !seen {
            palette.fog
        } else {
            switch tile.type {
            case .wall:
                LinearGradient(
                    colors: [palette.wallTop, palette.wallBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .floor:
                floorBackground
            case .door:
                doorBackground
            case .stairs:
                stairsBackground
            }
        }
    }

    private var floorBackground: some View {
        let colors = visited ? palette.floorVisited : palette.floorFresh
        return LinearGradient(
            colors: [colors.0, colors.1],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var doorBackground: some View {
        let colors = visited ? palette.doorVisited : palette.doorFresh
        return LinearGradient(
            colors: [colors.0, colors.1],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var stairsBackground: some View {
        let colors: (Color, Color)
        if stairsGuarded {
            colors = palette.stairsGuarded
        } else {
            colors = visited ? palette.stairsVisited : palette.stairsFresh
        }
        return LinearGradient(
            colors: [colors.0, colors.1],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @ViewBuilder private var symbol: some View {
        switch tile.type {
        case .wall:
            Text("#")
                .font(.system(size: size * 0.42, weight: .bold, design: .monospaced))
                .foregroundStyle(.parchment.opacity(0.30))
        case .floor:
            Text(visited ? "▪" : "·")
                .font(.system(size: size * 0.4, weight: .bold, design: .monospaced))
                .foregroundStyle(
                    visited
                        ? palette.accent.opacity(0.75)
                        : .parchment.opacity(0.45)
                )
        case .door:
            Text("+")
                .font(.system(size: size * 0.5, weight: .bold, design: .monospaced))
                .foregroundStyle(.goldLight)
        case .stairs:
            Text(stairsGuarded ? "☠" : ">")
                .font(.system(size: size * 0.5, weight: .black, design: .monospaced))
                .foregroundStyle(stairsGuarded ? Color(red: 1.0, green: 0.45, blue: 0.33) : palette.accent)
        }
    }
}

struct ControlsPanel: View {
    @ObservedObject var engine: GameEngine
    let compact: Bool

    var body: some View {
        if compact {
            VStack(spacing: 10) {
                MovePad(engine: engine)
                DicePanel(engine: engine)
                LogPanel(engine: engine)
            }
        } else {
            HStack(alignment: .top, spacing: 10) {
                Group {
                    if engine.combat != nil {
                        CombatCommandPad(engine: engine)
                    } else {
                        MovePad(engine: engine, fill: true)
                    }
                }
                .frame(maxWidth: .infinity)

                DicePanel(engine: engine, fill: true)
                    .frame(width: 240)
            }
            .frame(height: 330)
        }
    }
}

/// The command area during an encounter (regular layout): mirrors the movepad's
/// footprint but issues combat actions instead of movement.
/// Compact combat: the left column replaces movement with the tactical actions;
/// potion and flee remain beside the dice to prevent accidental taps.
struct CombatOffensePad: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Text("Combat")
                    .panelTitle()
                Spacer(minLength: 0)
                Text("Focus \(engine.combatFocus)/\(GameEngine.maxCombatFocus)")
                    .font(.system(size: 11, weight: .bold, design: .serif))
                    .foregroundStyle(engine.canHeavyAttack ? .goldLight : .parchmentMuted)
            }

            Button("⚔ Attack") {
                engine.playerAttack()
            }
            .blueButton(compact: true)
            .frame(maxHeight: .infinity)
            .disabled(engine.combatInputLocked)

            Button("🛡 Guard") {
                engine.playerGuard()
            }
            .greenButton(compact: true)
            .frame(maxHeight: .infinity)
            .disabled(engine.combatInputLocked)

            Button("⚔⚔ Heavy") {
                engine.playerAttack(isHeavy: true)
            }
            .redButton(compact: true)
            .frame(maxHeight: .infinity)
            .disabled(!engine.canHeavyAttack)
        }
        .panelCard(compact: true)
        .frame(maxHeight: .infinity)
    }
}

/// The command area during an encounter (regular layout): mirrors the movepad's
/// footprint but issues combat actions instead of movement.
struct CombatCommandPad: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Combat")
                    .panelTitle()
                Spacer()
                Text("Focus \(engine.combatFocus)/\(GameEngine.maxCombatFocus)")
                    .font(.system(size: 12, weight: .bold, design: .serif))
                    .foregroundStyle(engine.canHeavyAttack ? .goldLight : .parchmentMuted)
            }

            Button("⚔ Attack") {
                engine.playerAttack()
            }
            .blueButton()
            .disabled(engine.combatInputLocked)

            Button("🛡 Guard & Focus") {
                engine.playerGuard()
            }
            .greenButton()
            .disabled(engine.combatInputLocked)

            Button("⚔⚔ Heavy Attack") {
                engine.playerAttack(isHeavy: true)
            }
            .redButton()
            .disabled(!engine.canHeavyAttack)

            Button("🧪 Potion (\(engine.player.potions))") {
                engine.drinkPotion()
            }
            .greenButton()
            .disabled(engine.combatInputLocked || engine.player.potions <= 0)

            Button("🥾 Flee") {
                engine.flee()
            }
            .goldButton()
            .disabled(engine.combatInputLocked)

            Text("Attack builds Focus. Guard protects one enemy turn. Heavy spends 2 Focus.")
                .font(.caption2)
                .foregroundStyle(.parchmentMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .panelCard()
    }
}

struct MovePad: View {
    @ObservedObject var engine: GameEngine
    var compact: Bool = false
    var fill: Bool = false

    private let rows: [[Direction?]] = [
        [.northwest, .north, .northeast],
        [.west, nil, .east],
        [.southwest, .south, .southeast]
    ]

    var body: some View {
        if fill {
            GeometryReader { proxy in
                let spacing: CGFloat = 7
                let pad: CGFloat = 8
                // Largest square that fits the shorter side; the 3x3 stays square.
                let available = min(proxy.size.width, proxy.size.height) - pad * 2
                let side = max(40, (available - spacing * 2) / 3)

                squareGrid(side: side, spacing: spacing)
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.24), lineWidth: 2))
            .frame(maxHeight: .infinity)
        } else {
            VStack(spacing: compact ? 6 : 8) {
                if !compact {
                    Text("Move").panelTitle()
                }

                flexGrid(spacing: compact ? 5 : 7)

                if !compact {
                    Text("Tip: tap a tile next to you to move there. Tap the stairs you stand on to descend.")
                        .font(.caption2)
                        .foregroundStyle(.parchmentMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .panelCard(compact: compact)
        }
    }

    // Centered 3x3 of fixed-size square buttons (fill mode).
    private func squareGrid(side: CGFloat, spacing: CGFloat) -> some View {
        Grid(horizontalSpacing: spacing, verticalSpacing: spacing) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(0..<3, id: \.self) { col in
                        cellButton(row: row, col: col)
                            .squareControlButton(side: side)
                            .disabled(!engine.canExplore)
                    }
                }
            }
        }
    }

    // Flexible full-width buttons (regular/iPad layout).
    private func flexGrid(spacing: CGFloat) -> some View {
        Grid(horizontalSpacing: spacing, verticalSpacing: spacing) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(0..<3, id: \.self) { col in
                        cellButton(row: row, col: col)
                            .controlButton(compact: compact)
                            .disabled(!engine.canExplore)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cellButton(row: Int, col: Int) -> some View {
        if let direction = rows[row][col] {
            Button(direction.arrow) {
                engine.attemptMove(direction)
            }
        } else {
            Button("Wait") {
                engine.waitTurn()
            }
        }
    }
}

struct DicePanel: View {
    @ObservedObject var engine: GameEngine
    var compact: Bool = false
    var fill: Bool = false
    @State private var confirmNewGame = false

    var body: some View {
        VStack(spacing: compact ? 8 : 10) {
            HStack(spacing: compact ? 6 : 10) {
                DieView(
                    title: "D20",
                    value: engine.eventDieText,
                    blue: false,
                    compact: compact,
                    rollToken: engine.diceRollToken
                )
                DieView(
                    title: "Mag",
                    value: engine.magnitudeDieText,
                    blue: true,
                    compact: compact,
                    rollToken: engine.diceRollToken
                )
            }

            if !compact {
                Text(engine.diceText)
                    .font(.caption)
                    .foregroundStyle(.parchmentMuted)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 38)
            } else if !engine.diceText.isEmpty {
                Text(engine.diceText)
                    .font(.caption2)
                    .foregroundStyle(.parchmentMuted)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }

            if let enemy = engine.combat {
                VStack(spacing: 3) {
                    Text(enemy.name)
                        .font(.system(size: compact ? 13 : 15, weight: .bold, design: .serif))
                        .foregroundStyle(.goldLight)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    ProgressView(value: Double(max(0, enemy.hp)), total: Double(max(1, enemy.maxHp)))
                        .tint(.red)

                    Text("Foe HP \(max(0, enemy.hp))/\(enemy.maxHp)")
                        .font(.caption2)
                        .foregroundStyle(.parchmentMuted)

                    Text("Focus \(engine.combatFocus)/\(GameEngine.maxCombatFocus) · Heavy \(engine.canHeavyAttack ? "READY" : "charging")")
                        .font(.system(size: compact ? 10 : 11, weight: .bold, design: .serif))
                        .foregroundStyle(engine.canHeavyAttack ? .goldLight : .parchmentMuted)

                    if let intent = engine.bossIntentText {
                        Text(intent)
                            .font(.system(size: compact ? 9 : 10, weight: engine.bossIntentIsImminent ? .bold : .medium, design: .serif))
                            .foregroundStyle(engine.bossIntentIsImminent ? Color(red: 1.0, green: 0.48, blue: 0.32) : .parchmentMuted)
                            .multilineTextAlignment(.center)
                            .lineLimit(compact ? 2 : 3)
                            .minimumScaleFactor(0.75)
                    }
                }
                .padding(.horizontal, 4)
            }

            if fill {
                Spacer(minLength: 4)
            }

            VStack(spacing: compact ? 6 : 8) {
                Button("Potion (\(engine.player.potions))") {
                    engine.drinkPotion()
                }
                .greenButton(compact: compact)
                .disabled(engine.gameOver || engine.combatInputLocked || engine.player.potions <= 0 || engine.pendingLoot != nil)

                if engine.combat != nil {
                    Button("🥾 Flee") {
                        engine.flee()
                    }
                    .goldButton(compact: compact)
                    .disabled(engine.combatInputLocked || engine.pendingLoot != nil)
                } else {
                    Button("Descend") {
                        engine.descend()
                    }
                    .controlButton(compact: compact)
                    .disabled(!engine.canExplore || !engine.playerStandingOnStairs)
                }

                if !compact {
                    Button("New Game") {
                        confirmNewGame = true
                    }
                    .controlButton()
                }
            }
        }
        .panelCard(compact: compact)
        .frame(maxHeight: fill ? .infinity : nil)
        .alert("Abandon this expedition?", isPresented: $confirmNewGame) {
            Button("Keep Going", role: .cancel) {}
            Button("Start New Run", role: .destructive) {
                engine.newGame()
            }
        } message: {
            Text("Your progress on seed \(engine.seedCode) will be lost.")
        }
    }
}

struct DieView: View {
    let title: String
    let value: String
    let blue: Bool
    var compact: Bool = false
    var rollToken: Int = 0

    @State private var displayValue = "—"
    @State private var borderFlash: Color = .white.opacity(0.22)
    @State private var bounce = false
    @State private var tumbleTask: Task<Void, Never>?

    var body: some View {
        VStack(spacing: compact ? 2 : 4) {
            Text(title)
                .font(.system(size: compact ? 11 : 14, weight: .bold, design: .serif))
                .foregroundStyle(.goldLight)

            Text(displayValue)
                .font(.system(size: compact ? 22 : 30, weight: .black, design: .serif))
                .foregroundStyle(.white)
                .frame(width: compact ? 56 : 74, height: compact ? 56 : 74)
                .background(
                    RadialGradient(
                        colors: blue
                        ? [Color(red: 0.65, green: 0.82, blue: 1.0), Color(red: 0.13, green: 0.33, blue: 0.70), Color(red: 0.04, green: 0.10, blue: 0.22)]
                        : [Color(red: 0.82, green: 0.74, blue: 1.0), Color(red: 0.38, green: 0.18, blue: 0.65), Color(red: 0.10, green: 0.05, blue: 0.20)],
                        center: .topLeading,
                        startRadius: 4,
                        endRadius: compact ? 56 : 74
                    ),
                    in: RoundedRectangle(cornerRadius: compact ? 12 : 16)
                )
                .overlay(RoundedRectangle(cornerRadius: compact ? 12 : 16).stroke(borderFlash, lineWidth: 2))
                .shadow(color: (blue ? Color.blue : Color.purple).opacity(0.45), radius: compact ? 4 : 8)
                .scaleEffect(bounce ? 1.08 : 1.0)
        }
        .onAppear {
            displayValue = value
        }
        .onChange(of: rollToken) { _ in
            tumble(to: value)
        }
        .onDisappear {
            tumbleTask?.cancel()
            tumbleTask = nil
        }
    }

    private func tumble(to final: String) {
        tumbleTask?.cancel()

        guard Int(final) != nil || final == "☠" else {
            displayValue = final
            bounce = false
            borderFlash = Color.white.opacity(0.22)
            return
        }

        bounce = true
        borderFlash = Color.goldLight.opacity(0.85)

        tumbleTask = Task { @MainActor in
            for _ in 0..<6 {
                guard !Task.isCancelled else { return }
                if Int(final) != nil {
                    displayValue = "\(Int.random(in: 1...20))"
                }
                do {
                    try await Task.sleep(nanoseconds: 35_000_000)
                } catch {
                    return
                }
            }

            guard !Task.isCancelled else { return }
            displayValue = final

            if let n = Int(final) {
                if n == 20 {
                    borderFlash = Color(red: 1.0, green: 0.86, blue: 0.35)
                } else if n == 1 {
                    borderFlash = Color(red: 1.0, green: 0.35, blue: 0.3)
                } else {
                    borderFlash = Color.white.opacity(0.22)
                }
            } else {
                borderFlash = Color.white.opacity(0.22)
            }

            withAnimation(.spring(response: 0.28, dampingFraction: 0.55)) {
                bounce = false
            }

            do {
                try await Task.sleep(nanoseconds: 450_000_000)
            } catch {
                return
            }

            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                borderFlash = Color.white.opacity(0.22)
            }
        }
    }
}

struct LogPanel: View {
    @ObservedObject var engine: GameEngine
    var flex: Bool = false
    var inline: Bool = false

    var body: some View {
        VStack(spacing: 8) {
            Text("Adventure Log")
                .panelTitle()

            if inline {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(engine.logEntries.suffix(14)) { entry in
                        Text(entry.text)
                            .font(.system(size: 15, weight: .regular, design: .serif))
                            .foregroundStyle(color(for: entry.kind))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 3))
            } else {
                ScrollViewReader { reader in
                    ScrollView {
                        VStack(alignment: .leading, spacing: flex ? 6 : 8) {
                            ForEach(engine.logEntries) { entry in
                                Text(entry.text)
                                    .font(.system(size: flex ? 14 : 15, weight: .regular, design: .serif))
                                    .foregroundStyle(color(for: entry.kind))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .id(entry.id)
                            }
                        }
                        .padding(flex ? 8 : 10)
                    }
                    .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 3))
                    // Keyed on the newest entry, not the count: the log is capped
                    // at 120 entries, so the count stops changing once it is full.
                    .onChange(of: engine.logEntries.last?.id) { _ in
                        if let id = engine.logEntries.last?.id {
                            withAnimation(.easeOut(duration: 0.2)) {
                                reader.scrollTo(id, anchor: .bottom)
                            }
                        }
                    }
                }
            }
        }
        .panelCard(compact: flex)
        .frame(maxHeight: flex ? .infinity : nil)
        .frame(height: (flex || inline) ? nil : 225)
    }

    private func color(for kind: LogEntry.Kind) -> Color {
        switch kind {
        case .normal:
            return .parchment
        case .good:
            return Color(red: 0.86, green: 0.82, blue: 0.36)
        case .bad:
            return Color(red: 1.0, green: 0.40, blue: 0.36)
        case .roll:
            return .parchmentLight
        case .system:
            return Color(red: 0.62, green: 0.73, blue: 1.0)
        }
    }
}

struct SidebarView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack(spacing: 10) {
            if let enemy = engine.combat {
                CombatPanel(engine: engine, enemy: enemy, showActions: false)
            }

            HeroPanel(engine: engine)

            LogPanel(engine: engine)

            SeedPanel(engine: engine)

            EnemyCompendium()
        }
    }
}

struct HeroPanel: View {
    @ObservedObject var engine: GameEngine
    var compact: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            Text("Hero")
                .font(.system(size: compact ? 22 : 32, weight: .black, design: .serif))
                .foregroundStyle(.goldLight)
                .frame(maxWidth: .infinity)
                .padding(.vertical, compact ? 10 : 14)
                .background(Color.black.opacity(0.18))

            VStack(spacing: compact ? 8 : 12) {
                if !compact {
                    Image(engine.player.facing.frameName(0))
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(width: 150, height: 150)
                        .background(Color.black.opacity(0.20), in: RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.36), lineWidth: 1))
                        .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
                } else {
                    HStack(spacing: 12) {
                        Image(engine.player.facing.frameName(0))
                            .resizable()
                            .interpolation(.none)
                            .scaledToFit()
                            .frame(width: 72, height: 72)
                            .background(Color.black.opacity(0.20), in: RoundedRectangle(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.36), lineWidth: 1))

                        VStack(alignment: .leading, spacing: 4) {
                            HeroStatRow("Level", "\(engine.player.level)", compact: true)
                            HeroStatRow("ATK", "+\(engine.player.totalAttack)", compact: true)
                            HeroStatRow("DEF", "\(engine.player.totalDefense)", compact: true)
                            HeroStatRow("Potions", "\(engine.player.potions)", compact: true)
                        }
                    }
                }

                if !compact {
                    Divider().background(Color.gold.opacity(0.28))

                    VStack(spacing: 8) {
                        HeroStatRow("Level", "\(engine.player.level)")
                        HeroStatRow("Attack", "+\(engine.player.totalAttack)")
                        HeroStatRow("Defense", "\(engine.player.totalDefense)")
                        HeroStatRow("Damage", engine.player.damageText)
                        HeroStatRow("Armor DR", "\(engine.player.armor.reduction)")
                        HeroStatRow("Potions", "\(engine.player.potions)")
                    }
                }

                Divider().background(Color.gold.opacity(0.28))

                VStack(alignment: .leading, spacing: compact ? 6 : 8) {
                    Text("Equipped")
                        .font(.system(size: compact ? 16 : 20, weight: .bold, design: .serif))
                        .foregroundStyle(.goldLight)

                    EquipmentRow(
                        icon: "🗡️",
                        name: engine.player.weapon.name,
                        detail: "+\(engine.player.weapon.hit) hit · d\(engine.player.weapon.dice)+\(engine.player.weapon.damage)",
                        compact: compact
                    )

                    EquipmentRow(
                        icon: "🛡️",
                        name: engine.player.armor.name,
                        detail: "+\(engine.player.armor.defense) def · DR \(engine.player.armor.reduction)",
                        compact: compact
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider().background(Color.gold.opacity(0.28))

                CampPanel(engine: engine, compact: compact)
            }
            .padding(compact ? 12 : 16)
        }
        .background(.panelGradient, in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.32), lineWidth: 2))
    }
}

/// Mid-run gold sink: a shrouded peddler who follows the hero down.
struct CampPanel: View {
    @ObservedObject var engine: GameEngine
    var compact: Bool = false

    private var locked: Bool {
        engine.combat != nil || engine.gameOver || engine.victory || engine.guardianRewardPending || engine.pendingLoot != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 8) {
            HStack {
                Text("Peddler's Camp")
                    .font(.system(size: compact ? 16 : 20, weight: .bold, design: .serif))
                    .foregroundStyle(.goldLight)

                Spacer()

                Text("Your gold: 🪙 \(engine.player.gold)")
                    .font(.system(size: compact ? 14 : 16, weight: .bold, design: .serif))
                    .foregroundStyle(.parchmentLight)
            }

            campRow(
                icon: "🧪",
                name: "Buy potion",
                cost: engine.campPotionCost,
                disabled: locked || engine.player.gold < engine.campPotionCost
            ) {
                engine.campBuyPotion()
            }

            campRow(
                icon: "🔥",
                name: "Rest and heal",
                cost: engine.campHealCost,
                disabled: locked || engine.player.gold < engine.campHealCost || engine.player.hp >= engine.player.maxHp
            ) {
                engine.campBuyHealing()
            }

            campRow(
                icon: "💗",
                name: "Heartstone (+4 max HP)",
                cost: engine.campHeartstoneCost,
                disabled: locked || engine.player.gold < engine.campHeartstoneCost
            ) {
                engine.campBuyHeartstone()
            }

            campRow(
                icon: "🗡️",
                name: "Whetstone (+1 attack)",
                cost: engine.campWhetstoneCost,
                disabled: locked || engine.player.gold < engine.campWhetstoneCost
            ) {
                engine.campBuyWhetstone()
            }

            campRow(
                icon: "⬡",
                name: "Offer tribute (+1 shard)",
                cost: engine.campTributeCost,
                disabled: locked || engine.player.gold < engine.campTributeCost
            ) {
                engine.campBuyTribute()
            }

            Text(locked ? "The peddler hides while danger is near." : "Heartstones and whetstones cost more each time. Spare gold becomes lasting legacy shards.")
                .font(.caption2)
                .foregroundStyle(.parchmentMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func campRow(icon: String, name: String, cost: Int, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: compact ? 8 : 10) {
                Text(icon)
                    .font(compact ? .body : .title3)

                Text(name)
                    .font(.system(size: compact ? 13 : 15, weight: .semibold, design: .serif))
                    .foregroundStyle(.parchmentLight)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text("🪙 \(cost)")
                    .font(.system(size: compact ? 13 : 14, weight: .bold, design: .serif))
                    .foregroundStyle(disabled ? .parchmentMuted : .goldLight)

                Spacer(minLength: 0)
            }
            .padding(compact ? 6 : 8)
            .background(Color.blue.opacity(disabled ? 0.06 : 0.18), in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(disabled ? 0.12 : 0.3), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

struct HeroStatRow: View {
    let name: String
    let value: String
    var compact: Bool = false

    init(_ name: String, _ value: String, compact: Bool = false) {
        self.name = name
        self.value = value
        self.compact = compact
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(name)
                .frame(width: compact ? 92 : 118, alignment: .leading)
            Text(value)
                .bold()
            Spacer(minLength: 0)
        }
        .font(.system(size: compact ? 14 : 18, weight: .semibold, design: .serif))
        .foregroundStyle(.parchmentLight)
    }
}

struct EquipmentRow: View {
    let icon: String
    let name: String
    let detail: String
    var compact: Bool = false

    var body: some View {
        HStack(spacing: compact ? 8 : 10) {
            Text(icon)
                .font(compact ? .body : .title2)
                .frame(width: compact ? 32 : 40, height: compact ? 32 : 40)
                .background(Color.blue.opacity(0.18), in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.25), lineWidth: 1))

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: compact ? 13 : 15, weight: .bold, design: .serif))
                    .foregroundStyle(.parchmentLight)
                    .lineLimit(1)

                Text(detail)
                    .font(compact ? .caption2 : .caption)
                    .foregroundStyle(Color(red: 0.61, green: 0.85, blue: 0.45))
            }
        }
        .padding(compact ? 4 : 6)
        .background(Color.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
}

struct CombatPanel: View {
    @ObservedObject var engine: GameEngine
    let enemy: Enemy
    var compact: Bool = false
    var showActions: Bool = true

    private var hitFlash: Bool {
        engine.combatFlash == .enemyHit || engine.combatFlash == .crit
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(enemy.tier == "boss" ? "Boss Encounter!" : "Encounter!")
                .font(.system(size: compact ? 20 : 24, weight: .black, design: .serif))
                .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.33))
                .frame(maxWidth: .infinity)
                .padding(.vertical, compact ? 8 : 10)
                .background(
                    LinearGradient(
                        colors: [
                            Color(red: 0.45, green: 0.08, blue: 0.03),
                            Color(red: 0.18, green: 0.03, blue: 0.02)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            enemyPortrait
                .frame(height: compact ? 96 : 245)
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .padding(compact ? 8 : 10)
                .overlay {
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(
                            engine.combatFlash == .crit
                                ? Color.goldLight
                                : (hitFlash ? Color.red.opacity(0.85) : Color.clear),
                            lineWidth: engine.combatFlash == .crit ? 3 : 2
                        )
                        .padding(compact ? 8 : 10)
                        .animation(.easeOut(duration: 0.15), value: engine.combatFlash)
                }
                .scaleEffect(hitFlash ? 0.98 : 1.0)
                .animation(.easeOut(duration: 0.15), value: engine.combatFlash)

            if compact {
                HStack(spacing: 8) {
                    Text(enemy.name)
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundStyle(.goldLight)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Spacer(minLength: 4)

                    Text("HP \(max(0, enemy.hp))/\(enemy.maxHp) · Lv \(enemy.level) · Def \(enemy.defense)")
                        .font(.system(size: 13, weight: .regular, design: .serif))
                        .foregroundStyle(.parchment)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 12)
                .padding(.top, 2)
            } else {
                Text(enemy.name)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(.goldLight)

                Text("HP \(max(0, enemy.hp))/\(enemy.maxHp) · Lv \(enemy.level) · Def \(enemy.defense)")
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundStyle(.parchment)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10)
                    .padding(.top, 4)
            }

            VStack(spacing: 4) {
                Text("Focus \(engine.combatFocus)/\(GameEngine.maxCombatFocus) · Heavy \(engine.canHeavyAttack ? "READY" : "charging")")
                    .font(.system(size: compact ? 11 : 13, weight: .bold, design: .serif))
                    .foregroundStyle(engine.canHeavyAttack ? .goldLight : .parchmentMuted)

                if let intent = engine.bossIntentText {
                    Text(intent)
                        .font(.system(size: compact ? 10 : 12, weight: engine.bossIntentIsImminent ? .bold : .medium, design: .serif))
                        .foregroundStyle(engine.bossIntentIsImminent ? Color(red: 1.0, green: 0.48, blue: 0.32) : .parchmentMuted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 6)

            if showActions {
                if compact {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            Button("⚔ Attack") {
                                engine.playerAttack()
                            }
                            .blueButton(compact: true)
                            .disabled(engine.combatInputLocked)

                            Button("🛡 Guard") {
                                engine.playerGuard()
                            }
                            .greenButton(compact: true)
                            .disabled(engine.combatInputLocked)
                        }

                        HStack(spacing: 6) {
                            Button("⚔⚔ Heavy") {
                                engine.playerAttack(isHeavy: true)
                            }
                            .redButton(compact: true)
                            .disabled(!engine.canHeavyAttack)
                        }

                        HStack(spacing: 6) {
                            Button("🧪 Potion (\(engine.player.potions))") {
                                engine.drinkPotion()
                            }
                            .greenButton(compact: true)
                            .disabled(engine.combatInputLocked || engine.player.potions <= 0)

                            Button("🥾 Flee") {
                                engine.flee()
                            }
                            .goldButton(compact: true)
                            .disabled(engine.combatInputLocked)
                        }
                    }
                    .padding(8)
                } else {
                    VStack(spacing: 7) {
                        Button("⚔ Attack") {
                            engine.playerAttack()
                        }
                        .blueButton()
                        .disabled(engine.combatInputLocked)

                        Button("🛡 Guard & Focus") {
                            engine.playerGuard()
                        }
                        .greenButton()
                        .disabled(engine.combatInputLocked)

                        Button("⚔⚔ Heavy") {
                            engine.playerAttack(isHeavy: true)
                        }
                        .redButton()
                        .disabled(!engine.canHeavyAttack)

                        Button("🧪 Potion (\(engine.player.potions))") {
                            engine.drinkPotion()
                        }
                        .greenButton()
                        .disabled(engine.combatInputLocked || engine.player.potions <= 0)

                        Button("🥾 Flee") {
                            engine.flee()
                        }
                        .goldButton()
                        .disabled(engine.combatInputLocked)
                    }
                    .padding(10)
                }
            } else {
                Color.clear.frame(height: compact ? 8 : 10)
            }
        }
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.04, blue: 0.03),
                    Color.black.opacity(0.95)
                ],
                startPoint: .top,
                endPoint: .bottom
            ),
            in: RoundedRectangle(cornerRadius: 4)
        )
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.red.opacity(0.38), lineWidth: 2))
    }

    @ViewBuilder private var enemyPortrait: some View {
        Image(enemy.portraitAssetName)
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .brightness(hitFlash ? 0.12 : 0)
    }
}

struct EnemyCompendium: View {
    var compact: Bool = false

    private struct Foe: Identifiable {
        let id = UUID()
        let asset: String
        let name: String
        let flavor: String
    }

    private let items: [Foe] = [
        Foe(asset: "enemy_goblin", name: "Goblin",
            flavor: "Wiry scavengers that infest the upper halls, quick to swarm anything smaller or slower than themselves. Alone they are little threat; in numbers they have undone many a careless delver."),
        Foe(asset: "enemy_skeleton", name: "Skeleton",
            flavor: "The restless dead, bound to patrol corridors they walked in life. They feel neither pain nor fear, and a felled skeleton is never quite a promise. Deeper wards raise them stronger, wrapped in rusted mail."),
        Foe(asset: "enemy_rat", name: "Rat",
            flavor: "Not the vermin of the surface — these are bloated, plague-slick things the size of hounds. They nest in the damp and strike from the dark, and their bite festers. Where one appears, a warren is rarely far."),
        Foe(asset: "enemy_ghoul", name: "Ghoul",
            flavor: "Corpse-eaters that haunt the burial deeps, all hunger and grasping claws. They move in fits and lunges, faster than their shambling gait suggests. The stench announces them before the eyes ever will."),
        Foe(asset: "enemy_ogre", name: "Ogre",
            flavor: "Slab-muscled brutes that treat intruders as an inconvenience to be flattened. Slow to close, but a single blow can end a run outright. Best met with distance, patience, or a very good reason to flee."),
        Foe(asset: "enemy_spider", name: "Spider",
            flavor: "Cellar-spinners grown monstrous in the lightless deep, patient in their webs. Their venom slows the blood and clouds the mind. You will hear the dry tick of their legs long before you find them."),
        Foe(asset: "enemy_cultist", name: "Cultist",
            flavor: "Devotees of the things that sleep at the bottom of the descent, wrapped in stained robes and stranger convictions. They fight with no regard for their own flesh. What they whisper is best left unheard."),
        Foe(asset: "enemy_imp", name: "Imp",
            flavor: "Small, spiteful sparks of the lower dark, and far too clever by half. They dart and cackle and burn, delighting in a delver's frustration. Killing one feels less like victory than like swatting a wasp."),
        Foe(asset: "enemy_bandit", name: "Bandit",
            flavor: "The living who came seeking gold and stayed to take it from others. Desperate, well-armed, and unbothered by mercy. Some were adventurers once, before the dungeon hollowed them out."),
        Foe(asset: "enemy_wraith", name: "Wraith",
            flavor: "Grief given a shape and a grudge, drifting through the deep places where the light has failed. They pass through stone as easily as air. Steel bites them poorly; resolve serves a little better."),
        Foe(asset: "enemy_drake", name: "Drake",
            flavor: "Lesser cousins of true dragons, and no less proud for it. They hoard whatever glitters and guard it with tooth, claw, and a gullet full of fire. To face one is to wager everything on a single roll.")
    ]

    @State private var selected: Int?
    @State private var popupFoe: Foe?

    var body: some View {
        VStack(spacing: 0) {
            Text("Enemy Compendium")
                .font(.system(size: compact ? 16 : 20, weight: .bold, design: .serif))
                .foregroundStyle(.goldLight)
                .padding(.vertical, compact ? 8 : 10)
                .frame(maxWidth: .infinity)
                .background(Color.black.opacity(0.18))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: compact ? 6 : 8), count: 4), spacing: compact ? 6 : 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    let isSelected = compact ? (popupFoe?.id == item.id) : (selected == index)

                    Button {
                        if compact {
                            popupFoe = (popupFoe?.id == item.id) ? nil : item
                        } else {
                            selected = (selected == index) ? nil : index
                        }
                    } label: {
                        VStack(spacing: compact ? 2 : 4) {
                            Image(item.asset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: compact ? 36 : 48, height: compact ? 36 : 48)
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.gold.opacity(isSelected ? 0.85 : 0.28), lineWidth: isSelected ? 2 : 1))

                            Text(item.name)
                                .font(.caption2)
                                .foregroundStyle(isSelected ? .goldLight : .parchment)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .padding(compact ? 4 : 6)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(isSelected ? 0.08 : 0.025), in: RoundedRectangle(cornerRadius: 4))
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(isSelected ? 0.5 : 0.22), lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(compact ? 8 : 10)

            if !compact, let sel = selected {
                flavorCard(items[sel])
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
            } else {
                Text("Tap a foe to read its lore. Every enemy grows deadlier with depth and may bear cruel modifiers.")
                    .font(.caption2)
                    .foregroundStyle(.parchmentMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, compact ? 10 : 12)
                    .padding(.bottom, compact ? 8 : 10)
            }
        }
        .background(.panelGradient, in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.32), lineWidth: 2))
        .sheet(item: $popupFoe) { foe in
            foePopup(foe)
        }
    }

    private func foePopup(_ foe: Foe) -> some View {
        ZStack {
            Color(red: 0.07, green: 0.06, blue: 0.05)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    Image(foe.asset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 132, height: 132)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gold.opacity(0.5), lineWidth: 2))
                        .padding(.top, 28)

                    Text(foe.name)
                        .font(.system(size: 26, weight: .black, design: .serif))
                        .foregroundStyle(.goldLight)

                    Text(foe.flavor)
                        .font(.system(size: 16, design: .serif))
                        .foregroundStyle(.parchment)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Every enemy grows deadlier with depth and may bear cruel modifiers.")
                        .font(.caption)
                        .foregroundStyle(.parchmentMuted)
                        .multilineTextAlignment(.center)

                    Button("Close") {
                        popupFoe = nil
                    }
                    .goldButton()
                }
                .padding(24)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }

    private func flavorCard(_ foe: Foe) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(foe.asset)
                .resizable()
                .scaledToFill()
                .frame(width: compact ? 56 : 68, height: compact ? 56 : 68)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.45), lineWidth: 1))

            VStack(alignment: .leading, spacing: 4) {
                Text(foe.name)
                    .font(.system(size: compact ? 15 : 17, weight: .bold, design: .serif))
                    .foregroundStyle(.goldLight)

                Text(foe.flavor)
                    .font(.system(size: compact ? 12 : 13, design: .serif))
                    .foregroundStyle(.parchment)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.3), lineWidth: 1))
    }
}

struct SeedPanel: View {
    @ObservedObject var engine: GameEngine
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Seed")
                .font(.system(size: 18, weight: .bold, design: .serif))
                .foregroundStyle(.goldLight)

            HStack(spacing: 10) {
                Text(engine.seedCode)
                    .font(.system(size: 22, weight: .black, design: .monospaced))
                    .foregroundStyle(.parchmentLight)
                    .textSelection(.enabled)

                Spacer(minLength: 0)

                Button {
                    #if canImport(UIKit)
                    UIPasteboard.general.string = engine.seedCode
                    #endif
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        copied = false
                    }
                } label: {
                    Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.parchmentLight)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.blue.opacity(0.3), in: RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.4), lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Text("Share this code from the title screen's Enter Seed to explore the same dungeon layout. Your dice rolls stay your own.")
                .font(.caption2)
                .foregroundStyle(.parchmentMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.28), lineWidth: 1))
    }
}

struct RulesPanel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Rules")
                .font(.system(size: 18, weight: .bold, design: .serif))
                .foregroundStyle(.goldLight)

            Text("Pinch the dungeon map to zoom in or out, then drag to pan. The reset button returns the floor to its fitted view.")
            Text("Each newly explored square rolls two dice. The event die (left) decides what you find; the magnitude die (right) decides how much.")
            Text("A higher magnitude means richer treasure, fiercer foes, and harsher traps — an 18+ can spawn an elite. A low roll softens the outcome.")
            Text("In combat only your attack roll matters, so the magnitude die rests, shown as a dash (—).")
            Text("Weapons use hit and damage stats. Armor adds defense and damage reduction. When you find gear, compare it and choose Equip or Sell.")
            Text("A successful Attack builds Focus. Heavy Attack spends 2 Focus, is harder to land, hits much harder, and crits on 19–20.")
            Text("Guard builds 1 Focus, adds 4 defense, and halves damage for one enemy turn.")
            Text("Every fifth floor a guardian seals the stairs — discovering those stairs wakes the boss. Its signature move is telegraphed and arrives every third turn—Guard at the right moment. Defeating it grants a choice of three run rewards.")
            Text("Slay Charon on floor 30 to conquer the descent.")
            Text("The Peddler's Camp (Hero tab) turns gold into healing, supplies, run upgrades, or lasting legacy shards.")
            Text("Death is not the end: runs earn legacy shards. Spend them on permanent boons from the title Legacy Shop or at run's end.")
        }
        .font(.caption)
        .foregroundStyle(.parchmentMuted)
        .padding(10)
        .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white.opacity(0.07), lineWidth: 1))
    }
}

/// A short post-boss draft. It gives every five-floor chapter a payoff and
/// lets the player patch the weakness that the guardian exposed.
struct GuardianRewardView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        ZStack {
            Color.black.opacity(0.82)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    Text("Guardian's Spoils")
                        .font(.system(size: 28, weight: .black, design: .serif))
                        .foregroundStyle(.goldLight)
                        .multilineTextAlignment(.center)

                    Text("Choose one reward. It lasts for the rest of this descent.")
                        .font(.system(size: 14, design: .serif))
                        .foregroundStyle(.parchmentMuted)
                        .multilineTextAlignment(.center)

                    Text("❤ \(engine.player.hp)/\(engine.player.maxHp)   ·   ⚔ +\(engine.player.totalAttack)   ·   🧪 \(engine.player.potions)   ·   🪙 \(engine.player.gold)")
                        .font(.system(size: 14, weight: .bold, design: .serif))
                        .foregroundStyle(.parchmentLight)
                        .padding(.vertical, 4)

                    ForEach(GuardianReward.allCases) { reward in
                        Button {
                            engine.chooseGuardianReward(reward)
                        } label: {
                            HStack(spacing: 12) {
                                Text(reward.icon)
                                    .font(.system(size: 28))
                                    .frame(width: 42)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(reward.title)
                                        .font(.system(size: 17, weight: .bold, design: .serif))
                                        .foregroundStyle(.goldLight)

                                    Text(reward.effectText)
                                        .font(.system(size: 13, weight: .medium, design: .serif))
                                        .foregroundStyle(.parchment)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Spacer(minLength: 4)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.gold.opacity(0.8))
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.blue.opacity(0.16), in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gold.opacity(0.32), lineWidth: 1))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
                .frame(maxWidth: 410)
                .background(.panelGradient, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gold.opacity(0.45), lineWidth: 2))
                .shadow(color: .black.opacity(0.65), radius: 24, y: 10)
                .padding(16)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct GameOverView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        RunEndOverlay(
            engine: engine,
            title: "You Have Fallen",
            titleColor: Color(red: 1.0, green: 0.45, blue: 0.33),
            subtitle: "The dungeon keeps your name.",
            primaryButtonLabel: "Descend Anew",
            primaryAction: { engine.newGame() },
            secondaryButtonLabel: nil,
            secondaryAction: nil
        )
    }
}

struct VictoryView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        RunEndOverlay(
            engine: engine,
            title: "The Descent Is Conquered",
            titleColor: .goldLight,
            subtitle: "\(engine.currentTheme.bossName) lies defeated. Few have seen the bottom and lived.",
            primaryButtonLabel: "Descend Forever",
            primaryAction: { engine.continueAfterVictory() },
            secondaryButtonLabel: "New Legend",
            secondaryAction: { engine.newGame() }
        )
    }
}

/// Shared end-of-run overlay: stats, legacy shard total, boon shop, actions.
struct RunEndOverlay: View {
    @ObservedObject var engine: GameEngine
    let title: String
    let titleColor: Color
    let subtitle: String
    let primaryButtonLabel: String
    let primaryAction: () -> Void
    let secondaryButtonLabel: String?
    let secondaryAction: (() -> Void)?

    var body: some View {
        ZStack {
            Color.black.opacity(0.78)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    Text(title)
                        .font(.system(size: 28, weight: .black, design: .serif))
                        .foregroundStyle(titleColor)
                        .multilineTextAlignment(.center)

                    Text(subtitle)
                        .font(.system(size: 14, design: .serif))
                        .foregroundStyle(.parchmentMuted)
                        .multilineTextAlignment(.center)

                    VStack(spacing: 8) {
                        resultRow("Depth reached", "Floor \(engine.floorNumber)")
                        resultRow("Level", "\(engine.player.level)")
                        resultRow("Bosses slain", "\(engine.player.bossesSlain)")
                        resultRow("Gold", "🪙 \(engine.player.gold)")
                        resultRow("Best depth", "Floor \(max(1, engine.bestDepth))")
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gold.opacity(0.3), lineWidth: 1))

                    LegacyPanel(engine: engine)

                    Button(primaryButtonLabel) {
                        primaryAction()
                    }
                    .goldButton()

                    if let secondaryLabel = secondaryButtonLabel, let secondary = secondaryAction {
                        Button(secondaryLabel) {
                            secondary()
                        }
                        .controlButton()
                    }
                }
                .padding(20)
                .frame(maxWidth: 400)
                .background(.panelGradient, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gold.opacity(0.4), lineWidth: 2))
                .shadow(color: .black.opacity(0.6), radius: 24, y: 10)
                .padding(16)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func resultRow(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name)
                .foregroundStyle(.parchmentMuted)
            Spacer()
            Text(value)
                .bold()
                .foregroundStyle(.parchmentLight)
        }
        .font(.system(size: 15, weight: .semibold, design: .serif))
    }
}

/// Legacy shard balance and permanent boon shop shown at run end.
struct LootChoiceOverlay: View {
    @ObservedObject var engine: GameEngine
    let loot: PendingLoot

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()

            GeometryReader { geo in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 14) {
                        Text(loot.isWeapon ? "Weapon Found" : "Armor Found")
                            .font(.system(size: 24, weight: .black, design: .serif))
                            .foregroundStyle(.goldLight)

                        Text("Compare the find to what you carry, then equip or sell.")
                            .font(.system(size: 13, design: .serif))
                            .foregroundStyle(.parchmentMuted)
                            .multilineTextAlignment(.center)

                        switch loot {
                        case .weapon(let found):
                            comparisonColumns(
                                leftTitle: "Equipped",
                                leftBody: weaponLines(engine.player.weapon),
                                rightTitle: "Found",
                                rightBody: weaponLines(found),
                                upgrade: found.score > engine.player.weapon.score
                            )
                            sellHint(saleGold(for: found.value, isUpgrade: found.score > engine.player.weapon.score, rarity: found.rarity))
                        case .armor(let found):
                            comparisonColumns(
                                leftTitle: "Equipped",
                                leftBody: armorLines(engine.player.armor),
                                rightTitle: "Found",
                                rightBody: armorLines(found),
                                upgrade: found.score > engine.player.armor.score
                            )
                            sellHint(saleGold(for: found.value, isUpgrade: found.score > engine.player.armor.score, rarity: found.rarity))
                        }

                        HStack(spacing: 10) {
                            Button("Sell") {
                                engine.resolveLoot(equip: false)
                            }
                            .controlButton()

                            Button("Equip") {
                                engine.resolveLoot(equip: true)
                            }
                            .goldButton()
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 400)
                    .background(.panelGradient, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gold.opacity(0.45), lineWidth: 2))
                    .shadow(color: .black.opacity(0.55), radius: 20, y: 8)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: geo.size.height, alignment: .center)
                }
            }
        }
    }

    private func saleGold(for value: Int, isUpgrade: Bool, rarity: String) -> Int {
        if !isUpgrade && rarity == "Relic" {
            return value
        }
        return max(1, value / 2)
    }

    private func sellHint(_ gold: Int) -> some View {
        Text("Selling yields 🪙 \(gold)")
            .font(.caption)
            .foregroundStyle(Color(red: 0.86, green: 0.82, blue: 0.36))
    }

    private func weaponLines(_ weapon: Weapon) -> [String] {
        [
            weapon.name,
            "Hit +\(weapon.hit) · Dmg 1d\(weapon.dice)+\(weapon.damage)",
            "Score \(weapon.score) · Worth \(weapon.value)g"
        ]
    }

    private func armorLines(_ armor: Armor) -> [String] {
        [
            armor.name,
            "Def +\(armor.defense) · Reduce \(armor.reduction)",
            "Score \(armor.score) · Worth \(armor.value)g"
        ]
    }

    private func comparisonColumns(
        leftTitle: String,
        leftBody: [String],
        rightTitle: String,
        rightBody: [String],
        upgrade: Bool
    ) -> some View {
        HStack(alignment: .top, spacing: 10) {
            lootColumn(title: leftTitle, lines: leftBody, accent: Color.gold.opacity(0.35))
            lootColumn(
                title: rightTitle + (upgrade ? " ↑" : ""),
                lines: rightBody,
                accent: upgrade ? Color(red: 0.35, green: 0.7, blue: 0.35).opacity(0.55) : Color.gold.opacity(0.35)
            )
        }
    }

    private func lootColumn(title: String, lines: [String], accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .serif))
                .foregroundStyle(.goldLight)
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                Text(line)
                    .font(.system(size: index == 0 ? 14 : 12, weight: index == 0 ? .semibold : .regular, design: .serif))
                    .foregroundStyle(index == 0 ? Color.parchmentLight : Color.parchmentMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(accent, lineWidth: 1))
    }
}

/// Legacy shard balance and permanent boon shop (title screen and run end).
struct LegacyPanel: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Legacy")
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundStyle(.goldLight)

                Spacer()

                Text("⬡ \(engine.legacyShards)")
                    .font(.system(size: 16, weight: .black, design: .serif))
                    .foregroundStyle(.parchmentLight)
            }

            if engine.shardsEarnedThisRun > 0 {
                Text("This run earned ⬡ \(engine.shardsEarnedThisRun) shards.")
                    .font(.caption)
                    .foregroundStyle(Color(red: 0.86, green: 0.82, blue: 0.36))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            ForEach(Boon.allCases) { boon in
                BoonRow(engine: engine, boon: boon)
            }

            Text("Boons are permanent and strengthen every future hero.")
                .font(.caption2)
                .foregroundStyle(.parchmentMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gold.opacity(0.28), lineWidth: 1))
    }
}

struct BoonRow: View {
    @ObservedObject var engine: GameEngine
    let boon: Boon

    var body: some View {
        let rank = engine.rank(of: boon)
        let maxed = rank >= boon.maxRank

        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(boon.title)
                        .font(.system(size: 14, weight: .bold, design: .serif))
                        .foregroundStyle(.parchmentLight)

                    HStack(spacing: 2) {
                        ForEach(0..<boon.maxRank, id: \.self) { index in
                            Circle()
                                .fill(index < rank ? Color.goldLight : Color.white.opacity(0.15))
                                .frame(width: 6, height: 6)
                        }
                    }
                }

                Text(boon.effectText)
                    .font(.caption2)
                    .foregroundStyle(.parchmentMuted)
            }

            Spacer()

            if maxed {
                Text("MAX")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.goldLight)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
            } else {
                Button {
                    engine.buyBoon(boon)
                } label: {
                    Text("⬡ \(boon.cost(atRank: rank))")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.parchmentLight)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.blue.opacity(engine.canBuyBoon(boon) ? 0.35 : 0.12), in: RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.35), lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!engine.canBuyBoon(boon))
            }
        }
        .padding(8)
        .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 5))
    }
}

extension View {
    func panelCard(compact: Bool = false) -> some View {
        self
            .padding(compact ? 8 : 10)
            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gold.opacity(0.24), lineWidth: 2))
    }

    func panelTitle() -> some View {
        self
            .font(.system(size: 20, weight: .bold, design: .serif))
            .foregroundStyle(.goldLight)
            .frame(maxWidth: .infinity)
    }

    func controlButton(compact: Bool = false) -> some View {
        buttonStyle(FilledButtonStyle(kind: .blue, compact: compact))
    }

    func squareControlButton(side: CGFloat) -> some View {
        buttonStyle(SquareButtonStyle(side: side))
    }

    func blueButton(compact: Bool = false) -> some View {
        buttonStyle(FilledButtonStyle(kind: .blue, compact: compact))
    }

    func redButton(compact: Bool = false) -> some View {
        buttonStyle(FilledButtonStyle(kind: .red, compact: compact))
    }

    func greenButton(compact: Bool = false) -> some View {
        buttonStyle(FilledButtonStyle(kind: .green, compact: compact))
    }

    func goldButton(compact: Bool = false) -> some View {
        buttonStyle(FilledButtonStyle(kind: .gold, compact: compact))
    }
}

enum FilledButtonKind {
    case blue, red, green, gold

    var colors: [Color] {
        switch self {
        case .blue:  return [Color(red: 0.12, green: 0.20, blue: 0.32), Color(red: 0.04, green: 0.08, blue: 0.14)]
        case .red:   return [Color(red: 0.52, green: 0.12, blue: 0.08), Color(red: 0.22, green: 0.04, blue: 0.03)]
        case .green: return [Color(red: 0.20, green: 0.42, blue: 0.16), Color(red: 0.08, green: 0.18, blue: 0.07)]
        case .gold:  return [Color(red: 0.54, green: 0.39, blue: 0.09), Color(red: 0.22, green: 0.15, blue: 0.03)]
        }
    }
}

/// A filled button whose ENTIRE area is tappable (the styling is applied to the
/// button label, so taps register anywhere on the button, not just on the text).
struct FilledButtonStyle: ButtonStyle {
    var kind: FilledButtonKind
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        StyledBody(configuration: configuration, kind: kind, compact: compact)
    }

    private struct StyledBody: View {
        let configuration: ButtonStyleConfiguration
        let kind: FilledButtonKind
        let compact: Bool
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: compact ? 14 : 16, weight: .bold, design: .serif))
                .foregroundStyle(.parchmentLight)
                .frame(maxWidth: .infinity, minHeight: compact ? 34 : 40)
                .background(
                    LinearGradient(colors: kind.colors, startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 5)
                )
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.gold.opacity(0.42), lineWidth: 1))
                .contentShape(Rectangle())
                .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1.0) : 0.4)
        }
    }
}

/// Fixed-size square button (fill-mode D-pad) with a fully tappable area.
struct SquareButtonStyle: ButtonStyle {
    var side: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        StyledBody(configuration: configuration, side: side)
    }

    private struct StyledBody: View {
        let configuration: ButtonStyleConfiguration
        let side: CGFloat
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: side * 0.4, weight: .bold, design: .serif))
                .foregroundStyle(.parchmentLight)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: side, height: side)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.12, green: 0.20, blue: 0.32), Color(red: 0.04, green: 0.08, blue: 0.14)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: RoundedRectangle(cornerRadius: 6)
                )
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gold.opacity(0.42), lineWidth: 1))
                .contentShape(Rectangle())
                .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1.0) : 0.4)
        }
    }
}

extension ShapeStyle where Self == Color {
    static var gold: Color { Color(red: 0.85, green: 0.66, blue: 0.25) }
    static var goldLight: Color { Color(red: 1.0, green: 0.86, blue: 0.46) }
    static var parchment: Color { Color(red: 0.88, green: 0.81, blue: 0.68) }
    static var parchmentLight: Color { Color(red: 0.96, green: 0.91, blue: 0.80) }
    static var parchmentMuted: Color { Color(red: 0.68, green: 0.62, blue: 0.51) }
}

extension ShapeStyle where Self == LinearGradient {
    static var panelGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.07, green: 0.06, blue: 0.04).opacity(0.98),
                Color(red: 0.02, green: 0.02, blue: 0.018).opacity(0.98)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
