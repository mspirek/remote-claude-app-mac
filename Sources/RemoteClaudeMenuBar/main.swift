import AppKit
import Foundation
import RemoteClaudeCore

@MainActor
final class RemoteClaudeMenuBarApp: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let instanceLock = SingleInstanceLock()
    private var sessionActive = true
    private var startupAttempts = 0
    private var startupMonitor: Timer?
    private let startupMenuItem = NSMenuItem(title: "Launch at Login & Recover After Failure", action: #selector(toggleStartup), keyEquivalent: "")
    private var wakeObservers: [NSObjectProtocol] = []
    private let statusMenuItem = NSMenuItem(title: "Idle", action: nil, keyEquivalent: "")
    private let pauseItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "")
    private let logURL = RemoteClaudeMenuBarApp.defaultLogURL()
    private let trigger = ClaudeTrigger()
    private var session: ClaudeSession?
    private var runningTask: Task<Void, Never>?
    private var permissionMonitor: Timer?
    private var paused = false
    private var listening = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = CommandLine.arguments
        if args.contains("--check-permissions") {
            checkInputPermissions()
            NSApp.terminate(nil)
            return
        }
        if args.contains("--startup-enable") || args.contains("--startup-disable") || args.contains("--startup-status") {
            Task { @MainActor in
                do {
                    if args.contains("--startup-enable") { try StartupService.enable() }
                    if args.contains("--startup-disable") { try await StartupService.disable() }
                    StartupService.writeStatus(StartupService.summary)
                    if args.contains("--startup-enable") && StartupService.service.status != .enabled {
                        startNormalSession()
                        setStatus(StartupService.summary)
                        if StartupService.service.status == .requiresApproval { StartupService.openSettings() }
                        return
                    }
                } catch {
                    StartupService.writeStatus("Error: \(error)")
                    startNormalSession()
                    setStatus("Startup error: \(error)")
                    return
                }
                NSApp.terminate(nil)
            }
            return
        }
        startNormalSession()
    }

    private func startNormalSession() {
        if !CommandLine.arguments.contains("--managed"), StartupService.service.status == .enabled {
            do {
                try StartupService.startManagedProcess()
                NSApp.terminate(nil)
                return
            } catch { appendLog("startup ownership error: \(error)") }
        }
        do {
            let acquired = try instanceLock.acquire(at: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/RemoteClaude").appendingPathComponent("instance.lock"))
            guard acquired else {
                // A newly registered managed process may overlap the quitting manual app.
                if CommandLine.arguments.contains("--managed") && startupAttempts < 40 {
                    startupAttempts += 1
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in self?.startNormalSession() }
                } else { NSApp.terminate(nil) }
                return
            }
        } catch {
            appendLog("instance lock failed: \(error)")
            NSApp.terminate(nil)
            return
        }
        configureMenu()
        configureHotkeyTrigger()
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            wakeObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.suspendForSessionChange() }
            })
        }
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            wakeObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.sessionActive = true
                    self?.configureHotkeyTrigger()
                    self?.appendLog("session resumed; hotkeys rearmed")
                }
            })
        }
        if !CommandLine.arguments.contains("--managed") {
            startupMonitor = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.runningTask == nil,
                          StartupService.service.status == .enabled else { return }
                    do {
                        try StartupService.startManagedProcess()
                        NSApp.terminate(nil)
                    } catch { self.setStatus("Startup error: \(error)") }
                }
            }
        }
        permissionMonitor = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.sessionActive, !self.paused else { return }
                if self.listening != AccessibilityPermission.isTrusted(prompt: false) { self.configureHotkeyTrigger() }
            }
        }
        if CommandLine.arguments.contains("--show-menu") { statusItem.button?.performClick(nil) }
    }

    private func suspendForSessionChange() {
        sessionActive = false
        configureHotkeyTrigger()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        statusItem.button?.performClick(nil)
        return true
    }

    @objc private func toggleStartup() {
        Task { @MainActor in
            do {
                if StartupService.service.status == .enabled || StartupService.service.status == .requiresApproval {
                    try await StartupService.disable()
                } else {
                    try StartupService.enable()
                    // Transfer process ownership to launchd; the managed process waits for our lock.
                    if StartupService.service.status == .enabled {
                        try StartupService.startManagedProcess()
                        NSApp.terminate(nil)
                    } else if StartupService.service.status == .requiresApproval { StartupService.openSettings() }
                }
                startupMenuItem.state = StartupService.service.status == .enabled ? .on : .off
                setStatus(StartupService.summary)
            } catch { setStatus("Startup error: \(error)") }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        startupMonitor?.invalidate()
        permissionMonitor?.invalidate()
        for observer in wakeObservers { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
        trigger.stop()
        cancelSession()
    }

    private func configureMenu() {
        statusItem.button?.title = "RC"
        statusItem.button?.toolTip = "Remote Claude"
        menu.addItem(statusMenuItem)
        menu.addItem(.separator())
        menu.addItem(pauseItem)
        menu.addItem(withTitle: "Check Input Permissions", action: #selector(checkInputPermissions), keyEquivalent: "")
        startupMenuItem.state = StartupService.service.status == .enabled ? .on : .off
        menu.addItem(startupMenuItem)
        menu.addItem(withTitle: "Open Log", action: #selector(openLog), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Remote Claude", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items where item.action != nil { item.target = self }
        statusItem.menu = menu
    }

    private func setStatus(_ message: String) {
        statusMenuItem.title = message
        statusItem.button?.toolTip = "Remote Claude · " + message
        appendLog(message)
    }

    @objc private func checkInputPermissions() {
        let trusted = AccessibilityPermission.isTrusted(prompt: true)
        do {
            try SystemEventsAutomation.checkPermission()
            setStatus(trusted ? "Screen Sharing and System Events access OK" : AccessibilityPermission.guidance)
            if trusted {
                appendLog("Keyboard event preflight: " + (CGPreflightListenEventAccess() ? "allowed" : "unconfirmed"))
            }
        } catch {
            setStatus("Allow Remote Claude to control System Events")
        }
    }

    @objc private func togglePause() {
        paused.toggle()
        pauseItem.title = paused ? "Resume" : "Pause"
        configureHotkeyTrigger()
    }

    private func configureHotkeyTrigger() {
        trigger.stop()
        listening = false
        cancelSession()
        guard sessionActive, !paused else { setStatus("Paused"); return }
        guard AccessibilityPermission.isTrusted(prompt: false) else {
            setStatus(AccessibilityPermission.guidance)
            return
        }
        listening = trigger.start(
            onDown: { [weak self] in self?.beginClaude() },
            onUp: { [weak self] in self?.session?.release() },
            onCancel: { [weak self] in self?.cancelSession() }
        )
        setStatus(listening ? "Ready · Hold Right Command" : "Shortcut unavailable")
    }

    private func cancelSession() {
        session?.cancel()
        runningTask?.cancel()
    }

    private func beginClaude() {
        guard sessionActive, !paused, runningTask == nil, let attempt = ClaudeSession() else { return }
        session = attempt
        runningTask = Task { [weak self] in
            guard let self else { return }
            defer {
                session = nil
                runningTask = nil
            }
            do {
                guard let text = try await attempt.waitForCopy() else {
                    setStatus("Skipped · No confirmed copy or focus changed")
                    return
                }
                try Task.checkCancellation()
                let screen = attempt.screen
                guard screen.isFocused, NSPasteboard.general.string(forType: .string) == text else { return }
                setStatus("Confirmed Claude copy")
                let donor = PersistentDonorApp(appPath: Self.defaultDonorAppPath())
                let result = try await donor.copyText(text, returnProcessIdentifier: screen.app.processIdentifier)
                try Task.checkCancellation()
                guard result.readyContents.contains("clipboardMatches=yes") else {
                    setStatus("Skipped · Clipboard verification failed")
                    return
                }
                let paste = try await RemoteInputAutomationController().pasteIntoScreenSharing(
                    screen: screen, expectedText: text
                )
                setStatus(paste.didRun ? "Paste sent" : "Skipped · Check focus, clipboard and permissions")
            } catch {
                if !Task.isCancelled { setStatus("Copy failed · Check the installed copy helper") }
            }
        }
    }

    @objc private func quit() {
        appendLog("quit")
        NSApplication.shared.terminate(nil)
    }

    @objc private func openLog() {
        ensureLogDirectory()
        if !FileManager.default.fileExists(atPath: logURL.path) {
            appendLog("log created")
        }
        NSWorkspace.shared.open(logURL)
    }

    private func appendLog(_ message: String) {
        ensureLogDirectory()
        let fileManager = FileManager.default
        if let attrs = try? fileManager.attributesOfItem(atPath: logURL.path),
           let size = attrs[.size] as? NSNumber, size.intValue > 1_048_576 {
            let previous = logURL.appendingPathExtension("previous")
            try? fileManager.removeItem(at: previous)
            try? fileManager.moveItem(at: logURL, to: previous)
        }
        let line = "\(Self.timestamp()) \(message)\n"
        guard let data = line.data(using: .utf8) else {
            return
        }

        if FileManager.default.fileExists(atPath: logURL.path),
           let handle = try? FileHandle(forWritingTo: logURL) {
            defer {
                try? handle.close()
            }
            _ = try? handle.seekToEnd()
            _ = try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: logURL, options: .atomic)
        }
    }

    private func ensureLogDirectory() {
        try? FileManager.default.createDirectory(
            at: logURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
    }

    private static func defaultDonorAppPath() -> String {
        let bundleURL = Bundle.main.bundleURL
        if bundleURL.pathExtension == "app" {
            return bundleURL
                .deletingLastPathComponent()
                .appendingPathComponent("Remote Claude Copy Donor.app")
                .path
        }

        return FileManager.default.currentDirectoryPath + "/.build/apps/Remote Claude Copy Donor.app"
    }

    private static func defaultLogURL() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/RemoteClaude/menu-bar.log")
    }

    private static func timestamp() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: Date())
    }

}

let app = NSApplication.shared
let delegate = RemoteClaudeMenuBarApp()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
