import Testing
@testable import NineKit

// A well-known easy puzzle and its solution.
let easy = Board("53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79")!
let easySolution = Board("534678912672195348198342567859761423426853791713924856961537284287419635345286179")!

@Suite struct SolverTests {
    @Test func solvesAndCountsUnique() {
        #expect(Solver.solve(easy) == easySolution)
        #expect(Solver.count(easy) == 1)
    }

    @Test func detectsMultipleSolutionsAndNone() {
        var fewHoles = easySolution
        for i in [0, 1, 9, 10] { fewHoles[i] = 0 }
        #expect(Solver.count(fewHoles) == 1)
        #expect(Solver.count(Board(Array(repeating: 0, count: 81))) == 2)
        var broken = easy; broken[2] = 5        // two 5s in row 1
        #expect(Solver.count(broken) == 0)
        #expect(broken.conflicts == [0, 2])
    }

    @Test func hardPuzzleIsFast() {
        // "Platinum Blonde", a famously hard puzzle for search-based solvers.
        let hard = Board(".......12........3..23..4....1....5......6.....7..8.....9...2.....4.1...3..6..5..")!
        #expect(Solver.solve(hard)?.isComplete == true)
    }
}

@Suite struct LogicTests {
    @Test func hintsAreCorrectAndExplained() throws {
        let step = try #require(Logic.nextStep(easy))
        #expect(easySolution[step.cell] == step.digit)
        #expect(!step.explanation.isEmpty && !step.focus.isEmpty)
    }

    @Test func logicAloneSolvesTheEasyPuzzle() {
        let (technique, solved) = Logic.hardestTechnique(easy)
        #expect(solved)
        #expect(technique != nil)
        #expect(Logic.grade(easy) != .expert)
    }

    @Test func everyHintAlongTheWayIsRight() {
        var b = easy
        while let step = Logic.nextStep(b) {
            #expect(easySolution[step.cell] == step.digit)
            b[step.cell] = step.digit
        }
    }
}

@Suite struct GeneratorTests {
    @Test(arguments: Difficulty.allCases)
    func generatedPuzzlesAreUniqueAndMatchTheirSolution(difficulty: Difficulty) {
        let (puzzle, solution) = Generator.make(difficulty, seed: 7)
        #expect(Solver.count(puzzle) == 1)
        #expect(Solver.solve(puzzle) == solution)
        #expect(solution.isComplete)
        for i in 0..<81 where puzzle[i] != 0 { #expect(puzzle[i] == solution[i]) }
        // Symmetric under 180° rotation, like printed puzzles.
        for i in 0..<81 { #expect((puzzle[i] == 0) == (puzzle[80 - i] == 0)) }
    }

    @Test func easierLevelsHaveMoreGivens() {
        let givens = [Difficulty.easy, .hard].map { d in Generator.make(d, seed: 3).puzzle.cells.filter { $0 != 0 }.count }
        #expect(givens[0] > givens[1])
    }

    @Test func sameSeedSamePuzzle() {
        #expect(Generator.make(.medium, seed: 99).puzzle == Generator.make(.medium, seed: 99).puzzle)
    }
}
