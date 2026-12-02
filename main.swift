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
    static let outline = rgb(0.66, 0.47, 0.40)   // soft cocoa line
    static let eye = rgb(0.42, 0.28, 0.26)
    static let eyeSoft = rgb(0.70, 0.55, 0.52)
    static let nose = rgb(1.0, 0.62, 0.74)
    static let belly = rgb(1.0, 0.99, 0.97)
    static let blush = rgb(1.0, 0.42, 0.62)
    static let tear = rgb(0.55, 0.78, 1.0)
    static let fur = rgb(1.0, 0.89, 0.77)
    static let furShade = rgb(0.97, 0.80, 0.66)
    static let dust = rgb(0.75, 0.70, 0.66)
    static let earPink = rgb(1.0, 0.84, 0.86)
    static let carrot = rgb(1.0, 0.56, 0.18)
    static let carrotDark = rgb(0.90, 0.45, 0.16)
    static let carrotLine = rgb(0.72, 0.33, 0.16)
    static let leafLine = rgb(0.22, 0.45, 0.28)
    static let carrotLight = rgb(1.0, 0.76, 0.45)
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

// MARK: - Todo list UI

final class TodoViewController: NSViewController {
    let store: TodoStore
    private let stack = NSStackView()
    private let field = NSTextField()

    init(store: TodoStore) { self.store = store; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 340))

        let title = NSTextField(labelWithString: "To-do")
        title.font = .boldSystemFont(ofSize: 15)

        field.placeholderString = "Add a task and press Return"
        field.target = self
        field.action = #selector(addItem)

        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6

        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(stack)

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.documentView = doc

        for v in [title, field, scroll] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(v)
        }
        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: root.topAnchor, constant: 12),
            title.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 12),
            field.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 8),
            field.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 12),
            field.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -12),
            scroll.topAnchor.constraint(equalTo: field.bottomAnchor, constant: 8),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 12),
            scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -12),
            scroll.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -12),
            doc.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            doc.trailingAnchor.constraint(equalTo: scroll.contentView.trailingAnchor),
            doc.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            stack.topAnchor.constraint(equalTo: doc.topAnchor),
            stack.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
        ])
        view = root
        reload()
    }

    func reload() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if store.items.isEmpty {
            stack.addArrangedSubview(NSTextField(labelWithString: "Nothing to do. Nice!"))
        }
        for (i, item) in store.items.enumerated() {
            let check = NSButton(checkboxWithTitle: item.text, target: self, action: #selector(toggle(_:)))
            check.state = item.done ? .on : .off
            check.tag = i
            if item.done {
                check.attributedTitle = NSAttributedString(string: item.text, attributes: [
                    .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                    .foregroundColor: NSColor.secondaryLabelColor])
            }
            let del = NSButton(title: "✕", target: self, action: #selector(remove(_:)))
            del.bezelStyle = .inline
            del.tag = i
            let row = NSStackView(views: [check, NSView(), del])
            row.translatesAutoresizingMaskIntoConstraints = false
            stack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
    }

    @objc func addItem() {
        let t = field.stringValue.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        store.add(t); field.stringValue = ""; reload()
    }
    @objc func toggle(_ s: NSButton) { store.toggle(s.tag); reload() }
    @objc func remove(_ s: NSButton) { store.remove(s.tag); reload() }
}

final class FlippedView: NSView { override var isFlipped: Bool { true } }

// MARK: - Pixel canvas

struct Cell: Hashable { let x: Int; let y: Int }

/// A little grid of coloured cells. Shapes are filled in, then `draw` wraps
/// everything in a one-cell outline so every part reads as one sprite.
struct PixelCanvas {
    var cells: [Cell: NSColor] = [:]

    mutating func set(_ x: Int, _ y: Int, _ c: NSColor) { cells[Cell(x: x, y: y)] = c }

    mutating func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ c: NSColor) {
        for x in Int((cx - rx).rounded(.down))...Int((cx + rx).rounded(.up)) {
            for y in Int((cy - ry).rounded(.down))...Int((cy + ry).rounded(.up)) {
                let dx = (Double(x) - cx) / rx, dy = (Double(y) - cy) / ry
                if dx * dx + dy * dy <= 1.0 { set(x, y, c) }
            }
        }
    }

    /// Soft ball with a shadow crescent on its lower back side.
    mutating func ball(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double,
                       _ base: NSColor = Pal.fur, _ shade: NSColor = Pal.furShade) {
        ellipse(cx, cy, rx, ry, shade)
        ellipse(cx + 0.6, cy + 0.6, rx - 0.6, ry - 0.6, base)
    }

    /// Tapered carrot from its thick end (bx, by) along `dir`, leaves sprouting the other way.
    mutating func carrot(_ bx: Double, _ by: Double, dir: (Double, Double), length: Double, radius: Double) {
        let m = (dir.0 * dir.0 + dir.1 * dir.1).squareRoot()
        let dx = dir.0 / m, dy = dir.1 / m, nx = -dy, ny = dx
        // simple leafy tuft
        for (spread, c) in [(-0.8, Pal.leaf), (0.0, Pal.leafDark), (0.8, Pal.leaf)] {
            for u in [1.0, 2.0] {
                set(Int((bx - dx * u + nx * spread * u).rounded()), Int((by - dy * u + ny * spread * u).rounded()), c)
            }
        }
        var t = 0.0
        while t <= length {
            let r = max(0.3, radius * (1 - t / (length + 0.8)))
            var o = -r
            while o <= r + 0.01 {
                let tone = o > r * 0.4 ? Pal.carrotLight : o < -r * 0.35 ? Pal.carrotDark : Pal.carrot
                set(Int((bx + dx * t + nx * o).rounded()), Int((by + dy * t + ny * o).rounded()), tone)
                o += 0.5
            }
            t += 0.5
        }
    }

    /// Pre-computes the outlined sprite as rects grouped by colour, so it can be redrawn cheaply.
    func bake(_ ox: CGFloat, _ oy: CGFloat, cell: CGFloat) -> [(NSColor, [NSRect])] {
        var groups: [ObjectIdentifier: (NSColor, [NSRect])] = [:]
        func add(_ c: NSColor, _ p: Cell) {
            let r = NSRect(x: ox + CGFloat(p.x) * cell, y: oy + CGFloat(p.y) * cell, width: cell, height: cell)
            groups[ObjectIdentifier(c), default: (c, [])].1.append(r)
        }
        var edge = Set<Cell>()
        for p in cells.keys {
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let q = Cell(x: p.x + dx, y: p.y + dy)
                if cells[q] == nil { edge.insert(q) }
            }
        }
        for q in edge {
            var line = Pal.outline
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                guard let c = cells[Cell(x: q.x + dx, y: q.y + dy)] else { continue }
                if c === Pal.carrot || c === Pal.carrotDark || c === Pal.carrotLight { line = Pal.carrotLine }
                else if c === Pal.leaf || c === Pal.leafDark || c === Pal.leafLight { line = Pal.leafLine }
                break
            }
            add(line, q)
        }
        // fills go after outlines so they win where they overlap
        var fills: [ObjectIdentifier: (NSColor, [NSRect])] = [:]
        for (p, c) in cells {
            let r = NSRect(x: ox + CGFloat(p.x) * cell, y: oy + CGFloat(p.y) * cell, width: cell, height: cell)
            fills[ObjectIdentifier(c), default: (c, [])].1.append(r)
        }
        return Array(groups.values) + Array(fills.values)
    }

    func draw(_ ox: CGFloat, _ oy: CGFloat, cell: CGFloat) {
        var edge = Set<Cell>()
        for p in cells.keys {
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let q = Cell(x: p.x + dx, y: p.y + dy)
                if cells[q] == nil { edge.insert(q) }
            }
        }
        func line(for q: Cell) -> NSColor {
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                guard let c = cells[Cell(x: q.x + dx, y: q.y + dy)] else { continue }
                if c === Pal.carrot || c === Pal.carrotDark || c === Pal.carrotLight { return Pal.carrotLine }
                if c === Pal.leaf || c === Pal.leafDark || c === Pal.leafLight { return Pal.leafLine }
                return Pal.outline
            }
            return Pal.outline
        }
        for q in edge {
            line(for: q).setFill()
            NSRect(x: ox + CGFloat(q.x) * cell, y: oy + CGFloat(q.y) * cell, width: cell, height: cell).fill()
        }
        for (p, c) in cells {
            c.setFill(); NSRect(x: ox + CGFloat(p.x) * cell, y: oy + CGFloat(p.y) * cell, width: cell, height: cell).fill()
        }
    }
}

// MARK: - Pet

final class PetView: NSView {
    var facingRight = true
    var phase: CGFloat = 0   // walk cycle
    var time: CGFloat = 0    // always ticking, drives idle animation
    var walking = true
    var sleeping = false
    var treeStage = 0        // how big the carrot is (one per open task)
    var blinkTicks = 0
    var glance = 0
    var hopTicks = 0
    var hearts: [CGFloat] = []
    var onClick: (() -> Void)?
    var onDrag: ((NSPoint) -> Void)?   // new window origin while being carried
    var onDrop: ((CGFloat) -> Void)?  // passes the lift it had while carried
    var dangling = false
    private var spriteCache: [String: [(NSColor, [NSRect])]] = [:]

    private func paint(_ key: String, _ make: () -> PixelCanvas) {
        let baked: [(NSColor, [NSRect])]
        if let hit = spriteCache[key] { baked = hit } else {
            baked = make().bake(PetView.ox, PetView.oy, cell: PetView.cell)
            if spriteCache.count > 200 { spriteCache.removeAll() }
            spriteCache[key] = baked
        }
        for (color, rects) in baked {
            color.setFill()
            NSGraphicsContext.current?.cgContext.fill(rects)
        }
    }
    private var earFlick: Bool { sin(time * 0.06) > 0.75 }
    private var swingKey: Int { dangling ? Int((sin(time * 0.12) * 6).rounded()) : 0 }
    private func lower(_ step: Bool, _ air: Bool) { paint("L\(sleeping)\(dangling)\(step)\(air)") { lowerCanvas(step: step, airborne: air) } }
    private func upper() { paint("U\(sleeping)\(mood)\(dangling)\(earFlick)") { upperCanvas() } }
    private func paw() { paint("P\(sleeping)\(dangling)\(pose)") { pawCanvas() } }
    private func carrot() { paint("C\(sleeping)\(dangling)\(treeStage)\(pose)\(swingKey)") { carrotCanvas() } }
    private var grab = NSPoint.zero
    private var didDrag = false

    static let cell: CGFloat = 6
    static let ox: CGFloat = 104     // bunny's left edge; the dragged carrot trails out behind it
    static let oy: CGFloat = 4
    static let maxTreeStage = 6
    static let hopLength = 26

    /// 0 happy, 1 meh, 2 sad, 3 crying.
    var mood: Int { [0, 0, 1, 2, 2, 2, 3][min(treeStage, 6)] }
    /// 0 holds it in a paw, 1 has it slung over a shoulder, 2 drags it.
    var pose: Int { treeStage <= 2 ? 0 : treeStage <= 4 ? 1 : 2 }

    static let carrotLength: [Double] = [2, 2.5, 3, 5, 6, 9, 12]
    static let carrotRadius: [Double] = [0.7, 0.85, 1, 1.4, 1.7, 2.2, 3]

    /// Where the to-do popover points: the bunny's head.
    var treeX: CGFloat {
        let x = PetView.ox + (sleeping ? 11 : 8) * PetView.cell
        return sleeping || facingRight ? x : bounds.width - x
    }
    var treeTopY: CGFloat { PetView.oy + (sleeping ? 7 : 18) * PetView.cell }

    /// How far everything is lifted while carried, so the hanging carrot has room below.
    var hangOffset: CGFloat {
        guard dangling else { return 0 }
        let s = min(treeStage, 6)
        return CGFloat(PetView.carrotLength[s] + PetView.carrotRadius[s] + 2) * PetView.cell
    }

    private func carrotCanvas() -> PixelCanvas {
        var c = PixelCanvas()
        let s = min(treeStage, 6), L = PetView.carrotLength[s], R = PetView.carrotRadius[s]
        if sleeping { c.carrot(15, 2.4, dir: (0.5, -1), length: 1.5, radius: 0.7); return c }
        if dangling {
            let swing = CGFloat(swingKey) / 20
            c.carrot(11.5, 2.5, dir: (swing, -1), length: L, radius: R)
            return c
        }
        switch pose {
        case 0: c.carrot(13, 5, dir: (0.15, -1), length: L, radius: R)        // in its paw
        case 1: c.carrot(7.5, 7.5, dir: (-1, 0.6), length: L, radius: R)         // over the shoulder
        default: c.carrot(0.5, R, dir: (-1, -0.02), length: L, radius: R)        // dragged behind
        }
        return c
    }

    private func lowerCanvas(step: Bool, airborne: Bool) -> PixelCanvas {
        var c = PixelCanvas()
        if sleeping {
            c.ball(1.6, 2.6, 1.4, 1.4, Pal.belly, Pal.furShade)  // fluffy cotton tail
            c.ball(7, 2.5, 5.4, 2.5)
            c.ellipse(8, 1.8, 2.6, 1.2, Pal.belly)
            return c
        }
        let feet: (Double, Double) = dangling ? (5.5, 8.5) : airborne ? (5, 9.5) : step ? (4.8, 9) : (4, 9.8)
        let footY = dangling ? -0.4 : 0.6
        c.ellipse(feet.0, footY, 1.4, 0.8, Pal.furShade)
        c.ellipse(feet.1, footY, 1.4, 0.8, Pal.fur)
        c.ball(7, 3.6, 4.6, 3.3)
        c.ellipse(8, 3, 2.4, 1.9, Pal.belly)
        c.ball(2.3, 4.2, 1.6, 1.6, Pal.belly, Pal.furShade)    // fluffy cotton tail
        return c
    }

    private func upperCanvas() -> PixelCanvas {
        var c = PixelCanvas()
        func ear(_ x0: Double, _ y0: Double, steps: Int, slope: Double) {
            for k in 0..<steps {
                c.ellipse(x0 - Double(k) * slope, y0 + Double(k), 1.15, 0.8, k == 0 ? Pal.furShade : Pal.fur)
            }
            for k in 1..<(steps - 1) { c.set(Int((x0 - Double(k) * slope).rounded()), Int(y0) + k, Pal.earPink) }
        }
        if sleeping {
            ear(8.5, 5, steps: 4, slope: 1.3)
            c.ball(10.5, 3.4, 3.2, 2.9)
            c.ellipse(11.6, 2.8, 1.8, 1.3, Pal.belly)
            return c
        }
        let flick = earFlick ? 0.25 : 0
        // upright bunny ears; they tip back and droop when it's sad
        let slope = mood >= 2 ? 1.1 : dangling ? 0.6 : 0.3 + flick
        ear(6.2, 12.4, steps: 6, slope: slope)
        ear(9.9, 12.6, steps: 6, slope: slope + 0.12)
        c.ball(8, 9.3, 4.8, 3.8)
        c.ellipse(9.8, 8.1, 2.5, 1.7, Pal.belly)
        return c
    }

    private func pawCanvas() -> PixelCanvas {
        var c = PixelCanvas()
        if sleeping { c.ball(13.6, 1.6, 0.9, 0.8); return c }
        if dangling { c.ball(11.5, 3.6, 1, 0.9); return c }
        switch pose {
        case 0: c.ball(12, 4.2, 1, 0.9)
        case 1: c.ball(8.4, 6.6, 1, 0.9)
        default: c.ball(1.8, 5, 1, 0.9)
        }
        return c
    }

    private func drawFace() {
        let cs = PetView.cell
        func cell(_ x: Int, _ y: Int, _ color: NSColor, alpha: CGFloat = 1) {
            color.withAlphaComponent(alpha).setFill()
            NSRect(x: PetView.ox + CGFloat(x) * cs, y: PetView.oy + CGFloat(y) * cs, width: cs, height: cs).fill()
        }
        if sleeping { cell(12, 4, Pal.eye, alpha: 0.7); cell(13, 3, Pal.nose); cell(11, 3, Pal.blush, alpha: 0.6); return }
        // eyes: little dark ovals; wide open when you pick it up
        for x in [8, 11] {
            if blinkTicks > 0 && !dangling { cell(x, 9, Pal.eye, alpha: 0.6) }
            else { cell(x, 9, Pal.eye); cell(x, 10, Pal.eye) }
        }
        cell(7, 8, Pal.blush, alpha: 0.7); cell(12, 8, Pal.blush, alpha: 0.7)
        cell(10, 8, Pal.nose)
        if dangling {
            cell(10, 7, Pal.eye, alpha: 0.8) // tiny "o"
        } else {
            switch mood {
            case 0: cell(9, 7, Pal.eye, alpha: 0.55); cell(11, 7, Pal.eye, alpha: 0.55) // bunny "w" mouth
            case 1: cell(10, 7, Pal.eye, alpha: 0.55)
            default: cell(10, 7, Pal.eye, alpha: 0.7); cell(9, 6, Pal.eye, alpha: 0.7); cell(11, 6, Pal.eye, alpha: 0.7)
            }
        }
        if mood == 3 { // tears
            for x in [8, 11] {
                let k = (time * 0.6).truncatingRemainder(dividingBy: 30)
                Pal.tear.withAlphaComponent(max(0, 1 - k / 32)).setFill()
                NSRect(x: PetView.ox + CGFloat(x) * cs + 1, y: PetView.oy + 9 * cs - 5 - k, width: 4, height: 5).fill()
            }
        } else if pose >= 1 { // sweat
            let k = (time * 0.4).truncatingRemainder(dividingBy: 30)
            Pal.tear.withAlphaComponent(1 - k / 30).setFill()
            NSRect(x: PetView.ox + 4 * cs, y: PetView.oy + 12 * cs - k, width: 5, height: 6).fill()
        }
    }

    private func drawDust() {
        guard walking && pose == 2 else { return }
        let tipX = PetView.ox + CGFloat(0.5 - PetView.carrotLength[min(treeStage, 6)]) * PetView.cell
        for i in 0..<3 {
            let a = (time * 0.05 + CGFloat(i) / 3).truncatingRemainder(dividingBy: 1)
            Pal.dust.withAlphaComponent(0.7 * (1 - a)).setFill()
            NSRect(x: tipX - a * 18 - CGFloat(i) * 5, y: PetView.oy + a * 10, width: 4, height: 4).fill()
        }
    }

    private func drawHearts() {
        let shape = ["##.##", "#####", ".###.", "..#.."]
        for age in hearts {
            Pal.blush.withAlphaComponent(max(0, 1 - age / 60)).setFill()
            for (r, row) in shape.enumerated() {
                for (c, ch) in row.enumerated() where ch == "#" {
                    NSRect(x: PetView.ox + 72 + CGFloat(c) * 3 + sin(age * 0.2) * 3, y: 100 + age * 0.8 + CGFloat(3 - r) * 3,
                           width: 3, height: 3).fill()
                }
            }
        }
    }

    /// Squash and stretch around the feet so it looks squishy.
    private func squish(_ ctx: CGContext, _ amount: CGFloat) {
        let sx = 1 + amount, sy = 1 / sx, cx = PetView.ox + 42
        ctx.translateBy(x: cx, y: 0); ctx.scaleBy(x: sx, y: sy); ctx.translateBy(x: -cx, y: 0)
    }

    override func draw(_ dirtyRect: NSRect) {
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        let ox = PetView.ox

        if sleeping {
            ctx.saveGState()
            squish(ctx, 0.05 * sin(phase) + 0.03)
            lower(false, false); upper(); carrot(); paw()
            drawFace()
            ctx.restoreGState()
            let zs: [(CGFloat, CGFloat)] = [(0, 0), (1.3, 1)]
            for (i, (offset, big)) in zs.enumerated() {
                let t = (phase / 3 + offset).truncatingRemainder(dividingBy: 2.6)
                let s: CGFloat = big > 0 ? 3 : 2
                let zx = ox + 72 + t * 5 + CGFloat(i) * 4, zy = 44 + t * 10
                Pal.pinkDark.withAlphaComponent(max(0, 1 - t / 2.6)).setFill()
                NSRect(x: zx, y: zy + 2 * s, width: 3 * s, height: s).fill()
                NSRect(x: zx + s, y: zy + s, width: s, height: s).fill()
                NSRect(x: zx, y: zy, width: 3 * s, height: s).fill()
            }
            drawHearts()
            return
        }

        let hopT = CGFloat(PetView.hopLength - hopTicks) / CGFloat(PetView.hopLength)
        let airborne = hopTicks > 0 && hopT > 0.15 && hopT < 0.85
        let hop = hopTicks > 0 ? max(0, sin(.pi * (hopT - 0.15) / 0.7)) * 16 : 0
        let step = walking && Int(phase / 1.5) % 2 == 1

        ctx.saveGState()
        if !facingRight { ctx.translateBy(x: bounds.width, y: 0); ctx.scaleBy(x: -1, y: 1) }
        drawDust()
        ctx.translateBy(x: 0, y: hop)
        var wobble: CGFloat = walking ? 0.06 * sin(phase / 1.5 * .pi) : 0.03 * sin(time * 0.08)
        if hopTicks > 0 { wobble = hopT < 0.15 || hopT > 0.85 ? 0.14 : -0.10 }
        if dangling { wobble = -0.12 }
        squish(ctx, wobble + CGFloat(mood) * 0.02)
        if dangling {
            ctx.translateBy(x: 0, y: hangOffset)
            let sway = sin(time * 0.15) * 0.06
            ctx.translateBy(x: PetView.ox + 42, y: 110); ctx.rotate(by: sway); ctx.translateBy(x: -(PetView.ox + 42), y: -110)
        }
        let totter: CGFloat = pose == 1 ? (sin(time * 0.12) * 2).rounded() : 0
        ctx.translateBy(x: totter, y: 0)

        switch dangling ? 0 : pose {
        case 0, 1:
            lower(step, airborne); upper(); drawFace(); carrot(); paw()
        default:
            // the dragged carrot stays on the ground
            ctx.saveGState()
            ctx.translateBy(x: 0, y: step ? 1 : 0)
            carrot()
            ctx.restoreGState()
            lower(step, airborne); upper(); drawFace(); paw()
        }
        ctx.restoreGState()
        drawHearts()
    }

    override func mouseDown(with event: NSEvent) {
        grab = event.locationInWindow
        didDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        let p = NSEvent.mouseLocation
        if !didDrag {
            // only a real drag picks it up; a wobbly click still opens the list
            let here = event.locationInWindow
            guard hypot(here.x - grab.x, here.y - grab.y) > 5 else { return }
            didDrag = true; dangling = true
        }
        onDrag?(NSPoint(x: p.x - grab.x, y: p.y - grab.y))
    }

    override func mouseUp(with event: NSEvent) {
        if didDrag { let lift = hangOffset; dangling = false; onDrop?(lift) } else { onClick?() }
        didDrag = false
    }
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
    let pet = PetView(frame: NSRect(x: 0, y: 0, width: 210, height: 250))
    let popover = NSPopover()
    let store = TodoStore()
    var x: CGFloat = 200
    var dir: CGFloat = 1
    var pauseTicks = 0
    var timer: Timer?

    func startAnimating() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.tick() }
        timer?.tolerance = 0.005
    }

    func stopAnimating() {
        timer?.invalidate()
        timer = nil
    }

    /// Redraw at 30fps while awake, ~6fps while napping (it barely moves).
    func redrawIfDue() {
        let every = pet.sleeping && !pet.dangling && airY == 0 ? 10 : 2
        if Int(pet.time) % every == 0 || pet.dangling { pet.needsDisplay = true }
    }
    var airY: CGFloat = 0   // height above the ground after being dropped
    var vy: CGFloat = 0

    /// Overall on-screen size of the bunny (1.0 = full size).
    static let scale: CGFloat = 0.75

    func applicationDidFinishLaunching(_ n: Notification) {
        let full = pet.bounds.size
        pet.setFrameSize(NSSize(width: (full.width * AppDelegate.scale).rounded(), height: (full.height * AppDelegate.scale).rounded()))
        pet.setBoundsSize(full)
        window = PetWindow(contentRect: pet.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.contentView = pet
        window.orderFrontRegardless()

        popover.behavior = .transient
        popover.contentViewController = TodoViewController(store: store)
        pet.onClick = { [weak self] in self?.togglePopover() }
        pet.onDrag = { [weak self] origin in
            guard let self else { return }
            if self.popover.isShown { self.popover.close() }
            let area = (self.window.screen ?? NSScreen.main!).visibleFrame
            self.x = min(max(origin.x, area.minX), area.maxX - self.pet.frame.width)
            let lift = self.pet.hangOffset * AppDelegate.scale
            self.airY = max(0, origin.y - lift - area.minY)
            self.vy = 0
            self.window.setFrameOrigin(NSPoint(x: self.x, y: area.minY + self.airY))
        }
        pet.onDrop = { [weak self] lift in
            // keep it where it was on screen, then let it fall
            guard let self else { return }
            self.airY += lift * AppDelegate.scale
            self.vy = 0
        }
        store.onComplete = { [weak self] in
            guard let pet = self?.pet else { return }
            pet.hopTicks = PetView.hopLength
            pet.hearts.append(0)
        }
        startAnimating()

        // Pause completely while the Mac sleeps, the screen is off, or the session is locked/switched away.
        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.stopAnimating() }
        }
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification,
                     NSWorkspace.sessionDidBecomeActiveNotification] {
            ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.startAnimating() }
        }
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in self?.stopAnimating() }
        dnc.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in self?.startAnimating() }
    }

    func togglePopover() {
        if popover.isShown { popover.close(); return }
        NSApp.activate(ignoringOtherApps: true)
        (popover.contentViewController as? TodoViewController)?.reload()
        let anchor = NSRect(x: pet.treeX - 10, y: 0, width: 20, height: pet.treeTopY)
        popover.show(relativeTo: anchor, of: pet, preferredEdge: .maxY)
    }

    func tick() {
        guard let screen = NSScreen.main else { return }
        let area = screen.visibleFrame
        pet.time += 1
        let open = store.openCount
        pet.sleeping = open == 0
        pet.treeStage = min(open, PetView.maxTreeStage)
        let speed: CGFloat = [1.4, 1.4, 1.3, 0.7, 0.6, 0.45, 0.35][pet.treeStage]
        if pet.hopTicks > 0 { pet.hopTicks -= 1 }
        pet.hearts = pet.hearts.map { $0 + 1 }.filter { $0 < 60 }

        if pet.dangling {
            pet.walking = false
            pet.needsDisplay = true
            return
        } else if airY > 0 {
            // falling back down after being dropped
            vy -= 0.7
            airY += vy
            pet.walking = false
            if airY <= 0 { airY = 0; vy = 0; pet.hopTicks = PetView.hopLength / 2 } // little landing squish
        } else if pet.sleeping {
            pet.walking = false
            pet.phase += 0.04
        } else if popover.isShown || pauseTicks > 0 {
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
            if pet.pose == 0 && pet.hopTicks == 0 { pet.hopTicks = PetView.hopLength }
            if pet.mood == 0 && Int.random(in: 0..<500) == 0 { pet.hearts.append(0) } // hops everywhere while the carrot is light
        }
        if pet.blinkTicks > 0 { pet.blinkTicks -= 1 } else if Int.random(in: 0..<200) == 0 { pet.blinkTicks = 8 }
        if Int.random(in: 0..<150) == 0 { pet.glance = Int.random(in: -1...1) }
        pet.facingRight = dir > 0
        let origin = NSPoint(x: x.rounded(), y: (area.minY + airY).rounded())
        if Int(pet.time) % 2 == 0 && origin != window.frame.origin { window.setFrameOrigin(origin) } // move at 30fps
        redrawIfDue()
    }
}

// MARK: - Preview

/// `./MacPet --preview out.png` renders every tree stage, then exits.
func renderPreview(to out: String) {
    let cell = NSSize(width: 210, height: 250), scale: CGFloat = 2
    let frames: [(Int, Bool)] = (0...PetView.maxTreeStage).map { ($0, false) } + [(0, true), (-1, false)]
    let width = cell.width * CGFloat(frames.count), height = cell.height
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
        v.treeStage = stage < 0 ? 4 : stage; v.dangling = stage < 0; v.sleeping = sleeping; v.walking = false; v.phase = 0.6; v.time = 12
        ctx.saveGState(); ctx.translateBy(x: CGFloat(n) * cell.width, y: 0)
        v.draw(v.bounds)
        // labels, drawn in a flipped frame so the pixel font reads upright
        ctx.translateBy(x: 0, y: cell.height); ctx.scaleBy(x: 1, y: -1)
        let label = sleeping ? "ASLEEP" : stage < 0 ? "PICKED UP" : "\(stage) TASK\(stage == 1 ? "" : "S")"
        PixelFont.draw(label, x: 4, y: 4, s: 1.5, color: .gray)
        ctx.restoreGState()
    }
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
