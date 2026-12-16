import NineKit
import SwiftUI

struct GameView: View {
    @State private var game = Game()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                header
                GridView(game: game)
                    .overlay { if game.isGenerating { ProgressView().controlSize(.large) } }
                hintCard
                Spacer(minLength: 0)
                controls
                NumberPad(game: game)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
            .navigationTitle("Nine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Menu("New Game", systemImage: "plus.circle") {
                    ForEach(Difficulty.allCases) { d in
                        Button(d.rawValue) { Task { await game.newGame(d) } }
                    }
                }
            }
            .sensoryFeedback(.success, trigger: game.isSolved)
            .sensoryFeedback(.error, trigger: game.mistakes)
            .task { await start() }
            .overlay { if game.isSolved { solvedBanner } }
        }
    }

    private var header: some View {
        HStack {
            Label(game.difficulty.rawValue, systemImage: "gauge.with.dots.needle.33percent").font(.subheadline.weight(.semibold))
            Spacer()
            Label("\(game.mistakes)", systemImage: "xmark.circle").font(.subheadline.monospacedDigit())
                .foregroundStyle(game.mistakes > 0 ? .red : .secondary)
                .accessibilityLabel("\(game.mistakes) mistakes")
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let elapsed = game.finishedAfter ?? .seconds(context.date.timeIntervalSince(game.startedAt))
                Text(elapsed.formatted(.time(pattern: .minuteSecond))).font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var hintCard: some View {
        if let hint = game.hint {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "lightbulb.fill").foregroundStyle(.yellow).font(.title3)
                VStack(alignment: .leading, spacing: 3) {
                    Text(hint.focus.isEmpty ? "Check this cell" : hint.technique.rawValue).font(.subheadline.weight(.bold))
                    Text(hint.explanation).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                if !hint.focus.isEmpty {
                    Button("Fill \(hint.digit)") { withAnimation { game.applyHint() } }
                        .buttonStyle(.borderedProminent).controlSize(.small)
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
        }
    }

    private var controls: some View {
        HStack {
            control("Undo", "arrow.uturn.backward", enabled: game.canUndo) { game.undo() }
            control("Erase", "delete.left", enabled: true) { game.erase() }
            control(game.pencil ? "Notes On" : "Notes", game.pencil ? "pencil.circle.fill" : "pencil", enabled: true, highlighted: game.pencil) { game.pencil.toggle() }
            control("Hint", "lightbulb", enabled: !game.isSolved) { withAnimation { game.showHint() } }
        }
    }

    private func control(_ title: String, _ symbol: String, enabled: Bool, highlighted: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.title3)
                Text(title).font(.caption)
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(highlighted ? Color.accentColor : .primary)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }

    private var solvedBanner: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 54)).foregroundStyle(.green)
            Text("Solved!").font(.largeTitle.bold())
            if let t = game.finishedAfter {
                Text("\(game.difficulty.rawValue) in \(t.formatted(.time(pattern: .minuteSecond))) · \(game.mistakes) mistakes").foregroundStyle(.secondary)
            }
            Button("New \(game.difficulty.rawValue) Game") { Task { await game.newGame(game.difficulty) } }
                .buttonStyle(.borderedProminent).padding(.top, 6)
        }
        .padding(28)
        .background(.regularMaterial, in: .rect(cornerRadius: 24))
        .transition(.scale.combined(with: .opacity))
    }

    private func start() async {
        let args = ProcessInfo.processInfo.arguments
        let difficulty: Difficulty = args.contains("hard") ? .hard : args.contains("easy") ? .easy : .medium
        await game.newGame(difficulty, seed: args.contains("-demo") ? 2026 : .random(in: 1...UInt64.max))
        guard args.contains("-demo") else { return }
        if args.contains("notes") { game.demoFill(0.25); game.selected = (0..<81).first { game.board[$0] == 0 } }
        if args.contains("hint") { game.demoFill(0.15); game.showHint() }
        if args.contains("solved") { game.demoFill(1) ; game.selected = nil }
    }
}

struct GridView: View {
    let game: Game

    var body: some View {
        let focus = Set(game.hint?.focus ?? [])
        let selectedDigit = game.selected.map { game.board[$0] } ?? 0
        let conflicts = game.conflicts
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(0..<9, id: \.self) { r in
                GridRow {
                    ForEach(0..<9, id: \.self) { c in
                        let i = r * 9 + c
                        CellView(
                            value: game.board[i], notes: game.notes[i], given: game.isGiven(i),
                            selected: game.selected == i,
                            related: game.selected.map { Board.peers[$0].contains(i) } ?? false,
                            sameDigit: selectedDigit != 0 && game.board[i] == selectedDigit,
                            conflict: conflicts.contains(i),
                            focus: focus.contains(i),
                            hinted: game.hint?.cell == i
                        )
                        .onTapGesture { game.selected = i }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Row \(r + 1), column \(c + 1), \(game.board[i] == 0 ? (game.notes[i].isEmpty ? "empty" : "notes \(game.notes[i].sorted().map(String.init).joined(separator: " "))") : "\(game.board[i])")")
                        .accessibilityAddTraits(game.selected == i ? [.isSelected, .isButton] : .isButton)
                    }
                }
            }
        }
        .overlay(BoxLines())
        .aspectRatio(1, contentMode: .fit)
    }
}

struct CellView: View {
    let value: Int, notes: Set<Int>, given: Bool, selected: Bool, related: Bool, sameDigit: Bool, conflict: Bool, focus: Bool, hinted: Bool

    var body: some View {
        ZStack {
            Rectangle().fill(background)
            if value != 0 {
                Text("\(value)")
                    .font(.system(.title2, design: .rounded).weight(given ? .semibold : .regular))
                    .foregroundStyle(conflict ? Color.red : given ? Color.primary : Color.accentColor)
                    .minimumScaleFactor(0.5)
            } else if !notes.isEmpty {
                Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                    ForEach(0..<3, id: \.self) { r in
                        GridRow {
                            ForEach(1...3, id: \.self) { c in
                                let d = r * 3 + c
                                Text(notes.contains(d) ? "\(d)" : " ").font(.system(size: 9, weight: .medium, design: .rounded))
                                    .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
                            }
                        }
                    }
                }
                .padding(2)
            }
        }
        .overlay(Rectangle().strokeBorder(Color(.separator).opacity(0.6), lineWidth: 0.5))
        .overlay { if hinted { Rectangle().strokeBorder(Color.yellow, lineWidth: 3) } }
        .aspectRatio(1, contentMode: .fit)
    }

    private var background: Color {
        if selected { return Color.accentColor.opacity(0.32) }
        if conflict { return Color.red.opacity(0.14) }
        if focus { return Color.yellow.opacity(0.2) }
        if sameDigit { return Color.accentColor.opacity(0.18) }
        if related { return Color.accentColor.opacity(0.07) }
        return Color(.systemBackground)
    }
}

/// The thick lines between 3×3 boxes, drawn once over the grid.
struct BoxLines: View {
    var body: some View {
        GeometryReader { geo in
            Path { p in
                let s = geo.size.width / 3
                for k in 0...3 {
                    p.move(to: CGPoint(x: CGFloat(k) * s, y: 0)); p.addLine(to: CGPoint(x: CGFloat(k) * s, y: geo.size.height))
                    p.move(to: CGPoint(x: 0, y: CGFloat(k) * s)); p.addLine(to: CGPoint(x: geo.size.width, y: CGFloat(k) * s))
                }
            }
            .stroke(Color.primary.opacity(0.8), lineWidth: 2)
        }
        .allowsHitTesting(false)
    }
}

struct NumberPad: View {
    let game: Game

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...9, id: \.self) { d in
                let done = game.count(of: d) >= 9
                Button { game.enter(d) } label: {
                    VStack(spacing: 0) {
                        Text("\(d)").font(.system(.title, design: .rounded).weight(.medium))
                        Text("\(max(0, 9 - game.count(of: d)))").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 10))
                    .foregroundStyle(game.pencil ? Color.secondary : Color.accentColor)
                }
                .buttonStyle(.plain)
                .disabled(done)
                .opacity(done ? 0.3 : 1)
                .accessibilityLabel(game.pencil ? "Note \(d)" : "Enter \(d)")
                .accessibilityHint("\(max(0, 9 - game.count(of: d))) left")
            }
        }
    }
}
