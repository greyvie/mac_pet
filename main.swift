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
    var onClick: (() -> Void)?

    override func draw(_ dirtyRect: NSRect) {
        let bob = walking ? abs(sin(phase)) * 4 : 0
        let ctx = NSGraphicsContext.current!.cgContext
        if !facingRight { ctx.translateBy(x: bounds.width, y: 0); ctx.scaleBy(x: -1, y: 1) }

        // legs
        NSColor(calibratedRed: 0.85, green: 0.5, blue: 0.25, alpha: 1).setFill()
        let swing = walking ? sin(phase) * 5 : 0
        NSBezierPath(ovalIn: NSRect(x: 18 + swing, y: 4, width: 12, height: 10)).fill()
        NSBezierPath(ovalIn: NSRect(x: 42 - swing, y: 4, width: 12, height: 10)).fill()

        // body
        NSColor(calibratedRed: 1.0, green: 0.65, blue: 0.3, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 8, y: 10 + bob, width: 56, height: 44)).fill()
        // ears
        for x: CGFloat in [18, 44] {
            let ear = NSBezierPath()
            ear.move(to: NSPoint(x: x, y: 46 + bob))
            ear.line(to: NSPoint(x: x + 5, y: 62 + bob))
            ear.line(to: NSPoint(x: x + 10, y: 46 + bob))
            ear.fill()
        }
        // eyes
        NSColor.black.setFill()
        NSBezierPath(ovalIn: NSRect(x: 40, y: 32 + bob, width: 6, height: 8)).fill()
        NSBezierPath(ovalIn: NSRect(x: 52, y: 32 + bob, width: 6, height: 8)).fill()
        // cheek
        NSColor(calibratedRed: 1, green: 0.45, blue: 0.5, alpha: 0.7).setFill()
        NSBezierPath(ovalIn: NSRect(x: 54, y: 24 + bob, width: 7, height: 4)).fill()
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
    let pet = PetView(frame: NSRect(x: 0, y: 0, width: 72, height: 66))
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
        if popover.isShown {
            pet.walking = false
        } else if pauseTicks > 0 {
            pauseTicks -= 1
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
