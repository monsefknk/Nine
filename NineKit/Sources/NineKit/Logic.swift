/// One human-style deduction: which digit goes where, and why.
public struct Step: Equatable, Sendable {
    public enum Technique: String, Sendable, Comparable {
        case nakedSingle = "Naked single"
        case hiddenSingle = "Hidden single"
        case lockedCandidates = "Locked candidates"
        var rank: Int { switch self { case .hiddenSingle: 0; case .nakedSingle: 1; case .lockedCandidates: 2 } }
        public static func < (a: Self, b: Self) -> Bool { a.rank < b.rank }
    }

    public var cell: Int
    public var digit: Int
    public var technique: Technique
    public var explanation: String
    /// Cells to highlight while showing the hint (the unit or peers that force the digit).
    public var focus: [Int]

    public init(cell: Int, digit: Int, technique: Technique, explanation: String, focus: [Int]) {
        self.cell = cell; self.digit = digit; self.technique = technique; self.explanation = explanation; self.focus = focus
    }
}

public enum Difficulty: String, CaseIterable, Identifiable, Sendable {
    case easy = "Easy", medium = "Medium", hard = "Hard", expert = "Expert"
    public var id: String { rawValue }
}

/// Solves the way a person does, which lets us explain hints and grade difficulty honestly.
public enum Logic {
    public static func nextStep(_ board: Board) -> Step? {
        nextStep(board, eliminations: Array(repeating: 0, count: 81))
    }

    static func nextStep(_ board: Board, eliminations: [Int]) -> Step? {
        func cands(_ i: Int) -> Int { board.candidates(i) & ~eliminations[i] }
        // Hidden singles first: they're the easiest to spot by eye.
        for unit in Board.units {
            for d in 1...9 where !unit.cells.contains(where: { board[$0] == d }) {
                let spots = unit.cells.filter { board[$0] == 0 && cands($0) & (1 << d) != 0 }
                if spots.count == 1 {
                    let cell = spots[0]
                    return Step(cell: cell, digit: d, technique: .hiddenSingle,
                                explanation: "In \(unit.kind) \(unit.number), \(d) can only go here.", focus: unit.cells)
                }
            }
        }
        for i in 0..<81 where board[i] == 0 {
            let c = cands(i)
            if c.nonzeroBitCount == 1, let d = c.digits.first {
                return Step(cell: i, digit: d, technique: .nakedSingle,
                            explanation: "Every other digit is already used in this cell's row, column or box, so it must be \(d).",
                            focus: Board.peers[i])
            }
        }
        return nil
    }

    /// Locked candidates (pointing): if a digit's spots in a box all lie in one row/column, remove it from the rest of that line.
    static func lockedEliminations(_ board: Board, _ elim: [Int]) -> [Int]? {
        var elim = elim, changed = false
        for b in 0..<9 {
            let box = Board.units[18 + b].cells
            for d in 1...9 {
                let spots = box.filter { board[$0] == 0 && (board.candidates($0) & ~elim[$0]) & (1 << d) != 0 }
                guard spots.count >= 2 else { continue }
                for line in [Set(spots.map(Board.row)), Set(spots.map(Board.col))] where line.count == 1 {
                    let isRow = Set(spots.map(Board.row)) == line && line.count == 1 && Set(spots.map(Board.row)).count == 1
                    let others = (0..<81).filter { i in
                        Board.box(i) != b && board[i] == 0 &&
                        (isRow ? Board.row(i) == line.first! : Board.col(i) == line.first!)
                    }
                    for i in others where elim[i] & (1 << d) == 0 && board.candidates(i) & (1 << d) != 0 {
                        elim[i] |= 1 << d; changed = true
                    }
                }
            }
        }
        return changed ? elim : nil
    }

    /// Solves with logic alone; returns the hardest technique needed, or nil if logic gets stuck.
    public static func hardestTechnique(_ board: Board) -> (Step.Technique?, solved: Bool) {
        var b = board, elim = Array(repeating: 0, count: 81), hardest: Step.Technique?
        while b.cells.contains(0) {
            if let step = nextStep(b, eliminations: elim) {
                b[step.cell] = step.digit
                hardest = max(hardest ?? step.technique, step.technique)
            } else if let more = lockedEliminations(b, elim) {
                elim = more
                hardest = .lockedCandidates
            } else {
                return (hardest, false)
            }
        }
        return (hardest, true)
    }

    public static func grade(_ board: Board) -> Difficulty {
        let (technique, solved) = hardestTechnique(board)
        guard solved else { return .expert }
        switch technique {
        case .lockedCandidates?: return .hard
        case .nakedSingle?: return .medium
        default: return .easy
        }
    }
}
