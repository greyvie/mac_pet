import AppKit

// MARK: - Todo storage

struct Todo: Codable {
    var text: String
    var done: Bool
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
        }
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
        ".......GG.......",
        "......GG........",
        ".......D........",
        "....DDDDDDDD....",
        "..DDPPPPPPPPDD..",
        ".DPPPPPPPPPPPPD.",
        ".DPPPKWPPKWPPPD.",
        "DPPPPKKPPKKPPPPD",
        "DPPCCPPPPPPCCPPD",
        "DPPPPPPKKPPPPPPD",
        ".DPPPPPPPPPPPPD.",
        "..DDPPPPPPPPDD..",
        "....DDDDDDDD....",
    ]
    static let legsA = "...DDD....DDD..."
    static let legsB = "....DDD..DDD...."
    static let sleep = [
        "........GG......",
        ".......D........",
        "...DDDDDDDDDD...",
        ".DDPPPPPPPPPPDD.",
        "DPPPPKKPPKKPPPPD",
        "DPPCCPPPPPPCCPPD",
        "DPPPPPPPPPPPPPPD",
        ".DDDDDDDDDDDDDD.",
    ]
    var blinkTicks = 0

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

    override func draw(_ dirtyRect: NSRect) {
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        let px = PetView.px

        if sleeping {
            let breathe: CGFloat = sin(phase) > 0 ? px : 0
            var rows = PetView.sleep
            if breathe > 0 { rows.insert(rows[3], at: 3) } // puff up when inhaling
            drawSprite(rows, originY: 0)
            // floating pixel z's
            let zs: [(CGFloat, CGFloat)] = [(0, 0), (1.3, 1)]
            for (i, (offset, big)) in zs.enumerated() {
                let t = (phase / 3 + offset).truncatingRemainder(dividingBy: 2.6)
                let s: CGFloat = big > 0 ? 3 : 2
                let zx = 62 + t * 6 + CGFloat(i) * 4, zy = 46 + t * 10
                PetView.colors["D"]!.withAlphaComponent(max(0, 1 - t / 2.6)).setFill()
                NSRect(x: zx, y: zy + 2*s, width: 3*s, height: s).fill()
                NSRect(x: zx + s, y: zy + s, width: s, height: s).fill()
                NSRect(x: zx, y: zy, width: 3*s, height: s).fill()
            }
            return
        }

        if !facingRight { ctx.translateBy(x: bounds.width, y: 0); ctx.scaleBy(x: -1, y: 1) }
        let step = walking && Int(phase / 1.5) % 2 == 1
        let bob: CGFloat = step ? px : 0
        drawSprite([walking ? (step ? PetView.legsB : PetView.legsA) : PetView.legsA], originY: 0)
        var body = PetView.body
        if blinkTicks > 0 { body[6] = ".DPPPPPPPPPPPPD." }
        drawSprite(body, originY: px + bob)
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
    let pet = PetView(frame: NSRect(x: 0, y: 0, width: 90, height: 90))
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
        if pet.sleeping {
            pet.walking = false
            pet.phase += 0.04
        } else if popover.isShown || pauseTicks > 0 {
            if pauseTicks > 0 { pauseTicks -= 1 }
            pet.walking = false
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

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
