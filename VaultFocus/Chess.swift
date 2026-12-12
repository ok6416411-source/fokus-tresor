import SwiftUI

struct CPiece: Equatable { var kind: Character; var white: Bool }
struct CMove: Equatable { let from: Int; let to: Int }

/// Einfaches Schach: alle Regeln ausser Rochade und en passant, Bauernumwandlung automatisch zur Dame
struct CBoard {
    var sq: [CPiece?] = Array(repeating: nil, count: 64)

    static func start() -> CBoard {
        var b = CBoard()
        let back: [Character] = ["r", "n", "b", "q", "k", "b", "n", "r"]
        for c in 0..<8 {
            b.sq[c] = CPiece(kind: back[c], white: false)
            b.sq[8 + c] = CPiece(kind: "p", white: false)
            b.sq[48 + c] = CPiece(kind: "p", white: true)
            b.sq[56 + c] = CPiece(kind: back[c], white: true)
        }
        return b
    }

    static func fen(_ s: String) -> CBoard {
        var b = CBoard()
        var i = 0
        for ch in s {
            if ch == "/" { continue }
            if let n = ch.wholeNumberValue { i += n } else {
                b.sq[i] = CPiece(kind: Character(ch.lowercased()), white: ch.isUppercase)
                i += 1
            }
        }
        return b
    }

    func pseudo(_ white: Bool) -> [CMove] {
        var out: [CMove] = []
        for i in 0..<64 {
            guard let p = sq[i], p.white == white else { continue }
            let r = i / 8, c = i % 8
            func add(_ r2: Int, _ c2: Int) -> Bool {
                guard r2 >= 0, r2 < 8, c2 >= 0, c2 < 8 else { return false }
                let j = r2 * 8 + c2
                if let q = sq[j] {
                    if q.white != white { out.append(CMove(from: i, to: j)) }
                    return false
                }
                out.append(CMove(from: i, to: j))
                return true
            }
            switch p.kind {
            case "p":
                let dr = white ? -1 : 1
                let r1 = r + dr
                if r1 >= 0, r1 < 8, sq[r1 * 8 + c] == nil {
                    out.append(CMove(from: i, to: r1 * 8 + c))
                    let r2 = r + 2 * dr
                    if r == (white ? 6 : 1), sq[r2 * 8 + c] == nil { out.append(CMove(from: i, to: r2 * 8 + c)) }
                }
                for dc in [-1, 1] {
                    let c2 = c + dc
                    if r1 >= 0, r1 < 8, c2 >= 0, c2 < 8, let q = sq[r1 * 8 + c2], q.white != white {
                        out.append(CMove(from: i, to: r1 * 8 + c2))
                    }
                }
            case "n":
                for (dr, dc) in [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)] { _ = add(r + dr, c + dc) }
            case "k":
                for dr in -1...1 { for dc in -1...1 where dr != 0 || dc != 0 { _ = add(r + dr, c + dc) } }
            default:
                var dirs: [(Int, Int)] = []
                if p.kind != "b" { dirs += [(1, 0), (-1, 0), (0, 1), (0, -1)] }
                if p.kind != "r" { dirs += [(1, 1), (1, -1), (-1, 1), (-1, -1)] }
                for (dr, dc) in dirs {
                    var rr = r + dr, cc = c + dc
                    while add(rr, cc) { rr += dr; cc += dc }
                }
            }
        }
        return out
    }

    func inCheck(_ white: Bool) -> Bool {
        guard let k = sq.firstIndex(where: { $0?.kind == "k" && $0?.white == white }) else { return false }
        return pseudo(!white).contains { $0.to == k }
    }

    func legal(_ white: Bool) -> [CMove] { pseudo(white).filter { !applying($0).inCheck(white) } }

    func applying(_ m: CMove) -> CBoard {
        var b = self
        var p = b.sq[m.from]
        b.sq[m.from] = nil
        if var pp = p, pp.kind == "p", m.to / 8 == 0 || m.to / 8 == 7 { pp.kind = "q"; p = pp }
        b.sq[m.to] = p
        return b
    }

    func eval() -> Int {
        let val: [Character: Int] = ["p": 100, "n": 320, "b": 330, "r": 500, "q": 900, "k": 0]
        var s = 0
        for i in 0..<64 {
            guard let p = sq[i] else { continue }
            var v = val[p.kind] ?? 0
            let r = i / 8, c = i % 8
            if p.kind == "p" || p.kind == "n" || p.kind == "b" {
                v += Int(8 - (abs(Double(c) - 3.5) + abs(Double(r) - 3.5)) * 2)
            }
            if p.kind == "p" { v += (p.white ? (6 - r) : (r - 1)) * 4 }
            s += p.white ? v : -v
        }
        return s
    }
}

enum ChessAI {
    static func order(_ ms: [CMove], _ b: CBoard) -> [CMove] {
        ms.sorted { (b.sq[$0.to] != nil ? 1 : 0) > (b.sq[$1.to] != nil ? 1 : 0) }
    }

    static func search(_ b: CBoard, _ depth: Int, _ alpha: Int, _ beta: Int, _ white: Bool) -> Int {
        if depth == 0 { return b.eval() * (white ? 1 : -1) }
        let ms = b.legal(white)
        if ms.isEmpty { return b.inCheck(white) ? -100000 - depth : 0 }
        var a = alpha
        var best = -1_000_000
        for m in order(ms, b) {
            let v = -search(b.applying(m), depth - 1, -beta, -a, !white)
            if v > best { best = v }
            if best > a { a = best }
            if a >= beta { break }
        }
        return best
    }

    static func best(_ b: CBoard, white: Bool, level: Int) -> CMove? {
        let ms = b.legal(white)
        if ms.isEmpty { return nil }
        if level == 0 {
            let caps = ms.filter { b.sq[$0.to] != nil }
            if Bool.random(), let c = caps.randomElement() { return c }
            return ms.randomElement()
        }
        let depth = level == 1 ? 2 : 3
        var bestMove = ms[0]
        var bestV = -1_000_000
        for m in order(ms, b) {
            let v = -search(b.applying(m), depth - 1, -1_000_000, 1_000_000, !white)
            if v > bestV { bestV = v; bestMove = m }
        }
        return bestMove
    }
}

struct ChessBoardView: View {
    let board: CBoard
    var selected: Int?
    var targets: [Int]
    var last: CMove?
    var onTap: (Int) -> Void

    private func glyph(_ p: CPiece) -> String {
        let m: [Character: String] = ["k": "\u{265A}", "q": "\u{265B}", "r": "\u{265C}", "b": "\u{265D}", "n": "\u{265E}", "p": "\u{265F}"]
        return (m[p.kind] ?? "") + "\u{FE0E}"
    }

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, g.size.height) / 8
            VStack(spacing: 0) {
                ForEach(0..<8, id: \.self) { r in
                    HStack(spacing: 0) {
                        ForEach(0..<8, id: \.self) { c in
                            let i = r * 8 + c
                            ZStack {
                                Rectangle().fill((r + c) % 2 == 0 ? Color(red: 0.80, green: 0.83, blue: 0.88) : Color(red: 0.40, green: 0.47, blue: 0.58))
                                if let l = last, l.from == i || l.to == i { Rectangle().fill(Color.white.opacity(0.28)) }
                                if selected == i { Rectangle().fill(Color.yellow.opacity(0.45)) }
                                if let p = board.sq[i] {
                                    Text(glyph(p)).font(.system(size: side * 0.78))
                                        .foregroundColor(p.white ? Color.white : Color(white: 0.06))
                                        .shadow(color: p.white ? Color.black.opacity(0.7) : Color.white.opacity(0.35), radius: 1.5)
                                }
                                if targets.contains(i) { Circle().fill(Color.black.opacity(0.28)).frame(width: side * 0.3, height: side * 0.3) }
                            }
                            .frame(width: side, height: side)
                            .contentShape(Rectangle())
                            .onTapGesture { onTap(i) }
                        }
                    }
                }
            }
            .frame(width: side * 8, height: side * 8)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct ChessView: View {
    @EnvironmentObject var s: Store
    @Environment(\.dismiss) private var dismiss
    @State private var board = CBoard.start()
    @State private var selected: Int?
    @State private var targets: [Int] = []
    @State private var last: CMove?
    @State private var level = 1
    @State private var thinking = false
    @State private var result: String?
    @State private var moves = 0

    var body: some View {
        ZStack {
            BG()
            VStack(spacing: 16) {
                HStack {
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).foregroundColor(.gray).padding(8) }
                    Spacer()
                    Text("Schach").font(.title2.bold())
                    Spacer()
                    Color.clear.frame(width: 36, height: 36)
                }
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { i in
                        Chip(title: ["Leicht", "Mittel", "Schwer"][i], selected: level == i) { if moves == 0 { level = i } }
                    }
                }
                ChessBoardView(board: board, selected: selected, targets: targets, last: last) { tap($0) }
                if let r = result {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(r).font(.headline)
                            PrimaryButton(title: "Neues Spiel", icon: "arrow.clockwise") { reset() }
                        }
                    }
                } else {
                    Text(thinking ? "Die KI überlegt" : "Du spielst Weiß. Dein Zug.").foregroundColor(.gray)
                    GhostButton(title: "Aufgeben", icon: "flag.fill", sound: .tap) { finish(1) }
                }
                Text("Sieg 60 XP, Remis 25 XP, Teilnahme 10 XP. Ohne Rochade und en passant.").font(.caption).foregroundColor(.gray).multilineTextAlignment(.center)
                Spacer()
            }
            .padding(20)
        }
    }

    private func reset() {
        board = CBoard.start(); selected = nil; targets = []; last = nil; result = nil; moves = 0; thinking = false
    }

    private func tap(_ i: Int) {
        guard result == nil, !thinking else { return }
        if let sel = selected, targets.contains(i) { play(CMove(from: sel, to: i)); return }
        if let p = board.sq[i], p.white {
            selected = i
            targets = board.legal(true).filter { $0.from == i }.map { $0.to }
        } else { selected = nil; targets = [] }
    }

    private func play(_ m: CMove) {
        board = board.applying(m); last = m; selected = nil; targets = []; moves += 1
        Sound.shared.play(.select)
        if checkEnd(whiteToMove: false) { return }
        thinking = true
        let b = board, lv = level
        Task {
            let mv = await Task.detached { ChessAI.best(b, white: false, level: lv) }.value
            await MainActor.run {
                thinking = false
                if result != nil { return }
                if let mv = mv { board = board.applying(mv); last = mv; moves += 1; Sound.shared.play(.tap) }
                _ = checkEnd(whiteToMove: true)
            }
        }
    }

    private func checkEnd(whiteToMove: Bool) -> Bool {
        if board.legal(whiteToMove).isEmpty {
            if board.inCheck(whiteToMove) { finish(whiteToMove ? 1 : 0) } else { finish(2) }
            return true
        }
        if moves >= 160 { finish(2); return true }
        return false
    }

    /// 0 Sieg, 1 Niederlage, 2 Remis
    private func finish(_ outcome: Int) {
        guard result == nil else { return }
        let xp = outcome == 0 ? 60 : (outcome == 2 ? 25 : 10)
        s.addXP(xp)
        result = (outcome == 0 ? "Schachmatt, du gewinnst!" : (outcome == 2 ? "Remis." : "Die KI gewinnt.")) + " +\(xp) XP"
        Sound.shared.play(outcome == 1 ? .fail : .success)
        Feedback.notify(outcome == 1 ? .error : .success)
    }
}

struct Puzzle { let fen: String; let title: String }
enum Puzzles {
    static let all = [
        Puzzle(fen: "6k1/5ppp/8/8/8/8/5PPP/R5K1", title: "Grundreihenmatt"),
        Puzzle(fen: "7k/8/6K1/8/8/8/8/Q7", title: "Dame und König"),
        Puzzle(fen: "k7/8/1K6/8/8/8/8/7R", title: "Turm und König"),
        Puzzle(fen: "6rk/6pp/8/6N1/8/8/8/6K1", title: "Erstickendes Matt")
    ]
}

struct PuzzleView: View {
    @EnvironmentObject var s: Store
    @Environment(\.dismiss) private var dismiss
    @State private var idx = 0
    @State private var board = CBoard.fen(Puzzles.all[0].fen)
    @State private var selected: Int?
    @State private var targets: [Int] = []
    @State private var msg = ""
    @State private var solved = false

    var body: some View {
        ZStack {
            BG()
            VStack(spacing: 16) {
                HStack {
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).foregroundColor(.gray).padding(8) }
                    Spacer()
                    Text("Matt in 1").font(.title2.bold())
                    Spacer()
                    Color.clear.frame(width: 36, height: 36)
                }
                Text("\(Puzzles.all[idx].title) | Rätsel \(idx + 1) von \(Puzzles.all.count)").foregroundColor(.gray)
                ChessBoardView(board: board, selected: selected, targets: targets, last: nil) { tap($0) }
                Text(msg.isEmpty ? "Weiß am Zug. Setze matt in einem Zug." : msg).foregroundColor(solved ? Theme.cyan : .gray).multilineTextAlignment(.center)
                if solved {
                    PrimaryButton(title: idx + 1 < Puzzles.all.count ? "Nächstes Rätsel" : "Von vorn", icon: "chevron.right") { next() }
                }
                Spacer()
            }
            .padding(20)
        }
    }

    private func load() {
        board = CBoard.fen(Puzzles.all[idx].fen); selected = nil; targets = []; msg = ""; solved = false
    }

    private func next() { idx = (idx + 1) % Puzzles.all.count; load() }

    private func tap(_ i: Int) {
        guard !solved else { return }
        if let sel = selected, targets.contains(i) {
            let nb = board.applying(CMove(from: sel, to: i))
            if nb.inCheck(false) && nb.legal(false).isEmpty {
                board = nb; selected = nil; targets = []; solved = true
                let first = !s.puzzleDone.contains(idx)
                if first { s.puzzleDone.append(idx); s.addXP(25) }
                msg = first ? "Schachmatt! +25 XP" : "Schachmatt!"
                Sound.shared.play(.success); Feedback.notify(.success)
            } else {
                msg = "Das ist nicht matt. Versuch es nochmal."
                Sound.shared.play(.fail); Feedback.notify(.error)
                selected = nil; targets = []
            }
            return
        }
        if let p = board.sq[i], p.white {
            selected = i
            targets = board.legal(true).filter { $0.from == i }.map { $0.to }
        } else { selected = nil; targets = [] }
    }
}
