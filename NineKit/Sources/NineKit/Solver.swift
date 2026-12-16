/// Backtracking search with bitmasks and the "fewest candidates first" heuristic.
/// Solves any valid puzzle in well under a millisecond, and counts solutions to prove uniqueness.
public enum Solver {
    /// Counts solutions, stopping at `limit` (2 is enough to know a puzzle is not unique).
    public static func count(_ board: Board, limit: Int = 2) -> Int {
        var b = board, n = 0
        guard b.conflicts.isEmpty else { return 0 }
        search(&b, order: nil) { _ in n += 1; return n < limit }
        return n
    }

    public static func solve(_ board: Board) -> Board? {
        var b = board, found: Board?
        guard b.conflicts.isEmpty else { return nil }
        search(&b, order: nil) { found = $0; return false }
        return found
    }

    /// A random complete grid: the same search, trying digits in a shuffled order.
    static func randomFilled<R: RandomNumberGenerator>(using rng: inout R) -> Board {
        var b = Board(Array(repeating: 0, count: 81)), found: Board?
        let order = Array(1...9).shuffled(using: &rng)
        search(&b, order: order) { found = $0; return false }
        return found!
    }

    /// Returns false from `onSolution` to stop. Returns whether the search should continue.
    @discardableResult
    static func search(_ b: inout Board, order: [Int]?, onSolution: (Board) -> Bool) -> Bool {
        var best = -1, bestMask = 0, bestCount = 10
        for i in 0..<81 where b[i] == 0 {
            let mask = b.candidates(i)
            let count = mask.nonzeroBitCount
            if count == 0 { return true }          // dead end
            if count < bestCount { best = i; bestMask = mask; bestCount = count; if count == 1 { break } }
        }
        guard best >= 0 else { return onSolution(b) }
        for d in order ?? Array(1...9) where bestMask & (1 << d) != 0 {
            b[best] = d
            if !search(&b, order: order, onSolution: onSolution) { b[best] = 0; return false }
        }
        b[best] = 0
        return true
    }
}
