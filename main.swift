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
    static let fur = rgb(1.0, 0.97, 0.94)
    static let earPink = rgb(1.0, 0.70, 0.80)
    static let carrot = rgb(1.0, 0.56, 0.18)
    static let carrotDark = rgb(0.86, 0.40, 0.10)
    static let carrotLight = rgb(1.0, 0.74, 0.40)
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
    static let colors: [Character: NSColor] = ["F": Pal.fur, "I": Pal.earPink, "O": Pal.outline]
    static let ox: CGFloat = 80 // bunny sits at the front; the carrot trails behind it

    /// 0 happy, 1 meh, 2 sad, 3 crying. Gets sadder as the tree grows.
    var mood: Int { [0, 0, 1, 1, 2, 2, 3][min(treeStage, 6)] }

    static let body = [
        "....OO.OO...",
        "...OIFOIFO..",
        "...OIFOIFO..",
        "...OIFOIFO..",
        "....OFOFO...",
        "...OFFFFFO..",
        "..OFFFFFFFO.",
        "..OFFFFFFFFO",
        "..OFFFFFFFFO",
        "...OFFFFFFO.",
        "..OFFFFFFO..",
        ".OFFFFFFFFO.",
        ".OFFFFFFFFO.",
        "OFFFFFFFFFO.",
        ".OFFFFFFFFO.",
        "..OOOOOOOO..",
    ]
    /// Same bunny with its ears flopped back, for when it's feeling low.
    static let droopy: [String] = {
        var b = body
        b[0] = "............"; b[1] = "............"; b[2] = "............"
        b[3] = ".OOOOO......"
        b[4] = "OIIFFOOO...."
        return b
    }()
    static let legsA = "...OO.OO...."
    static let legsB = "..OO...OO..."
    static let sleep = [
        "...OOOOOO.......",
        "..OIIFFFOOOOOO..",
        ".OFFFFFFFFFFFFO.",
        "OFFFFFFFFFFFFFFO",
        "OFFFFFFFFFFFFFFO",
        ".OOOOOOOOOOOOOO.",
    ]

    /// Where the to-do popover points: the bunny's head.
    var treeX: CGFloat { sleeping || facingRight ? PetView.ox + 35 : bounds.width - PetView.ox - 35 }
    var treeTopY: CGFloat { sleeping ? CGFloat(PetView.sleep.count) * PetView.px : PetView.px * CGFloat(PetView.body.count + 1) }

    /// The carrot. Small ones ride on its back; as tasks pile up the carrot gets
    /// bigger and heavier, tilting lower until the bunny is dragging it on the ground.
    private func drawCarrot(bump: CGFloat, lift: CGFloat) {
        let tp: CGFloat = 4
        let s = treeStage
        let length = CGFloat(3 + s * 2) * tp
        let thick = CGFloat(2 + (s + 1) / 2)
        // (anchor x, anchor y, direction) per stage: carried upright -> leaning -> dragged
        let poses: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (0, 42, -0.50, -0.87), (0, 44, -0.50, -0.87), (-2, 48, -0.55, -0.84), (-2, 52, -0.60, -0.80),
            (2, 40, -0.75, -0.66), (4, 32, -0.87, -0.50), (4, 22, -0.95, -0.31),
        ]
        let pose = sleeping ? (-2, 8, -1, 0) : poses[min(s, 6)]
        let dragging = s >= 6 || sleeping
        let ax = PetView.ox + pose.0, ay = pose.1 + (dragging ? bump : lift + bump)
        let dx = pose.2, dy = pose.3, nx = -dy, ny = dx
        func dot(_ x: CGFloat, _ y: CGFloat, _ c: NSColor) {
            c.setFill()
            NSRect(x: (x / tp).rounded() * tp, y: max(0, (y / tp).rounded() * tp), width: tp, height: tp).fill()
        }
        var t: CGFloat = 0
        while t <= length {
            let h = max(1, Int((thick * (1 - t / (length + tp))).rounded()))
            let cx = ax + dx * t, cy = ay + dy * t
            for j in 0..<h {
                let off = (CGFloat(j) - CGFloat(h - 1) / 2) * tp
                var c = Pal.carrot
                if j == 0 && h > 1 { c = Pal.carrotDark }
                if j == h - 1 && h > 1 { c = Pal.carrotLight }
                if Int(t / tp) % 3 == 1 && j == h / 2 && h > 2 { c = Pal.carrotDark } // ridges
                dot(cx + nx * off, cy + ny * off, c)
            }
            t += tp / 2
        }
        // leafy top poking out above the bunny's shoulder
        let leaves = 2 + s / 2
        for k in 1...leaves {
            dot(ax - dx * CGFloat(k) * tp, ay - dy * CGFloat(k) * tp, k % 2 == 0 ? Pal.leafDark : Pal.leaf)
            dot(ax - dx * CGFloat(k) * tp + tp, ay - dy * CGFloat(k) * tp + tp * 0.5, Pal.leafLight)
        }
    }

    private func drawSprite(_ rows: [String], originY: CGFloat) {
        let px = PetView.px
        for (r, row) in rows.enumerated() {
            let y = originY + CGFloat(rows.count - 1 - r) * px
            for (c, ch) in row.enumerated() {
                guard let color = PetView.colors[ch] else { continue }
                color.setFill()
                NSRect(x: PetView.ox + CGFloat(c) * px, y: y, width: px, height: px).fill()
            }
        }
    }

    private func drawFace(originY: CGFloat) {
        let px = PetView.px, rows = PetView.body.count
        func cellX(_ c: Int) -> CGFloat { PetView.ox + CGFloat(c) * px }
        func cellY(_ r: Int) -> CGFloat { originY + CGFloat(rows - 1 - r) * px }
        func cell(_ c: Int, _ r: Int, _ color: NSColor) {
            color.setFill(); NSRect(x: cellX(c), y: cellY(r), width: px, height: px).fill()
        }
        // solid black eyes
        for c in [6, 9] {
            if blinkTicks > 0 { cell(c, 8, Pal.outline) } else { cell(c, 7, Pal.outline); cell(c, 8, Pal.outline) }
        }
        cell(5, 9, Pal.blush); cell(10, 8, Pal.blush)
        cell(8, 8, Pal.blush) // nose
        switch mood {
        case 0: cell(7, 9, Pal.outline); cell(9, 9, Pal.outline)
        case 1: cell(8, 9, Pal.outline)
        default: cell(8, 9, Pal.outline); cell(7, 10, Pal.outline); cell(9, 10, Pal.outline)
        }
        if mood >= 2 { // worried brows
            cell(6, 6, Pal.outline); cell(7, 5, Pal.outline)
            cell(9, 6, Pal.outline); cell(8, 5, Pal.outline)
        }
        if mood == 3 { // streaming tears
            for c in [6, 9] {
                for i in 0..<2 {
                    let k = (time * 0.9 + CGFloat(i) * 22).truncatingRemainder(dividingBy: 44)
                    Pal.tear.withAlphaComponent(max(0, 1 - k / 50)).setFill()
                    NSRect(x: cellX(c) + 1, y: cellY(8) - 4 - k, width: 3, height: 4).fill()
                }
            }
        } else if treeStage == 5 { // nervous sweat
            let k = (time * 0.4).truncatingRemainder(dividingBy: 30)
            Pal.tear.withAlphaComponent(1 - k / 30).setFill()
            NSRect(x: cellX(11), y: cellY(5) - k, width: 4, height: 5).fill()
        }
    }

    private func drawHearts() {
        let shape = ["##.##", "#####", ".###.", "..#.."]
        for age in hearts {
            Pal.blush.withAlphaComponent(max(0, 1 - age / 60)).setFill()
            for (r, row) in shape.enumerated() {
                for (c, ch) in row.enumerated() where ch == "#" {
                    NSRect(x: PetView.ox + 30 + CGFloat(c) * 3 + sin(age * 0.2) * 3, y: 58 + age + CGFloat(3 - r) * 3,
                           width: 3, height: 3).fill()
                }
            }
        }
    }

    /// Squash and stretch around the feet so it looks squishy.
    private func squish(_ ctx: CGContext, _ amount: CGFloat) {
        let sx = 1 + amount, sy = 1 / sx
        let cx = PetView.ox + 30
        ctx.translateBy(x: cx, y: 0); ctx.scaleBy(x: sx, y: sy); ctx.translateBy(x: -cx, y: 0)
    }

    override func draw(_ dirtyRect: NSRect) {
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        let px = PetView.px

        if sleeping {
            drawCarrot(bump: 0, lift: 0)
            ctx.saveGState()
            squish(ctx, 0.06 * sin(phase) + 0.04)
            drawSprite(PetView.sleep, originY: 0)
            for c in [9, 10, 12, 13] { // closed happy eyes
                Pal.ink.setFill(); NSRect(x: PetView.ox + CGFloat(c) * px, y: 2 * px, width: px, height: px).fill()
            }
            for c in [8, 14] {
                Pal.blush.setFill(); NSRect(x: PetView.ox + CGFloat(c) * px, y: px, width: px, height: px).fill()
            }
            ctx.restoreGState()
            let zs: [(CGFloat, CGFloat)] = [(0, 0), (1.3, 1)]
            for (i, (offset, big)) in zs.enumerated() {
                let t = (phase / 3 + offset).truncatingRemainder(dividingBy: 2.6)
                let s: CGFloat = big > 0 ? 3 : 2
                let zx = PetView.ox + 61 + t * 6 + CGFloat(i) * 4, zy = 34 + t * 10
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
        let step = walking && Int(phase / 1.5) % 2 == 1
        drawCarrot(bump: step ? 1 : 0, lift: hop)
        ctx.translateBy(x: 0, y: hop)
        drawSprite([step && hop == 0 ? PetView.legsB : PetView.legsA], originY: 0)
        let slump = CGFloat(mood) * 0.03
        let wobble = walking ? 0.10 * sin(phase / 1.5 * .pi) : 0.03 * sin(time * 0.08)
        let launch: CGFloat = hopTicks > 0 ? (hopT < 0.15 || hopT > 0.85 ? 0.12 : -0.10) : 0
        squish(ctx, wobble + slump + launch)
        drawSprite(mood >= 2 ? PetView.droopy : PetView.body, originY: px)
        drawFace(originY: px)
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
    let pet = PetView(frame: NSRect(x: 0, y: 0, width: 160, height: 130))
    let popover = NSPopover()
    let store = TodoStore()
    var x: CGFloat = 200
    var dir: CGFloat = 1
    var pauseTicks = 0

    func applicationDidFinishLaunching(_ n: Notification) {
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
        store.onComplete = { [weak self] in
            guard let pet = self?.pet else { return }
            pet.hopTicks = PetView.hopLength
            pet.hearts.append(0)
        }
        Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.tick() }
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
        let speed: CGFloat = [1.4, 1.4, 1.2, 1.0, 0.8, 0.6, 0.45][pet.treeStage]
        if pet.hopTicks > 0 { pet.hopTicks -= 1 }
        pet.hearts = pet.hearts.map { $0 + 1 }.filter { $0 < 60 }

        if pet.sleeping {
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
            if pet.mood == 0 && pet.hopTicks == 0 && Int.random(in: 0..<250) == 0 { pet.hopTicks = PetView.hopLength }
        }
        if pet.blinkTicks > 0 { pet.blinkTicks -= 1 } else if Int.random(in: 0..<200) == 0 { pet.blinkTicks = 8 }
        if Int.random(in: 0..<150) == 0 { pet.glance = Int.random(in: -1...1) }
        pet.facingRight = dir > 0
        window.setFrameOrigin(NSPoint(x: x, y: area.minY))
        pet.needsDisplay = true
    }
}

// MARK: - Preview

/// `./MacPet --preview out.png` renders every tree stage, then exits.
func renderPreview(to out: String) {
    let cell = NSSize(width: 160, height: 130), scale: CGFloat = 2
    let frames: [(Int, Bool)] = (0...PetView.maxTreeStage).map { ($0, false) } + [(0, true)]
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
        v.treeStage = stage; v.sleeping = sleeping; v.walking = false; v.phase = 0.6; v.time = 12
        ctx.saveGState(); ctx.translateBy(x: CGFloat(n) * cell.width, y: 0)
        v.draw(v.bounds)
        // labels, drawn in a flipped frame so the pixel font reads upright
        ctx.translateBy(x: 0, y: cell.height); ctx.scaleBy(x: 1, y: -1)
        let label = sleeping ? "ASLEEP" : "\(stage) TASK\(stage == 1 ? "" : "S")"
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
