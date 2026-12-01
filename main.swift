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
    private let url: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MacPet", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("todos.json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Todo].self, from: data) {
            items = decoded
            save() // stamps start times onto tasks saved before they were tracked
        }
    }

    /// Whole hours the oldest unfinished task has been waiting.
    var oldestOpenHours: Int {
        guard let oldest = items.filter({ !$0.done }).map(\.created).min() else { return 0 }
        return max(0, Int(Date().timeIntervalSince(oldest) / 3600))
    }

    func add(_ text: String) { items.append(Todo(text: text, done: false)); save() }
    func toggle(_ i: Int) { items[i].done.toggle(); save() }
    func remove(_ i: Int) { items.remove(at: i); save() }

    private func save() {
        if let data = try? JSONEncoder().encode(items) { try? data.write(to: url, options: .atomic) }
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
    var phase: CGFloat = 0
    var walking = true
    var sleeping = false
    var onClick: (() -> Void)?

    static let px: CGFloat = 5
    static let colors: [Character: NSColor] = [
        "P": NSColor(calibratedRed: 1.0, green: 0.62, blue: 0.80, alpha: 1),
        "D": NSColor(calibratedRed: 0.78, green: 0.30, blue: 0.55, alpha: 1),
        "K": NSColor(calibratedRed: 0.20, green: 0.08, blue: 0.15, alpha: 1),
        "C": NSColor(calibratedRed: 1.0, green: 0.42, blue: 0.62, alpha: 1),
        "W": .white,
        "G": NSColor(calibratedRed: 0.45, green: 0.80, blue: 0.45, alpha: 1),
    ]
    static let body = [
        ".....DDDDDD.....",
        "...DDPPPPPPDD...",
        "..DPPPPPPPPPPD..",
        ".DPWPPPPPPPPPPD.",
        "DPPPPKPPPPKPPPPD",
        "DPPCCPPPPPPCCPPD",
        "DPPPPPPKKPPPPPPD",
        ".DPPPPPPPPPPPPD.",
        "..DDDDDDDDDDDD..",
    ]
    static let legsA = "...DD......DD..."
    static let legsB = "....DD....DD...."
    static let sleep = [
        "....DDDDDDDD....",
        "..DDPPPPPPPPDD..",
        ".DPWPPPPPPPPPPD.",
        "DPPPKKPPPPKKPPPD",
        "DPPCCPPPPPPCCPPD",
        ".DDDDDDDDDDDDDD.",
    ]
    var blinkTicks = 0
    var treeStage = 0
    static let maxTreeStage = 6

    /// Bonsai on the pet's head. Grows one stage per unfinished task.
    private func drawTree(centerX: CGFloat, baseY: CGFloat) {
        let tp: CGFloat = 4
        let bark = NSColor(calibratedRed: 0.50, green: 0.32, blue: 0.20, alpha: 1)
        let leaf = NSColor(calibratedRed: 0.40, green: 0.72, blue: 0.42, alpha: 1)
        let dark = NSColor(calibratedRed: 0.24, green: 0.52, blue: 0.32, alpha: 1)
        let light = NSColor(calibratedRed: 0.64, green: 0.88, blue: 0.56, alpha: 1)
        let bloom = NSColor(calibratedRed: 1.0, green: 0.72, blue: 0.84, alpha: 1)
        func dot(_ dx: Int, _ dy: Int, _ c: NSColor) {
            c.setFill()
            NSRect(x: centerX + CGFloat(dx) * tp - tp / 2, y: baseY + CGFloat(dy) * tp, width: tp, height: tp).fill()
        }
        let s = treeStage
        if s == 0 { dot(0, 0, dark); dot(0, 1, leaf); dot(-1, 1, leaf); dot(1, 2, leaf); return }

        // windy little trunk
        let lean = [0, 0, 1, 1, 0, -1, -1, 0, 0]
        let h = s + 1
        for y in 0..<h { dot(lean[y], y, bark) }
        if s >= 4 { dot(-1, 0, bark); dot(1, 0, bark) } // roots

        // flat cloud pads: (height on trunk, sideways offset, half width)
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
            let tx = lean[min(y, lean.count - 1)], cx = tx + dx
            if dx != 0 { for x in min(tx, cx)...max(tx, cx) { dot(x, y - 1, bark) } }
            for x in -hw...hw { dot(cx + x, y, leaf) }
            if hw > 0 { for x in -(hw - 1)...(hw - 1) { dot(cx + x, y + 1, light) } }
            dot(cx - hw, y, dark); dot(cx + hw, y, dark)
            if s >= 5 && hw >= 2 { dot(cx - 1, y + 1, bloom); dot(cx + hw - 1, y, bloom) }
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

    /// Squash and stretch around the pet's feet so it looks squishy.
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
            drawTree(centerX: 45, baseY: CGFloat(PetView.sleep.count) * px)
            ctx.restoreGState()
            let zs: [(CGFloat, CGFloat)] = [(0, 0), (1.3, 1)]
            for (i, (offset, big)) in zs.enumerated() {
                let t = (phase / 3 + offset).truncatingRemainder(dividingBy: 2.6)
                let s: CGFloat = big > 0 ? 3 : 2
                let zx = 66 + t * 6 + CGFloat(i) * 4, zy = 34 + t * 10
                PetView.colors["D"]!.withAlphaComponent(max(0, 1 - t / 2.6)).setFill()
                NSRect(x: zx, y: zy + 2*s, width: 3*s, height: s).fill()
                NSRect(x: zx + s, y: zy + s, width: s, height: s).fill()
                NSRect(x: zx, y: zy, width: 3*s, height: s).fill()
            }
            return
        }

        if !facingRight { ctx.translateBy(x: bounds.width, y: 0); ctx.scaleBy(x: -1, y: 1) }
        let step = walking && Int(phase / 1.5) % 2 == 1
        drawSprite([step ? PetView.legsB : PetView.legsA], originY: 0)
        squish(ctx, walking ? 0.10 * sin(phase / 1.5 * .pi) : 0.03 * sin(phase))
        var body = PetView.body
        if blinkTicks > 0 { body[4] = "DPPPPPPPPPPPPPPD" }
        drawSprite(body, originY: px)
        drawTree(centerX: 45, baseY: px + CGFloat(body.count) * px)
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
    let pet = PetView(frame: NSRect(x: 0, y: 0, width: 90, height: 170))
    let popover = NSPopover()
    let store = TodoStore()
    var x: CGFloat = 200
    var velocity: CGFloat = 1.2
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

        Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.tick() }
    }

    func togglePopover() {
        if popover.isShown { popover.close(); return }
        NSApp.activate(ignoringOtherApps: true)
        (popover.contentViewController as? TodoViewController)?.reload()
        popover.show(relativeTo: pet.bounds, of: pet, preferredEdge: .maxY)
    }

    func tick() {
        guard let screen = NSScreen.main else { return }
        let area = screen.visibleFrame
        pet.sleeping = !store.items.contains { !$0.done }
        pet.treeStage = min(store.items.filter { !$0.done }.count, PetView.maxTreeStage)
        if pet.sleeping {
            pet.walking = false
            pet.phase += 0.04
        } else if popover.isShown || pauseTicks > 0 {
            if pauseTicks > 0 { pauseTicks -= 1 }
            pet.walking = false
            pet.phase += 0.06
        } else {
            pet.walking = true
            x += velocity
            pet.phase += 0.25
            if x < area.minX { x = area.minX; velocity = abs(velocity) }
            if x > area.maxX - pet.frame.width { x = area.maxX - pet.frame.width; velocity = -abs(velocity) }
            if Int.random(in: 0..<400) == 0 { pauseTicks = Int.random(in: 60...240) }
            if Int.random(in: 0..<600) == 0 { velocity = -velocity }
        }
        if pet.blinkTicks > 0 { pet.blinkTicks -= 1 } else if Int.random(in: 0..<200) == 0 { pet.blinkTicks = 8 }
        pet.facingRight = velocity > 0
        window.setFrameOrigin(NSPoint(x: x, y: area.minY))
        pet.needsDisplay = true
    }
}

/// `./MacPet --preview out.png` renders every tree stage side by side, then exits.
if let i = CommandLine.arguments.firstIndex(of: "--preview") {
    let out = CommandLine.arguments.count > i + 1 ? CommandLine.arguments[i + 1] : "preview.png"
    let cell = NSSize(width: 90, height: 170), scale: CGFloat = 2
    let frames: [(Int, Bool)] = (0...PetView.maxTreeStage).map { ($0, false) } + [(0, true)]
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(cell.width * scale) * frames.count,
                               pixelsHigh: Int(cell.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: scale, y: scale)
    NSColor(calibratedWhite: 0.96, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: cell.width * CGFloat(frames.count), height: cell.height).fill()
    for (n, (stage, sleeping)) in frames.enumerated() {
        let v = PetView(frame: NSRect(origin: .zero, size: cell))
        v.treeStage = stage; v.sleeping = sleeping; v.walking = false; v.phase = 0.6
        ctx.saveGState(); ctx.translateBy(x: CGFloat(n) * cell.width, y: 0)
        v.draw(v.bounds)
        ctx.restoreGState()
        let label = sleeping ? "asleep" : "\(stage) task\(stage == 1 ? "" : "s")"
        (label as NSString).draw(at: NSPoint(x: CGFloat(n) * cell.width + 4, y: cell.height - 14),
                                 withAttributes: [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor.gray])
    }
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
    print("Wrote \(out)")
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
