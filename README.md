# Nine — Sudoku that teaches you why

[![CI](https://github.com/monsefknk/Nine/actions/workflows/ci.yml/badge.svg)](https://github.com/monsefknk/Nine/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17](https://img.shields.io/badge/iOS-17%2B-000?logo=apple)
![SwiftUI](https://img.shields.io/badge/SwiftUI-Grid-0A84FF)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

A clean Sudoku app whose hints don't just reveal a number. They name the technique and highlight
the row, column or box that forces it: *“In row 5, 3 can only go here.”*

<p align="center">
  <img src="screenshots/play.png" width="230" alt="Game in progress with pencil marks">
  <img src="screenshots/hint.png" width="230" alt="A hidden-single hint">
  <img src="screenshots/solved.png" width="230" alt="Solved">
</p>

## Features

- Four difficulties, every puzzle **guaranteed to have exactly one solution**
- Explained hints (hidden single, naked single); wrong entries are pointed out first
- Pencil marks that clear themselves from peers when you place a digit
- Conflict highlighting, same-digit highlighting, remaining count per digit
- Undo, timer, mistake counter, haptics, VoiceOver labels for every cell

## NineKit

| Piece | How |
|---|---|
| `Solver` | Backtracking over bitmasks, always branching on the cell with the fewest candidates; counts solutions up to 2 to prove uniqueness |
| `Logic` | Solves like a person (hidden singles → naked singles → locked candidates) to explain hints and grade puzzles |
| `Generator` | Fills a random grid, then removes cells in 180°-symmetric pairs while the solution stays unique, aiming for the requested grade |

Difficulty is graded by **the hardest technique a human needs**, not by how many cells are blank.
*Expert* puzzles can't be finished with those techniques alone.

```bash
cd NineKit && swift test
```

Tests cover solving the classic easy puzzle, detecting 0 and multiple solutions, a famously hard puzzle,
that every logical hint along the way matches the solution, and that generated puzzles at every level are
unique, symmetric, reproducible from a seed and consistent with their solution.

## Running it

```bash
git clone https://github.com/monsefknk/Nine.git && cd Nine && open Nine.xcodeproj
```

## License

MIT — see [LICENSE](LICENSE).
