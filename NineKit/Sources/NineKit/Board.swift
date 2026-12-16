/// A 9×9 Sudoku grid stored row-major; 0 means empty.
public struct Board: Equatable, Hashable, Sendable {
    public var cells: [Int]

    public init(_ cells: [Int]) { precondition(cells.count == 81); self.cells = cells }

    /// "53..7...." style: digits, with `.` or `0` for blanks; whitespace ignored.
    public init?(_ text: String) {
        let chars = text.filter { !$0.isWhitespace }
        guard chars.count == 81 else { return nil }
        var cells: [Int] = []
        for c in chars {
            if c == "." || c == "0" { cells.append(0) } else if let d = c.wholeNumberValue, d >= 1 { cells.append(d) } else { return nil }
        }
        self.cells = cells
    }

    public subscript(_ i: Int) -> Int { get { cells[i] } set { cells[i] = newValue } }

    public var string: String { cells.map { $0 == 0 ? "." : String($0) }.joined() }
    public var isComplete: Bool { !cells.contains(0) && conflicts.isEmpty }

    public static func row(_ i: Int) -> Int { i / 9 }
    public static func col(_ i: Int) -> Int { i % 9 }
    public static func box(_ i: Int) -> Int { (i / 27) * 3 + (i % 9) / 3 }

    /// The 20 cells that share a row, column or box with cell i.
    public static let peers: [[Int]] = (0..<81).map { i in
        (0..<81).filter { $0 != i && (row($0) == row(i) || col($0) == col(i) || box($0) == box(i)) }
    }

    public static let units: [(kind: String, number: Int, cells: [Int])] =
        (0..<9).map { r in ("row", r + 1, (0..<9).map { r * 9 + $0 }) } +
        (0..<9).map { c in ("column", c + 1, (0..<9).map { $0 * 9 + c }) } +
        (0..<9).map { b in ("box", b + 1, (0..<81).filter { box($0) == b }) }

    /// Bitmask of digits (bit d) still possible in an empty cell.
    public func candidates(_ i: Int) -> Int {
        guard cells[i] == 0 else { return 0 }
        var used = 0
        for p in Self.peers[i] where cells[p] != 0 { used |= 1 << cells[p] }
        return 0b11_1111_1110 & ~used
    }

    /// Cells whose digit also appears in one of their peers.
    public var conflicts: Set<Int> {
        Set((0..<81).filter { i in cells[i] != 0 && Self.peers[i].contains { cells[$0] == cells[i] } })
    }
}

extension Int {
    var digits: [Int] { (1...9).filter { self & (1 << $0) != 0 } }
}
