/// Makes puzzles with exactly one solution, aimed at a difficulty.
public enum Generator {
    public static func make(_ difficulty: Difficulty, seed: UInt64) -> (puzzle: Board, solution: Board) {
        var rng = SplitMix64(seed: seed)
        let target = Difficulty.allCases.firstIndex(of: difficulty)!
        var best: (puzzle: Board, solution: Board, distance: Int)?
        for _ in 0..<60 {
            let solution = Solver.randomFilled(using: &rng)
            let puzzle = dig(solution, target: difficulty, using: &rng)
            let distance = abs(Difficulty.allCases.firstIndex(of: Logic.grade(puzzle))! - target)
            if best == nil || distance < best!.distance { best = (puzzle, solution, distance) }
            if distance == 0 { break }
        }
        return (best!.puzzle, best!.solution)
    }

    /// Removes cells in symmetric pairs while the solution stays unique, stopping early for easier levels.
    static func dig<R: RandomNumberGenerator>(_ solution: Board, target: Difficulty, using rng: inout R) -> Board {
        let minGivens = [Difficulty.easy: 38, .medium: 32, .hard: 27, .expert: 22][target]!
        var board = solution
        for i in (0...40).shuffled(using: &rng) {
            let pair = Set([i, 80 - i])
            let filled = board.cells.filter { $0 != 0 }.count
            guard filled - pair.count >= minGivens else { continue }
            var trial = board
            for p in pair { trial[p] = 0 }
            guard Solver.count(trial) == 1 else { continue }
            // Don't dig past what the target level should need.
            let grade = Logic.grade(trial)
            if Difficulty.allCases.firstIndex(of: grade)! > Difficulty.allCases.firstIndex(of: target)! { continue }
            board = trial
        }
        return board
    }
}

struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
