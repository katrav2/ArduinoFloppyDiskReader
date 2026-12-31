import Cocoa

final class App: NSObject, NSApplicationDelegate {
    let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 460),
                       styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
    let portPop = NSPopUpButton()
    let fileField = NSTextField()
    let verify = NSButton(checkboxWithTitle: "Verify each track after writing", target: nil, action: nil)
    let intensive = NSButton(checkboxWithTitle: "Intensive verify (re-read the whole disk and compare byte by byte)", target: nil, action: nil)
    let readBtn = NSButton(title: "Read disk", target: nil, action: nil)
    let writeBtn = NSButton(title: "Write to disk", target: nil, action: nil)
    let cmpBtn = NSButton(title: "Compare with file", target: nil, action: nil)
    let diagBtn = NSButton(title: "Diagnostic", target: nil, action: nil)
    let stopBtn = NSButton(title: "Stop", target: nil, action: nil)
    let keyField = NSTextField()
    var inPipe: Pipe?
    let log = NSTextView()
    var proc: Process?

    func applicationDidFinishLaunching(_ n: Notification) {
        win.title = "DrawBridge"
        let v = win.contentView!
        func label(_ s: String) -> NSTextField { let l = NSTextField(labelWithString: s); return l }
        let refresh = NSButton(title: "Refresh", target: self, action: #selector(refreshPorts))
        let browse = NSButton(title: "Browse…", target: self, action: #selector(browseFile))
        fileField.placeholderString = "File .adf .scp .img .ima .st"
        readBtn.target = self; readBtn.action = #selector(doRead)
        writeBtn.target = self; writeBtn.action = #selector(doWrite)
        cmpBtn.target = self; cmpBtn.action = #selector(doCompare)
        diagBtn.target = self; diagBtn.action = #selector(doDiag)
        stopBtn.target = self; stopBtn.action = #selector(doStop); stopBtn.isEnabled = false
        log.isEditable = false
        log.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        let scroll = NSScrollView(); scroll.documentView = log; scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder

        let row1 = NSStackView(views: [label("Port:"), portPop, refresh]); row1.spacing = 8
        let row2 = NSStackView(views: [label("File:"), fileField, browse]); row2.spacing = 8
        let row3 = NSStackView(views: [readBtn, writeBtn, cmpBtn, diagBtn, stopBtn]); row3.spacing = 8
        portPop.setContentHuggingPriority(.defaultLow, for: .horizontal)
        fileField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        keyField.placeholderString = "Answer (R, S, A…)"
        keyField.target = self; keyField.action = #selector(sendText)
        let enterBtn = NSButton(title: "Enter", target: self, action: #selector(sendEnter))
        let escBtn = NSButton(title: "Esc", target: self, action: #selector(sendEsc))
        let row4 = NSStackView(views: [label("Keyboard:"), keyField, enterBtn, escBtn]); row4.spacing = 8
        keyField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let col = NSStackView(views: [row1, row2, verify, intensive, row3, scroll, row4])
        col.orientation = .vertical; col.alignment = .leading; col.spacing = 10
        col.translatesAutoresizingMaskIntoConstraints = false
        v.addSubview(col)
        NSLayoutConstraint.activate([
            col.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16),
            col.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -16),
            col.topAnchor.constraint(equalTo: v.topAnchor, constant: 16),
            col.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: -16),
            row1.trailingAnchor.constraint(equalTo: col.trailingAnchor),
            row2.trailingAnchor.constraint(equalTo: col.trailingAnchor),
            scroll.trailingAnchor.constraint(equalTo: col.trailingAnchor),
            row4.trailingAnchor.constraint(equalTo: col.trailingAnchor),
        ])
        refreshPorts()
        win.center(); win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ n: Notification) { proc?.terminate() }

    @objc func refreshPorts() {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: "/dev")) ?? []
        let ports = names.filter { $0.hasPrefix("cu.usb") || $0.hasPrefix("cu.wch") || $0.hasPrefix("cu.SLAB") }.sorted().map { "/dev/" + $0 }
        portPop.removeAllItems()
        portPop.addItems(withTitles: ports.isEmpty ? ["(no Arduino found)"] : ports)
    }
    @objc func browseFile() {
        let p = NSOpenPanel(); p.canChooseDirectories = false
        if p.runModal() == .OK, let u = p.url { fileField.stringValue = u.path }
    }
    func port() -> String? {
        let t = portPop.titleOfSelectedItem ?? ""
        return t.hasPrefix("/dev/") ? t : nil
    }
    @objc func doRead() {
        guard let p = port() else { append("No port.\n"); return }
        let s = NSSavePanel(); s.nameFieldStringValue = "disque.adf"
        guard s.runModal() == .OK, let u = s.url else { return }
        fileField.stringValue = u.path
        run([p, u.path, "READ"])
    }
    @objc func doWrite() {
        guard let p = port() else { append("No port.\n"); return }
        let f = fileField.stringValue
        guard FileManager.default.fileExists(atPath: f) else { append("Choose an existing file first.\n"); return }
        let a = NSAlert(); a.messageText = "Overwrite the disk?"
        a.informativeText = "Its current content will be lost."
        a.addButton(withTitle: "Write"); a.addButton(withTitle: "Cancel")
        guard a.runModal() == .alertFirstButtonReturn else { return }
        run([p, f, "WRITE"] + (verify.state == .on ? ["VERIFY"] : []) + (intensive.state == .on ? ["FULLVERIFY"] : []))
    }
    @objc func doCompare() {
        guard let p = port() else { append("No port.\n"); return }
        let f = fileField.stringValue
        guard FileManager.default.fileExists(atPath: f) else { append("Choose an existing file first.\n"); return }
        run([p, f, "COMPARE"])
    }
    @objc func doDiag() {
        guard let p = port() else { append("No port.\n"); return }
        run([p, "DIAGNOSTIC"])
    }
    @objc func doStop() { proc?.terminate() }
    func send(_ str: String) {
        guard let p = inPipe, proc?.isRunning == true else { return }
        p.fileHandleForWriting.write(str.data(using: .utf8)!)
    }
    @objc func sendEnter() { send("\r") }
    @objc func sendEsc() { send("\u{1b}") }
    @objc func sendText() { let t = keyField.stringValue; keyField.stringValue = ""; send(t) }

    func setBusy(_ b: Bool) {
        [readBtn, writeBtn, cmpBtn, diagBtn].forEach { $0.isEnabled = !b }
        stopBtn.isEnabled = b
    }
    func append(_ s: String) {
        log.textStorage?.append(NSAttributedString(string: s, attributes: [.font: log.font!, .foregroundColor: NSColor.textColor]))
        log.scrollToEndOfDocument(nil)
    }
    func run(_ args: [String]) {
        guard let exe = Bundle.main.path(forResource: "drawbridge", ofType: nil) else { append("drawbridge not found.\n"); return }
        log.string = ""
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/script")
        p.arguments = ["-q", "/dev/null", exe] + args
        let out = Pipe(); p.standardOutput = out; p.standardError = out
        let ip = Pipe(); p.standardInput = ip; inPipe = ip
        out.fileHandleForReading.readabilityHandler = { [weak self] h in
            let d = h.availableData; if d.isEmpty { return }
            let s = (String(data: d, encoding: .utf8) ?? "").replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").replacingOccurrences(of: "\u{04}", with: "").replacingOccurrences(of: "\u{08}", with: "")
            DispatchQueue.main.async { self?.append(s) }
        }
        p.terminationHandler = { [weak self] q in
            out.fileHandleForReading.readabilityHandler = nil
            DispatchQueue.main.async { self?.append("\n[Finished, code \(q.terminationStatus)]\n"); self?.setBusy(false) }
        }
        do { try p.run(); proc = p; setBusy(true) } catch { append("Error: \(error)\n") }
    }
}
let app = NSApplication.shared
let d = App(); app.delegate = d; app.setActivationPolicy(.regular)
app.run()
