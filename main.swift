import AppKit

// MARK: - Todo storage

struct Todo: Codable {
    var text: String
    var done: Bool
    var created: Date

    init(text: String, done: Bool) { self.text = text; self.done = done; created = Date() }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        text = try c.decode(String.self, forKey: .text)
        done = try c.decode(Bool.self, forKey: .done)
        created = try c.decodeIfPresent(Date.self, forKey: .created) ?? Date()
    }
}

final class TodoStore {
    private(set) var items: [Todo] = []
    private let url: URL?
    var onComplete: (() -> Void)?

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MacPet", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("todos.json")
        self.url = url
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Todo].self, from: data) {
            items = decoded
        }
    }

    /// In-memory store for --preview; never touches disk.
    init(preview: [Todo]) { items = preview; url = nil }

    var openCount: Int { items.filter { !$0.done }.count }

    func add(_ text: String) { items.append(Todo(text: text, done: false)); save() }
    func toggle(_ i: Int) {
        items[i].done.toggle(); save()
        if items[i].done { onComplete?() }
    }
    func remove(_ i: Int) { items.remove(at: i); save() }

    private func save() {
        guard let url else { return }
        if let data = try? JSONEncoder().encode(items) { try? data.write(to: url, options: .atomic) }
    }
}

// MARK: - Palette

enum Pal {
    static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(calibratedRed: r, green: g, blue: b, alpha: 1) }
    static let pink = rgb(1.0, 0.62, 0.80)
    static let pinkDark = rgb(0.78, 0.30, 0.55)
    static let ink = rgb(0.20, 0.08, 0.15)
    static let outline = rgb(0.22, 0.12, 0.18)
    static let blush = rgb(1.0, 0.42, 0.62)
    static let tear = rgb(0.55, 0.78, 1.0)
    static let bark = rgb(0.50, 0.32, 0.20)
    static let barkDark = rgb(0.34, 0.21, 0.13)
    static let barkLight = rgb(0.64, 0.44, 0.28)
    static let leaf = rgb(0.40, 0.72, 0.42)
    static let leafDark = rgb(0.24, 0.52, 0.32)
    static let leafLight = rgb(0.64, 0.88, 0.56)
    static let bloom = rgb(1.0, 0.72, 0.84)
    static let wood = rgb(0.60, 0.41, 0.26)
    static let woodGrain = rgb(0.53, 0.35, 0.22)
    static let woodInset = rgb(0.44, 0.28, 0.17)
    static let cream = rgb(1.0, 0.95, 0.86)
    static let creamDim = rgb(0.86, 0.74, 0.60)
}

// MARK: - Pixel font (3x5)

enum PixelFont {
    static let glyphs: [Character: [String]] = {
        let raw: [Character: String] = [
            "A": ".#. #.# ### #.# #.#", "B": "##. #.# ##. #.# ##.", "C": ".## #.. #.. #.. .##",
            "D": "##. #.# #.# #.# ##.", "E": "### #.. ##. #.. ###", "F": "### #.. ##. #.. #..",
            "G": ".## #.. #.# #.# .##", "H": "#.# #.# ### #.# #.#", "I": "### .#. .#. .#. ###",
            "J": "..# ..# ..# #.# .#.", "K": "#.# #.# ##. #.# #.#", "L": "#.. #.. #.. #.. ###",
            "M": "#.# ### ### #.# #.#", "N": "##. #.# #.# #.# #.#", "O": ".#. #.# #.# #.# .#.",
            "P": "##. #.# ##. #.. #..", "Q": ".#. #.# #.# ##. .##", "R": "##. #.# ##. #.# #.#",
            "S": ".## #.. .#. ..# ##.", "T": "### .#. .#. .#. .#.", "U": "#.# #.# #.# #.# ###",
            "V": "#.# #.# #.# #.# .#.", "W": "#.# #.# ### ### #.#", "X": "#.# #.# .#. #.# #.#",
            "Y": "#.# #.# .#. .#. .#.", "Z": "### ..# .#. #.. ###",
            "0": "### #.# #.# #.# ###", "1": ".#. ##. .#. .#. ###", "2": "##. ..# .#. #.. ###",
            "3": "##. ..# .#. ..# ##.", "4": "#.# #.# ### ..# ..#", "5": "### #.. ##. ..# ##.",
            "6": ".## #.. ### #.# ###", "7": "### ..# .#. .#. .#.", "8": "### #.# ### #.# ###",
            "9": "### #.# ### ..# ##.",
            ".": "... ... ... ... .#.", ",": "... ... ... .#. #..", "!": ".#. .#. .#. ... .#.",
            "?": "##. ..# .#. ... .#.", "-": "... ... ### ... ...", "'": ".#. .#. ... ... ...",
            ":": "... .#. ... .#. ...", "/": "..# ..# .#. #.. #..", "+": "... .#. ### .#. ...",
            "(": ".#. #.. #.. #.. .#.", ")": ".#. ..# ..# ..# .#.", "&": ".#. #.# .#. #.# .##",
            "#": "#.# ### #.# ### #.#", "_": "... ... ... ... ###", ">": "#.. .#. ..# .#. #..",
            "<": "..# .#. #.. .#. ..#", "=": "... ### ... ### ...", "\"": "#.# #.# ... ... ...",
            "*": "... #.# .#. #.# ...", "%": "#.. ..# .#. #.. ..#", "@": "### #.# #.# #.. ###",
        ]
        return raw.mapValues { $0.split(separator: " ").map(String.init) }
    }()

    static func width(_ t: String, _ s: CGFloat) -> CGFloat {
        let n = t.uppercased().count
        return n == 0 ? 0 : CGFloat(n) * 4 * s - s
    }

    /// Draws at a top-left origin; expects a flipped (y-down) context.
    static func draw(_ t: String, x: CGFloat, y: CGFloat, s: CGFloat, color: NSColor) {
        color.setFill()
        var cx = x
        for ch in t.uppercased() {
            if ch != " ", let g = glyphs[ch] ?? glyphs["?"] {
                for (r, row) in g.enumerated() {
                    for (c, b) in row.enumerated() where b == "#" {
                        NSRect(x: cx + CGFloat(c) * s, y: y + CGFloat(r) * s, width: s, height: s).fill()
                    }
                }
            }
            cx += 4 * s
        }
    }

    static func fit(_ t: String, chars: Int) -> String {
        t.count <= chars ? t : String(t.prefix(max(0, chars - 2))) + ".."
    }
}

// MARK: - To-do board (grows out of the bonsai)

final class PanelView: NSView {
    let store: TodoStore
    var stage = 0
    var trunkX: CGFloat = PanelView.W / 2
    var draft = ""
    var scroll = 0
    var cursorOn = true
    var onClose: (() -> Void)?
    var onChange: (() -> Void)?

    static let W: CGFloat = 280
    static let maxRows = 8
    let fs: CGFloat = 2
    let rowH: CGFloat = 18
    let p: CGFloat = 4 // chunky pixel for wood and leaves

    init(store: TodoStore) { self.store = store; super.init(frame: .zero) }
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    var visibleRows: Int { min(max(store.items.count, 1), PanelView.maxRows) }
    let boardTop: CGFloat = 16
    var listTop: CGFloat { boardTop + 44 }
    var inputTop: CGFloat { listTop + CGFloat(visibleRows) * rowH + 6 }
    var boardBottom: CGFloat { inputTop + 22 + 14 }
    var totalHeight: CGFloat { boardBottom + 24 }

    private func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: NSColor) {
        c.setFill(); NSRect(x: x, y: y, width: w, height: h).fill()
    }

    private func leafPad(cx: CGFloat, y: CGFloat, hw: Int, seed: Int) {
        for i in -(hw - 1)...(hw - 1) { box(cx + CGFloat(i) * p - p / 2, y - p, p, p, Pal.leafLight) }
        for i in -hw...hw { box(cx + CGFloat(i) * p - p / 2, y, p, p, Pal.leaf) }
        for i in -(hw - 1)...(hw - 1) { box(cx + CGFloat(i) * p - p / 2, y + p, p, p, Pal.leafDark) }
        box(cx - CGFloat(hw) * p - p / 2, y, p, p, Pal.leafDark)
        box(cx + CGFloat(hw) * p - p / 2, y, p, p, Pal.leafDark)
        if stage >= 5 {
            box(cx - p - p / 2, y - p, p, p, Pal.bloom)
            box(cx + CGFloat((seed % 3) + 1) * p - p / 2, y, p, p, Pal.bloom)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.current?.cgContext.setShouldAntialias(false)
        let W = bounds.width

        // trunk down to the pet's tree
        let tx = (trunkX / p).rounded() * p
        var y = boardBottom - p
        while y < bounds.height {
            box(tx - p, y, p, p, Pal.barkLight)
            box(tx, y, p, p, Pal.bark)
            box(tx + p, y, p, p, Pal.barkDark)
            y += p
        }

        // board
        box(8, boardTop, W - 16, boardBottom - boardTop, Pal.wood)
        var gy = boardTop + 10
        var n = 0
        while gy < boardBottom - 8 {
            box(18 + CGFloat(n % 3) * 24, gy, W * 0.35, 2, Pal.woodGrain)
            box(W * 0.55 + CGFloat(n % 2) * 18, gy + 6, W * 0.25, 2, Pal.woodGrain)
            gy += 14; n += 1
        }
        box(8, boardTop, W - 16, p, Pal.barkDark)
        box(8, boardBottom - p, W - 16, p, Pal.barkDark)
        box(8, boardTop, p, boardBottom - boardTop, Pal.barkDark)
        box(W - 8 - p, boardTop, p, boardBottom - boardTop, Pal.barkDark)

        // foliage draped over the board
        leafPad(cx: W * 0.17, y: boardTop - 4, hw: 5, seed: 1)
        leafPad(cx: W * 0.52, y: boardTop - 8, hw: 7, seed: 2)
        leafPad(cx: W * 0.85, y: boardTop - 4, hw: 4, seed: 3)
        leafPad(cx: 10, y: boardTop + (boardBottom - boardTop) * 0.55, hw: 2, seed: 4)
        leafPad(cx: W - 10, y: boardTop + (boardBottom - boardTop) * 0.35, hw: 2, seed: 5)

        // header
        PixelFont.draw("TO-DO", x: 22, y: boardTop + 14, s: 3, color: Pal.cream)
        let open = store.openCount
        let status = open == 0 ? "ALL DONE!" : "\(open) LEFT"
        PixelFont.draw(status, x: W - 22 - PixelFont.width(status, fs), y: boardTop + 18, s: fs, color: Pal.creamDim)
        box(20, listTop - 8, W - 40, 2, Pal.woodGrain)

        // rows
        let maxChars = Int((W - 40 - 60) / (4 * fs))
        if store.items.isEmpty {
            PixelFont.draw("NOTHING TO DO :)", x: 22, y: listTop + 2, s: fs, color: Pal.creamDim)
        }
        for (row, i) in visibleIndices.enumerated() {
            let item = store.items[i]
            let ry = listTop + CGFloat(row) * rowH
            box(20, ry, 12, 12, Pal.barkDark)
            box(22, ry + 2, 8, 8, item.done ? Pal.leafLight : Pal.cream)
            if item.done {
                for (dx, dy) in [(0, 4), (2, 6), (4, 4), (6, 2)] as [(CGFloat, CGFloat)] {
                    box(22 + dx, ry + dy, 2, 2, Pal.leafDark)
                }
            }
            let text = PixelFont.fit(item.text, chars: maxChars)
            PixelFont.draw(text, x: 40, y: ry + 1, s: fs, color: item.done ? Pal.creamDim : Pal.cream)
            if item.done { box(38, ry + 5, PixelFont.width(text, fs) + 4, 2, Pal.creamDim) }
            PixelFont.draw("X", x: W - 32, y: ry + 1, s: fs, color: Pal.bloom)
        }
        if store.items.count > PanelView.maxRows {
            let more = "\(scroll + 1)-\(scroll + visibleRows)/\(store.items.count)"
            PixelFont.draw(more, x: W - 22 - PixelFont.width(more, 1.5), y: listTop - 18, s: 1.5, color: Pal.creamDim)
        }

        // input
        box(18, inputTop, W - 36, 22, Pal.barkDark)
        box(20, inputTop + 2, W - 40, 18, Pal.woodInset)
        let inputChars = Int((W - 56) / (4 * fs))
        if draft.isEmpty {
            PixelFont.draw("TYPE A TASK + ENTER", x: 26, y: inputTop + 6, s: fs, color: Pal.creamDim)
        }
        let shown = draft.count > inputChars ? String(draft.suffix(inputChars)) : draft
        PixelFont.draw(shown, x: 26, y: inputTop + 6, s: fs, color: Pal.cream)
        if cursorOn {
            box(26 + PixelFont.width(shown, fs) + (shown.isEmpty ? 0 : 2), inputTop + 5, 2, 12, Pal.cream)
        }
    }

    var visibleIndices: Range<Int> {
        let lo = min(scroll, max(0, store.items.count - PanelView.maxRows))
        return lo..<min(store.items.count, lo + PanelView.maxRows)
    }

    private func changed() { needsDisplay = true; onChange?() }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        window?.makeFirstResponder(self)
        for (row, i) in visibleIndices.enumerated() {
            let ry = listTop + CGFloat(row) * rowH - 3
            guard pt.y >= ry && pt.y < ry + rowH else { continue }
            if pt.x >= bounds.width - 44 { store.remove(i) } else { store.toggle(i) }
            scroll = min(scroll, max(0, store.items.count - PanelView.maxRows))
            changed(); return
        }
    }

    override func scrollWheel(with e: NSEvent) {
        let maxScroll = max(0, store.items.count - PanelView.maxRows)
        if e.scrollingDeltaY < 0 { scroll = min(maxScroll, scroll + 1) }
        else if e.scrollingDeltaY > 0 { scroll = max(0, scroll - 1) }
        needsDisplay = true
    }

    override func keyDown(with e: NSEvent) {
        if e.modifierFlags.contains(.command) {
            if e.charactersIgnoringModifiers == "v", let s = NSPasteboard.general.string(forType: .string) {
                draft += s.replacingOccurrences(of: "\n", with: " ")
            } else if e.charactersIgnoringModifiers == "w" { onClose?() }
            needsDisplay = true; return
        }
        switch e.keyCode {
        case 53: onClose?()
        case 36, 76:
            let t = draft.trimmingCharacters(in: .whitespaces)
            if !t.isEmpty {
                store.add(t); draft = ""
                scroll = max(0, store.items.count - PanelView.maxRows)
                changed()
            }
        case 51: if !draft.isEmpty { draft.removeLast() }
        default:
            if let c = e.characters, !c.isEmpty,
               c.unicodeScalars.allSatisfy({ $0.value >= 32 && $0.value != 127 && $0.value < 0xF700 }) {
                draft += c
            }
        }
        cursorOn = true
        needsDisplay = true
    }
}

final class PanelWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

// MARK: - Pet

final class PetView: NSView {
    var facingRight = true
    var phase: CGFloat = 0   // walk cycle
    var time: CGFloat = 0    // always ticking, drives idle animation
    var walking = true
    var sleeping = false
    var treeStage = 0
    var blinkTicks = 0
    var glance = 0           // eyes look -1 / 0 / +1
    var hopTicks = 0
    var hearts: [CGFloat] = []
    var onClick: (() -> Void)?

    static let px: CGFloat = 5
    static let maxTreeStage = 6
    static let hopLength = 22
    static let colors: [Character: NSColor] = ["P": Pal.pink, "O": Pal.outline, "G": Pal.leaf, "g": Pal.leafDark, "L": Pal.leafLight]

    /// 0 happy, 1 meh, 2 sad, 3 crying. Gets sadder as the tree grows.
    var mood: Int { [0, 0, 1, 1, 2, 2, 3][min(treeStage, 6)] }

    static let body = [
        "..OOOO..........",
        ".OLLGGO.........",
        "OLGGGGGOOOOO....",
        "OGGgGGOPPPPPOO..",
        "OgGGgOPPPPPPPPO.",
        ".OgOPPPPPPPPPPPO",
        ".OPPPPPPPPPPPPPO",
        "OPPPPPPPPPPPPPPO",
        "OPPPPPPPPPPPPPPO",
        ".OPPPPPPPPPPPPO.",
        "..OOOOOOOOOOOO..",
    ]
    static let legsA = "..OO......OO...."
    static let legsB = "...OO....OO....."
    static let sleep = [
        "..OOOO..........",
        ".OLGGGOOOOOOO...",
        "OgGGgOPPPPPPPOO.",
        "OGgOPPPPPPPPPPPO",
        "OPPPPPPPPPPPPPPO",
        ".OOOOOOOOOOOOOO.",
    ]

    /// Where the bonsai sprouts from the leafy cap, in view x (cap sits at the back).
    var treeX: CGFloat { sleeping || facingRight ? 25 : 65 }

    /// Height (in view points) of the top of the head tree, so the board can grow from it.
    var treeTopY: CGFloat {
        let base = sleeping ? CGFloat(PetView.sleep.count) * PetView.px : PetView.px * CGFloat(PetView.body.count + 1)
        return base + (treeStage == 0 ? 12 : CGFloat(treeStage + 3) * 4)
    }

    private func drawTree(centerX: CGFloat, baseY: CGFloat) {
        let tp: CGFloat = 4
        func dot(_ dx: Int, _ dy: Int, _ c: NSColor) {
            c.setFill()
            NSRect(x: centerX + CGFloat(dx) * tp - tp / 2, y: baseY + CGFloat(dy) * tp, width: tp, height: tp).fill()
        }
        let s = treeStage
        if s == 0 {
            let flick = sin(time * 0.05) > 0.6 ? 1 : 0
            dot(0, 0, Pal.leafDark); dot(0, 1, Pal.leaf); dot(-1, 1 + flick, Pal.leaf); dot(1, 2, Pal.leaf)
            return
        }
        let lean = [0, 0, 1, 1, 0, -1, -1, 0, 0]
        let h = s + 1
        for y in 0..<h { dot(lean[y], y, Pal.bark) }
        if s >= 4 { dot(-1, 0, Pal.bark); dot(1, 0, Pal.bark) }

        let pads: [[(Int, Int, Int)]] = [
            [],
            [(2, 0, 1)],
            [(3, 0, 2)],
            [(4, 0, 2), (2, -3, 1)],
            [(5, 0, 3), (2, -3, 2), (3, 3, 1)],
            [(6, 0, 3), (2, -3, 2), (4, 3, 2)],
            [(7, 0, 3), (2, -4, 2), (4, 4, 2)],
        ]
        for (y, dx, hw) in pads[s] {
            let sway = Int((sin(time * 0.03 + CGFloat(y)) * 0.8).rounded())
            let tx = lean[min(y, lean.count - 1)], cx = tx - dx + sway
            if cx != tx { for x in min(tx, cx)...max(tx, cx) { dot(x, y - 1, Pal.bark) } }
            for x in -hw...hw { dot(cx + x, y, Pal.leaf) }
            if hw > 0 { for x in -(hw - 1)...(hw - 1) { dot(cx + x, y + 1, Pal.leafLight) } }
            dot(cx - hw, y, Pal.leafDark); dot(cx + hw, y, Pal.leafDark)
            if s >= 5 && hw >= 2 { dot(cx - 1, y + 1, Pal.bloom); dot(cx + hw - 1, y, Pal.bloom) }
        }
    }

    private func drawSprite(_ rows: [String], originY: CGFloat) {
        let px = PetView.px
        for (r, row) in rows.enumerated() {
            let y = originY + CGFloat(rows.count - 1 - r) * px
            for (c, ch) in row.enumerated() {
                guard let color = PetView.colors[ch] else { continue }
                color.setFill()
                NSRect(x: 5 + CGFloat(c) * px, y: y, width: px, height: px).fill()
            }
        }
    }

    private func drawFace(originY: CGFloat) {
        let px = PetView.px, rows = PetView.body.count
        func cellX(_ c: Int) -> CGFloat { 5 + CGFloat(c) * px }
        func cellY(_ r: Int) -> CGFloat { originY + CGFloat(rows - 1 - r) * px }
        func cell(_ c: Int, _ r: Int, _ color: NSColor) {
            color.setFill(); NSRect(x: cellX(c), y: cellY(r), width: px, height: px).fill()
        }
        let g = glance
        // big round white eyes with dark pupils
        for c in [7, 11] {
            if blinkTicks > 0 {
                cell(c, 7, Pal.outline); cell(c + 1, 7, Pal.outline)
            } else {
                for (dc, dr) in [(0, 0), (1, 0), (0, 1), (1, 1)] { cell(c + dc, 6 + dr, .white) }
                let pr = mood >= 2 ? 7 : 6           // sad pupils look down
                cell(c + (g < 0 ? 0 : 1), pr, Pal.outline)
                if mood == 3 { Pal.tear.setFill(); NSRect(x: cellX(c), y: cellY(7), width: px, height: 2).fill() }
            }
        }
        cell(6, 8, Pal.blush); cell(13, 8, Pal.blush)

        switch mood {
        case 0: cell(9, 8, Pal.blush); cell(10, 8, Pal.blush); cell(8, 8, Pal.outline); cell(11, 8, Pal.outline)
                cell(9, 9, Pal.outline); cell(10, 9, Pal.outline)
        case 1: cell(9, 8, Pal.blush); cell(10, 8, Pal.blush)
        default:
            cell(9, 8, Pal.outline); cell(10, 8, Pal.outline); cell(8, 9, Pal.outline); cell(11, 9, Pal.outline)
            if mood == 3 && Int(time / 8) % 2 == 0 { cell(9, 9, Pal.outline); cell(10, 9, Pal.outline) }
        }
        if mood >= 2 { // worried brows
            cell(7, 5, Pal.outline); cell(8, 4, Pal.outline)
            cell(12, 5, Pal.outline); cell(11, 4, Pal.outline)
        }
        if mood == 3 { // streaming tears
            for c in [7, 12] {
                for i in 0..<2 {
                    let k = (time * 0.9 + CGFloat(i) * 22).truncatingRemainder(dividingBy: 44)
                    Pal.tear.withAlphaComponent(max(0, 1 - k / 50)).setFill()
                    NSRect(x: cellX(c) + 1, y: cellY(7) - 4 - k, width: 3, height: 4).fill()
                }
            }
        } else if treeStage == 5 { // nervous sweat
            let k = (time * 0.4).truncatingRemainder(dividingBy: 30)
            Pal.tear.withAlphaComponent(1 - k / 30).setFill()
            NSRect(x: cellX(14), y: cellY(3) - k, width: 4, height: 5).fill()
        }
    }

    private func drawHearts() {
        let shape = ["##.##", "#####", ".###.", "..#.."]
        for age in hearts {
            Pal.blush.withAlphaComponent(max(0, 1 - age / 60)).setFill()
            for (r, row) in shape.enumerated() {
                for (c, ch) in row.enumerated() where ch == "#" {
                    NSRect(x: 56 + CGFloat(c) * 3 + sin(age * 0.2) * 3, y: 58 + age + CGFloat(3 - r) * 3,
                           width: 3, height: 3).fill()
                }
            }
        }
    }

    /// Squash and stretch around the feet so it looks squishy.
    private func squish(_ ctx: CGContext, _ amount: CGFloat) {
        let sx = 1 + amount, sy = 1 / sx
        ctx.translateBy(x: 45, y: 0); ctx.scaleBy(x: sx, y: sy); ctx.translateBy(x: -45, y: 0)
    }

    override func draw(_ dirtyRect: NSRect) {
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        let px = PetView.px

        if sleeping {
            ctx.saveGState()
            squish(ctx, 0.06 * sin(phase) + 0.04)
            drawSprite(PetView.sleep, originY: 0)
            for c in [8, 9, 12, 13] { // closed happy eyes
                Pal.ink.setFill(); NSRect(x: 5 + CGFloat(c) * px, y: 2 * px, width: px, height: px).fill()
            }
            for c in [7, 14] {
                Pal.blush.setFill(); NSRect(x: 5 + CGFloat(c) * px, y: px, width: px, height: px).fill()
            }
            drawTree(centerX: 25, baseY: CGFloat(PetView.sleep.count) * px)
            ctx.restoreGState()
            let zs: [(CGFloat, CGFloat)] = [(0, 0), (1.3, 1)]
            for (i, (offset, big)) in zs.enumerated() {
                let t = (phase / 3 + offset).truncatingRemainder(dividingBy: 2.6)
                let s: CGFloat = big > 0 ? 3 : 2
                let zx = 66 + t * 6 + CGFloat(i) * 4, zy = 34 + t * 10
                Pal.pinkDark.withAlphaComponent(max(0, 1 - t / 2.6)).setFill()
                NSRect(x: zx, y: zy + 2 * s, width: 3 * s, height: s).fill()
                NSRect(x: zx + s, y: zy + s, width: s, height: s).fill()
                NSRect(x: zx, y: zy, width: 3 * s, height: s).fill()
            }
            drawHearts()
            return
        }

        let hopT = CGFloat(PetView.hopLength - hopTicks) / CGFloat(PetView.hopLength)
        let hop = hopTicks > 0 ? sin(.pi * hopT) * 18 : 0
        ctx.saveGState()
        if !facingRight { ctx.translateBy(x: bounds.width, y: 0); ctx.scaleBy(x: -1, y: 1) }
        ctx.translateBy(x: 0, y: hop)
        let step = walking && Int(phase / 1.5) % 2 == 1
        drawSprite([step && hop == 0 ? PetView.legsB : PetView.legsA], originY: 0)
        let slump = CGFloat(mood) * 0.03
        let wobble = walking ? 0.10 * sin(phase / 1.5 * .pi) : 0.03 * sin(time * 0.08)
        let launch: CGFloat = hopTicks > 0 ? (hopT < 0.15 || hopT > 0.85 ? 0.12 : -0.10) : 0
        squish(ctx, wobble + slump + launch)
        drawSprite(PetView.body, originY: px)
        drawFace(originY: px)
        drawTree(centerX: 25, baseY: px * CGFloat(PetView.body.count + 1))
        ctx.restoreGState()
        drawHearts()
    }

    override func mouseUp(with event: NSEvent) { onClick?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func menu(for event: NSEvent) -> NSMenu? {
        let m = NSMenu()
        m.addItem(withTitle: "Quit Mac Pet", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        return m
    }
}

final class PetWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: PetWindow!
    var panel: PanelWindow!
    let pet = PetView(frame: NSRect(x: 0, y: 0, width: 90, height: 170))
    let store = TodoStore()
    lazy var board = PanelView(store: store)
    var outsideClick: Any?
    var x: CGFloat = 200
    var dir: CGFloat = 1
    var pauseTicks = 0

    func applicationDidFinishLaunching(_ n: Notification) {
        window = PetWindow(contentRect: pet.frame, styleMask: .borderless, backing: .buffered, defer: false)
        configure(window)
        window.contentView = pet
        window.orderFrontRegardless()

        panel = PanelWindow(contentRect: NSRect(x: 0, y: 0, width: PanelView.W, height: 200),
                            styleMask: .borderless, backing: .buffered, defer: false)
        configure(panel)
        panel.contentView = board
        board.onClose = { [weak self] in self?.hideBoard() }
        board.onChange = { [weak self] in self?.positionBoard() }

        pet.onClick = { [weak self] in self?.toggleBoard() }
        store.onComplete = { [weak self] in
            guard let pet = self?.pet else { return }
            pet.hopTicks = PetView.hopLength
            pet.hearts.append(0)
        }
        Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.tick() }
    }

    private func configure(_ w: NSWindow) {
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.level = .floating
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
    }

    func toggleBoard() { panel.isVisible ? hideBoard() : showBoard() }

    func showBoard() {
        positionBoard()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(board)
        outsideClick = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.hideBoard()
        }
    }

    func hideBoard() {
        panel.orderOut(nil)
        if let m = outsideClick { NSEvent.removeMonitor(m); outsideClick = nil }
    }

    func positionBoard() {
        board.stage = pet.treeStage
        let W = PanelView.W, H = board.totalHeight
        let area = (window.screen ?? NSScreen.main!).visibleFrame
        let petCenter = window.frame.minX + pet.treeX
        let bx = min(max(petCenter - W / 2, area.minX), area.maxX - W)
        board.trunkX = petCenter - bx
        panel.setFrame(NSRect(x: bx, y: window.frame.minY + pet.treeTopY - 4, width: W, height: H), display: true)
        board.needsDisplay = true
    }

    func tick() {
        guard let screen = NSScreen.main else { return }
        let area = screen.visibleFrame
        pet.time += 1
        let open = store.openCount
        pet.sleeping = open == 0
        pet.treeStage = min(open, PetView.maxTreeStage)
        let speed: CGFloat = [1.4, 1.4, 1.2, 1.0, 0.8, 0.6, 0.45][pet.treeStage]
        if pet.hopTicks > 0 { pet.hopTicks -= 1 }
        pet.hearts = pet.hearts.map { $0 + 1 }.filter { $0 < 60 }

        if pet.sleeping {
            pet.walking = false
            pet.phase += 0.04
        } else if panel.isVisible || pauseTicks > 0 {
            if pauseTicks > 0 { pauseTicks -= 1 }
            pet.walking = false
        } else {
            pet.walking = true
            x += dir * speed
            pet.phase += 0.25 * speed / 1.2
            if x < area.minX { x = area.minX; dir = 1 }
            if x > area.maxX - pet.frame.width { x = area.maxX - pet.frame.width; dir = -1 }
            if Int.random(in: 0..<(400 - pet.treeStage * 40)) == 0 { pauseTicks = Int.random(in: 60...240) }
            if Int.random(in: 0..<600) == 0 { dir = -dir }
            if pet.mood == 0 && pet.hopTicks == 0 && Int.random(in: 0..<250) == 0 { pet.hopTicks = PetView.hopLength }
        }
        if pet.blinkTicks > 0 { pet.blinkTicks -= 1 } else if Int.random(in: 0..<200) == 0 { pet.blinkTicks = 8 }
        if Int.random(in: 0..<150) == 0 { pet.glance = Int.random(in: -1...1) }
        pet.facingRight = dir > 0
        window.setFrameOrigin(NSPoint(x: x, y: area.minY))
        if panel.isVisible {
            positionBoard()
            if Int(pet.time) % 30 == 0 { board.cursorOn.toggle() }
        }
        pet.needsDisplay = true
    }
}

// MARK: - Preview

/// `./MacPet --preview out.png` renders every tree stage plus the to-do board, then exits.
func renderPreview(to out: String) {
    let cell = NSSize(width: 90, height: 170), scale: CGFloat = 2
    let frames: [(Int, Bool)] = (0...PetView.maxTreeStage).map { ($0, false) } + [(0, true)]
    let boardStore = TodoStore(preview: [
        Todo(text: "Water the bonsai", done: true), Todo(text: "Finish essay draft", done: false),
        Todo(text: "Email tutor about lab", done: false), Todo(text: "Buy groceries", done: false),
    ])
    let board = PanelView(store: boardStore)
    board.stage = 3
    let boardSize = NSSize(width: PanelView.W, height: board.totalHeight)
    let width = cell.width * CGFloat(frames.count) + boardSize.width + 20
    let height = max(cell.height, boardSize.height + 10)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: scale, y: scale)
    NSColor(calibratedWhite: 0.96, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()
    for (n, (stage, sleeping)) in frames.enumerated() {
        let v = PetView(frame: NSRect(origin: .zero, size: cell))
        v.treeStage = stage; v.sleeping = sleeping; v.walking = false; v.phase = 0.6; v.time = 12
        ctx.saveGState(); ctx.translateBy(x: CGFloat(n) * cell.width, y: 0)
        v.draw(v.bounds)
        // labels, drawn in a flipped frame so the pixel font reads upright
        ctx.translateBy(x: 0, y: cell.height); ctx.scaleBy(x: 1, y: -1)
        let label = sleeping ? "ASLEEP" : "\(stage) TASK\(stage == 1 ? "" : "S")"
        PixelFont.draw(label, x: 4, y: 4, s: 1.5, color: .gray)
        ctx.restoreGState()
    }
    ctx.saveGState()
    ctx.translateBy(x: cell.width * CGFloat(frames.count) + 20, y: height)
    ctx.scaleBy(x: 1, y: -1)
    board.frame = NSRect(origin: .zero, size: boardSize)
    board.draw(board.bounds)
    ctx.restoreGState()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
    print("Wrote \(out)")
}

if let i = CommandLine.arguments.firstIndex(of: "--preview") {
    renderPreview(to: CommandLine.arguments.count > i + 1 ? CommandLine.arguments[i + 1] : "preview.png")
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
