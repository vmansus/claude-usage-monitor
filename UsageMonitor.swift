import Cocoa

// MARK: - Config
let USAGE_ENDPOINT = "https://api.anthropic.com/api/oauth/usage"
let BETA_HEADER = "oauth-2025-04-20"
let CONFIG_PATH = NSString(string: "~/.claude/usage-monitor-accounts.json").expandingTildeInPath
let SETTINGS_PATH = NSString(string: "~/.claude/usage-monitor-settings.json").expandingTildeInPath
let REFRESH_INTERVAL: TimeInterval = 30
let DEFAULT_FONT_SIZE: CGFloat = 11
let MIN_FONT_SIZE: CGFloat = 8
let MAX_FONT_SIZE: CGFloat = 16

// MARK: - Models
struct UsageWindow: Decodable {
    let utilization: Double?
    let resets_at: String?
}

struct ExtraUsage: Decodable {
    let is_enabled: Bool?
    let monthly_limit: Double?
    let used_credits: Double?
}

struct UsageResponse: Decodable {
    let five_hour: UsageWindow?
    let seven_day: UsageWindow?
    let seven_day_opus: UsageWindow?
    let seven_day_sonnet: UsageWindow?
    let seven_day_cowork: UsageWindow?
    let extra_usage: ExtraUsage?
}

struct SavedAccount: Codable {
    let id: String
    let name: String
    let token: String
}

struct AccountResult {
    let name: String
    let usage: UsageResponse?
    let error: String?
}

// MARK: - Saved accounts
func loadAccounts() -> [SavedAccount] {
    guard FileManager.default.fileExists(atPath: CONFIG_PATH),
          let data = try? Data(contentsOf: URL(fileURLWithPath: CONFIG_PATH)),
          let accounts = try? JSONDecoder().decode([SavedAccount].self, from: data) else {
        return []
    }
    return accounts
}

func saveAccounts(_ accounts: [SavedAccount]) {
    let dir = (CONFIG_PATH as NSString).deletingLastPathComponent
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    if let data = try? JSONEncoder().encode(accounts) {
        try? data.write(to: URL(fileURLWithPath: CONFIG_PATH))
    }
}

struct AppSettings: Codable {
    var fontSize: CGFloat
    var showResetTime: Bool
    var autoStart: Bool

    static func load() -> AppSettings {
        guard FileManager.default.fileExists(atPath: SETTINGS_PATH),
              let data = try? Data(contentsOf: URL(fileURLWithPath: SETTINGS_PATH)),
              let s = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings(fontSize: DEFAULT_FONT_SIZE, showResetTime: true, autoStart: false)
        }
        return s
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            try? data.write(to: URL(fileURLWithPath: SETTINGS_PATH))
        }
    }
}

// MARK: - LaunchAgent
let LAUNCH_AGENT_PATH = NSString(string: "~/Library/LaunchAgents/com.claude.usage-monitor.plist").expandingTildeInPath

func isAutoStartEnabled() -> Bool {
    FileManager.default.fileExists(atPath: LAUNCH_AGENT_PATH)
}

func enableAutoStart() {
    let appPath = Bundle.main.bundlePath.isEmpty
        ? "/Applications/ClaudeUsageMonitor.app"
        : Bundle.main.bundlePath
    let execPath = "\(appPath)/Contents/MacOS/ClaudeUsageMonitor"
    let plist = """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
        <key>Label</key><string>com.claude.usage-monitor</string>
        <key>ProgramArguments</key><array><string>\(execPath)</string></array>
        <key>RunAtLoad</key><true/>
        <key>ProcessType</key><string>Interactive</string>
    </dict>
    </plist>
    """
    let dir = (LAUNCH_AGENT_PATH as NSString).deletingLastPathComponent
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    try? plist.write(toFile: LAUNCH_AGENT_PATH, atomically: true, encoding: .utf8)
    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/bin/launchctl")
    proc.arguments = ["load", LAUNCH_AGENT_PATH]
    proc.standardOutput = FileHandle.nullDevice; proc.standardError = FileHandle.nullDevice
    try? proc.run(); proc.waitUntilExit()
}

func disableAutoStart() {
    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/bin/launchctl")
    proc.arguments = ["unload", LAUNCH_AGENT_PATH]
    proc.standardOutput = FileHandle.nullDevice; proc.standardError = FileHandle.nullDevice
    try? proc.run(); proc.waitUntilExit()
    try? FileManager.default.removeItem(atPath: LAUNCH_AGENT_PATH)
}

// MARK: - Settings Window
class SettingsWindowController: NSObject {
    var window: NSWindow?
    var fontStepper: NSStepper!
    var fontLabel: NSTextField!
    var resetTimeCheck: NSButton!
    var autoStartCheck: NSButton!
    var onSave: (() -> Void)?

    func show(settings: AppSettings, onSave: @escaping () -> Void) {
        self.onSave = onSave

        if let w = window { w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); return }

        let w = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 200),
            styleMask: [.titled, .closable],
            backing: .buffered, defer: false
        )
        w.title = "Settings"
        w.center()
        w.isReleasedWhenClosed = false
        window = w

        let view = NSView(frame: w.contentView!.bounds)
        w.contentView = view

        let y3: CGFloat = 145
        let label1 = NSTextField(labelWithString: "Status Bar Font Size:")
        label1.frame = NSRect(x: 20, y: y3, width: 160, height: 20)
        view.addSubview(label1)

        fontLabel = NSTextField(labelWithString: "\(Int(settings.fontSize)) pt")
        fontLabel.frame = NSRect(x: 190, y: y3, width: 50, height: 20)
        fontLabel.alignment = .center
        view.addSubview(fontLabel)

        fontStepper = NSStepper(frame: NSRect(x: 250, y: y3, width: 20, height: 20))
        fontStepper.minValue = Double(MIN_FONT_SIZE)
        fontStepper.maxValue = Double(MAX_FONT_SIZE)
        fontStepper.increment = 1
        fontStepper.doubleValue = Double(settings.fontSize)
        fontStepper.target = self
        fontStepper.action = #selector(stepperChanged)
        view.addSubview(fontStepper)

        let y2: CGFloat = 105
        resetTimeCheck = NSButton(checkboxWithTitle: "Show reset time in status bar", target: nil, action: nil)
        resetTimeCheck.frame = NSRect(x: 20, y: y2, width: 280, height: 20)
        resetTimeCheck.state = settings.showResetTime ? .on : .off
        resetTimeCheck.target = self
        resetTimeCheck.action = #selector(checkChanged)
        view.addSubview(resetTimeCheck)

        let y1: CGFloat = 70
        autoStartCheck = NSButton(checkboxWithTitle: "Launch at login", target: nil, action: nil)
        autoStartCheck.frame = NSRect(x: 20, y: y1, width: 280, height: 20)
        autoStartCheck.state = settings.autoStart ? .on : .off
        autoStartCheck.target = self
        autoStartCheck.action = #selector(checkChanged)
        view.addSubview(autoStartCheck)

        let sep = NSBox(frame: NSRect(x: 0, y: 50, width: 320, height: 1))
        sep.boxType = .separator
        view.addSubview(sep)

        let hint = NSTextField(labelWithString: "Changes are saved automatically.")
        hint.frame = NSRect(x: 20, y: 18, width: 280, height: 16)
        hint.font = NSFont.systemFont(ofSize: 11)
        hint.textColor = .secondaryLabelColor
        view.addSubview(hint)

        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func stepperChanged() {
        fontLabel.stringValue = "\(Int(fontStepper.doubleValue)) pt"
        onSave?()
    }

    @objc func checkChanged() {
        onSave?()
    }

    func currentSettings() -> (fontSize: CGFloat, showResetTime: Bool, autoStart: Bool) {
        return (CGFloat(fontStepper.doubleValue), resetTimeCheck.state == .on, autoStartCheck.state == .on)
    }
}

// MARK: - API
func fetchUsage(token: String, completion: @escaping (Result<UsageResponse, Error>) -> Void) {
    guard let url = URL(string: USAGE_ENDPOINT) else { return }
    var req = URLRequest(url: url)
    req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    req.setValue(BETA_HEADER, forHTTPHeaderField: "anthropic-beta")
    req.timeoutInterval = 10

    URLSession.shared.dataTask(with: req) { data, response, error in
        if let error = error {
            completion(.failure(error))
            return
        }
        guard let data = data else {
            completion(.failure(NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "No data"])))
            return
        }
        if let httpResp = response as? HTTPURLResponse, httpResp.statusCode != 200 {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(httpResp.statusCode)"
            completion(.failure(NSError(domain: "", code: httpResp.statusCode, userInfo: [NSLocalizedDescriptionKey: msg])))
            return
        }
        do {
            let usage = try JSONDecoder().decode(UsageResponse.self, from: data)
            completion(.success(usage))
        } catch {
            completion(.failure(error))
        }
    }.resume()
}

// MARK: - Helpers
func formatReset(_ isoString: String?) -> String {
    guard let s = isoString else { return "" }
    let fmt = ISO8601DateFormatter()
    fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    guard let date = fmt.date(from: s) ?? ISO8601DateFormatter().date(from: s) else { return "" }
    let diff = date.timeIntervalSinceNow
    guard diff > 0 else { return "" }
    let totalMins = Int(diff / 60)
    let days = totalMins / 1440
    let hours = (totalMins % 1440) / 60
    let mins = totalMins % 60
    if days > 0 { return "\(days)d\(hours)h" }
    if hours > 0 { return "\(hours)h\(mins)m" }
    return "\(mins)m"
}

func usageBar(_ pct: Double, width: Int = 10) -> String {
    let filled = Int(pct * Double(width) / 100.0)
    return String(repeating: "\u{2588}", count: min(filled, width))
         + String(repeating: "\u{2591}", count: max(0, width - filled))
}

func dotColor(_ pct: Double) -> NSColor {
    if pct >= 80 { return .systemRed }
    if pct >= 50 { return .systemOrange }
    return .systemGreen
}

// MARK: - App Delegate
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var menu: NSMenu!
    var accounts: [AccountResult] = []
    var refreshTimer: Timer?
    var settings = AppSettings.load()
    let settingsController = SettingsWindowController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let font = NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)
        statusItem.button?.attributedTitle = NSAttributedString(string: "◉ --", attributes: [.font: font])

        menu = NSMenu()
        statusItem.menu = menu

        buildMenu()
        refreshData()

        refreshTimer = Timer.scheduledTimer(withTimeInterval: REFRESH_INTERVAL, repeats: true) { [weak self] _ in
            self?.refreshData()
        }
    }

    func refreshData() {
        let saved = loadAccounts()
        guard !saved.isEmpty else {
            accounts = []
            DispatchQueue.main.async { [weak self] in
                self?.updateTitle()
                self?.buildMenu()
            }
            return
        }

        var results: [AccountResult] = []
        let group = DispatchGroup()

        for acct in saved {
            group.enter()
            fetchUsage(token: acct.token) { result in
                switch result {
                case .success(let usage):
                    results.append(AccountResult(name: acct.name, usage: usage, error: nil))
                case .failure(let err):
                    results.append(AccountResult(name: acct.name, usage: nil, error: err.localizedDescription))
                }
                group.leave()
            }
        }

        group.notify(queue: .main) { [weak self] in
            self?.accounts = results
            self?.updateTitle()
            self?.buildMenu()
        }
    }

    func updateTitle() {
        var parts: [String] = []
        for acct in accounts {
            if let fiveHour = acct.usage?.five_hour, let pct = fiveHour.utilization {
                var s = String(format: "%.0f%%", pct)
                if settings.showResetTime {
                    let reset = formatReset(fiveHour.resets_at)
                    if !reset.isEmpty { s += reset }
                }
                parts.append(s)
            } else if acct.error != nil {
                parts.append("\u{26A0}")
            }
        }
        let text = parts.isEmpty ? "◉ --" : "◉ " + parts.joined(separator: "|")
        let font = NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)
        statusItem.button?.attributedTitle = NSAttributedString(string: text, attributes: [.font: font])
    }

    func buildMenu() {
        menu.removeAllItems()

        if accounts.isEmpty {
            let hint = NSMenuItem(title: "Click 'Add Account' to start", action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
        }

        for (i, acct) in accounts.enumerated() {
            if i > 0 { menu.addItem(NSMenuItem.separator()) }
            let header = NSMenuItem(title: "", action: #selector(noop), keyEquivalent: "")
            header.attributedTitle = NSAttributedString(string: "  \(acct.name)", attributes: [
                .font: NSFont.systemFont(ofSize: 13, weight: .semibold)
            ])
            menu.addItem(header)

            if let err = acct.error {
                let errItem = NSMenuItem(title: "  \u{26A0} \(err)", action: #selector(noop), keyEquivalent: "")
                menu.addItem(errItem)
                continue
            }

            guard let usage = acct.usage else {
                let noData = NSMenuItem(title: "  No data", action: #selector(noop), keyEquivalent: "")
                menu.addItem(noData)
                continue
            }

            addUsageLine(usage.five_hour, label: "5h")
            addUsageLine(usage.seven_day, label: "7d")
            addUsageLine(usage.seven_day_opus, label: "7d Opus")
            addUsageLine(usage.seven_day_sonnet, label: "7d Sonnet")
            addUsageLine(usage.seven_day_cowork, label: "7d Cowork")

            if let extra = usage.extra_usage, extra.is_enabled == true {
                let used = extra.used_credits ?? 0
                let limit = extra.monthly_limit ?? 0
                let mono = NSFont.monospacedSystemFont(ofSize: 13, weight: .medium)
                let text = String(format: "     Extra      %.0f / %.0f", used, limit)
                let item = NSMenuItem(title: "", action: #selector(noop), keyEquivalent: "")
                item.attributedTitle = NSAttributedString(string: text, attributes: [.font: mono])
                menu.addItem(item)
            }
        }

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Refresh Now", action: #selector(onRefresh), keyEquivalent: "r"))
        menu.addItem(NSMenuItem(title: "Add Account...", action: #selector(onAddAccount), keyEquivalent: "a"))
        if !loadAccounts().isEmpty {
            menu.addItem(NSMenuItem(title: "Remove Account...", action: #selector(onRemoveAccount), keyEquivalent: ""))
        }
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Settings...", action: #selector(onSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(onQuit), keyEquivalent: "q"))

        for item in menu.items {
            if item.action != nil { item.target = self }
        }
    }

    func addUsageLine(_ window: UsageWindow?, label: String) {
        guard let w = window, let pct = w.utilization else { return }
        let reset = formatReset(w.resets_at)
        let bar = usageBar(pct)
        let paddedLabel = label.padding(toLength: 10, withPad: " ", startingAt: 0)
        let mono = NSFont.monospacedSystemFont(ofSize: 13, weight: .medium)

        let str = NSMutableAttributedString()
        str.append(NSAttributedString(string: "  \u{25CF} ", attributes: [.font: mono, .foregroundColor: dotColor(pct)]))
        str.append(NSAttributedString(string: "\(paddedLabel) \(bar)", attributes: [.font: mono]))
        str.append(NSAttributedString(string: String(format: " %3.0f%%", pct), attributes: [.font: mono]))
        if !reset.isEmpty {
            str.append(NSAttributedString(string: "   \u{21BB} \(reset)", attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular),
                .foregroundColor: NSColor.secondaryLabelColor
            ]))
        }

        let item = NSMenuItem(title: "", action: #selector(noop), keyEquivalent: "")
        item.attributedTitle = str
        menu.addItem(item)
    }

    @objc func noop() {}

    @objc func onSettings() {
        settingsController.show(settings: settings) { [weak self] in
            guard let self = self else { return }
            let cur = self.settingsController.currentSettings()
            let autoStartChanged = cur.autoStart != self.settings.autoStart
            self.settings.fontSize = cur.fontSize
            self.settings.showResetTime = cur.showResetTime
            self.settings.autoStart = cur.autoStart
            self.settings.save()
            if autoStartChanged {
                if cur.autoStart { enableAutoStart() } else { disableAutoStart() }
            }
            self.updateTitle()
            self.buildMenu()
        }
    }

    @objc func onRefresh() {
        let font = NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)
        statusItem.button?.attributedTitle = NSAttributedString(string: "◉ ...", attributes: [.font: font])
        refreshData()
    }

    func readKeychainToken() -> String? {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        proc.arguments = ["find-generic-password", "-s", "Claude Code-credentials", "-w"]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = FileHandle.nullDevice
        do { try proc.run(); proc.waitUntilExit() } catch { return nil }
        guard proc.terminationStatus == 0 else { return nil }
        let raw = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !raw.isEmpty,
              let data = raw.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = json["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String else { return nil }
        return token
    }

    @objc func onAddAccount() {
        // Step 1: Ask for name
        let nameAlert = NSAlert()
        nameAlert.messageText = "Add Account"
        nameAlert.informativeText = "Give this account a name, then click Login.\nA browser will open for you to sign in."
        nameAlert.addButton(withTitle: "Login...")
        nameAlert.addButton(withTitle: "Cancel")
        let nameField = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        nameField.placeholderString = "Account name (e.g. Main, Work)"
        nameAlert.accessoryView = nameField
        guard nameAlert.runModal() == .alertFirstButtonReturn else { return }
        let name = nameField.stringValue.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else {
            let err = NSAlert(); err.messageText = "Error"; err.informativeText = "Name is required."; err.runModal()
            return
        }

        // Step 2: Run claude login in Terminal
        let script = "tell application \"Terminal\"\nactivate\ndo script \"claude login\"\nend tell"
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        do { try proc.run(); proc.waitUntilExit() } catch {
            let err = NSAlert(); err.messageText = "Error"; err.informativeText = "Failed to open Terminal."; err.runModal()
            return
        }

        // Step 3: Wait for login to complete
        let waitAlert = NSAlert()
        waitAlert.messageText = "Waiting for login..."
        waitAlert.informativeText = "1. Complete the login in the browser\n2. Wait for Terminal to say 'Logged in'\n3. Click Done"
        waitAlert.addButton(withTitle: "Done")
        waitAlert.addButton(withTitle: "Cancel")
        guard waitAlert.runModal() == .alertFirstButtonReturn else { return }

        // Step 4: Read token from keychain
        guard let token = readKeychainToken() else {
            let err = NSAlert(); err.messageText = "Login Failed"
            err.informativeText = "Could not find token in Keychain.\nMake sure you completed the login in the browser."
            err.runModal()
            return
        }

        // Step 5: Validate
        let group = DispatchGroup()
        var validationError: String?
        group.enter()
        fetchUsage(token: token) { result in
            if case .failure(let err) = result { validationError = err.localizedDescription }
            group.leave()
        }
        group.wait()

        if let err = validationError {
            let errAlert = NSAlert(); errAlert.messageText = "Token Error"; errAlert.informativeText = err; errAlert.runModal()
            return
        }

        // Step 6: Save
        var saved = loadAccounts()
        // Avoid duplicate tokens
        saved.removeAll { $0.token == token }
        saved.append(SavedAccount(id: "account-\(Int(Date().timeIntervalSince1970))", name: name, token: token))
        saveAccounts(saved)

        let ok = NSAlert(); ok.messageText = "Account Added"; ok.informativeText = "\"\(name)\" added successfully."; ok.runModal()
        refreshData()
    }

    @objc func onRemoveAccount() {
        let saved = loadAccounts()
        guard !saved.isEmpty else { return }

        let alert = NSAlert()
        alert.messageText = "Remove Account"
        let names = saved.enumerated().map { "\($0.offset + 1). \($0.element.name)" }.joined(separator: "\n")
        alert.informativeText = "Enter the number to remove:\n\n\(names)"
        alert.addButton(withTitle: "Remove")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 60, height: 24))
        alert.accessoryView = field

        guard alert.runModal() == .alertFirstButtonReturn else { return }

        guard let idx = Int(field.stringValue.trimmingCharacters(in: .whitespaces)),
              idx >= 1, idx <= saved.count else {
            let err = NSAlert()
            err.messageText = "Error"
            err.informativeText = "Invalid selection."
            err.runModal()
            return
        }

        var mutable = saved
        let removed = mutable.remove(at: idx - 1)
        saveAccounts(mutable)

        let ok = NSAlert()
        ok.messageText = "Removed"
        ok.informativeText = "\"\(removed.name)\" has been removed."
        ok.runModal()
        refreshData()
    }


    @objc func onQuit() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Main
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
