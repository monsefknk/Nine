import NineKit
import SwiftUI

@main
struct NineApp: App {
    var body: some Scene { WindowGroup { GameView() } }
}

@MainActor
@Observable
final class Game {
    private(set) var puzzle = Board(Array(repeating: 0, count: 81))
    private(set) var solution = Board(Array(repeating: 0, count: 81))
    private(set) var board = Board(Array(repeating: 0, count: 81))
    private(set) var notes = Array(repeating: Set<Int>(), count: 81)
    private(set) var difficulty = Difficulty.medium
    private(set) var hint: Step?
    private(set) var mistakes = 0
    private(set) var isGenerating = false
    private(set) var startedAt = Date()
    private(set) var finishedAfter: Duration?
    var selected: Int? = 40
    var pencil = false
    private var history: [(Board, [Set<Int>])] = []

    var isSolved: Bool { board == solution && board.isComplete }
    var conflicts: Set<Int> { board.conflicts }

    func newGame(_ difficulty: Difficulty, seed: UInt64 = .random(in: 1...UInt64.max)) async {
        isGenerating = true
        let made = await Task.detached(priority: .userInitiated) { Generator.make(difficulty, seed: seed) }.value
        puzzle = made.puzzle; solution = made.solution; board = made.puzzle
        notes = Array(repeating: [], count: 81); history = []; hint = nil; mistakes = 0
        self.difficulty = difficulty
        startedAt = .now; finishedAfter = nil
        selected = (0..<81).first { puzzle[$0] == 0 }
        isGenerating = false
    }

    func isGiven(_ i: Int) -> Bool { puzzle[i] != 0 }

    func enter(_ digit: Int) {
        guard let i = selected, !isGiven(i), !isSolved else { return }
        save()
        if pencil {
            if notes[i].contains(digit) { notes[i].remove(digit) } else { notes[i].insert(digit) }
            board[i] = 0
        } else {
            board[i] = board[i] == digit ? 0 : digit
            notes[i] = []
            if board[i] != 0 {
                if board[i] != solution[i] { mistakes += 1 }
                // Clear this digit from pencil marks in peers, as players expect.
                for p in Board.peers[i] { notes[p].remove(digit) }
            }
        }
        hint = nil
        if isSolved { finishedAfter = .seconds(Date.now.timeIntervalSince(startedAt)) }
    }

    func erase() {
        guard let i = selected, !isGiven(i) else { return }
        save(); board[i] = 0; notes[i] = []
    }

    func undo() {
        guard let (b, n) = history.popLast() else { return }
        board = b; notes = n; hint = nil
    }

    var canUndo: Bool { !history.isEmpty }

    func showHint() {
        // Wrong entries make logical hints meaningless, so point those out first.
        if let wrong = (0..<81).first(where: { board[$0] != 0 && board[$0] != solution[$0] }) {
            selected = wrong
            hint = Step(cell: wrong, digit: solution[wrong], technique: .nakedSingle,
                        explanation: "This cell doesn't match the solution. Clear it before continuing.", focus: [])
            return
        }
        hint = Logic.nextStep(board)
        if let hint { selected = hint.cell }
    }

    func applyHint() {
        guard let hint else { return }
        selected = hint.cell
        let p = pencil; pencil = false
        enter(hint.digit)
        pencil = p
    }

    func count(of digit: Int) -> Int { board.cells.filter { $0 == digit }.count }

    private func save() {
        history.append((board, notes))
        if history.count > 200 { history.removeFirst() }
    }

    /// Fills cells for screenshots without playing through the UI.
    func demoFill(_ fraction: Double) {
        let empties = (0..<81).filter { puzzle[$0] == 0 }
        for i in empties.prefix(Int(Double(empties.count) * fraction)) { board[i] = solution[i] }
        if isSolved { finishedAfter = .seconds(272) }
        if let i = (0..<81).first(where: { board[$0] == 0 }) {
            notes[i] = Set(board.candidates(i).nonzeroBitCount > 0 ? (1...9).filter { board.candidates(i) & (1 << $0) != 0 } : [])
        }
    }
}
