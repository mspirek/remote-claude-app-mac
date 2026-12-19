import AppKit
import RemoteClaudeCore

/// Read only the small suffix appended during the operator's shortcut. Never
/// persist log lines or consult a past session if Claude rotates the log.
@MainActor
final class ClaudeSession {
    let screen: SharedScreen
    private let claude: NSRunningApplication
    private let log: FileHandle
    private let offset: UInt64
    private let generation: Int
    private var gate: ClaudeCopyGate
    private var confirmed = false
    private var released = false
    private var interrupted = false
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    init?() {
        guard let screen = SharedScreen(),
              let claude = NSRunningApplication.runningApplications(withBundleIdentifier: "com.anthropic.claudefordesktop").first,
              let log = try? FileHandle(forReadingFrom: FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Logs/Claude/swift.log")),
              let offset = try? log.seekToEnd() else { return nil }
        self.screen = screen
        self.claude = claude
        self.log = log
        self.offset = offset
        generation = NSPasteboard.general.changeCount
        gate = ClaudeCopyGate(generation: generation, now: ProcessInfo.processInfo.systemUptime)
    }

    func release() {
        released = true
        gate.release(at: now)
    }

    func cancel() { interrupted = true }

    private func sessionEnded() -> Bool {
        guard let size = try? log.seekToEnd(), size > offset, size - offset <= 16384,
              (try? log.seek(toOffset: offset)) != nil,
              let data = try? log.read(upToCount: Int(size - offset)) else { return false }
        return String(decoding: data, as: UTF8.self).split(separator: "\n").contains {
            $0.hasPrefix("[Dictation] ") && $0.hasSuffix("[info] Stopping speech-to-text session")
        }
    }

    func waitForCopy() async throws -> String? {
        let board = NSPasteboard.general
        while true {
            try Task.checkCancellation()
            guard !interrupted, !claude.isTerminated, screen.isFocused else { return nil }
            let current = board.changeCount
            if released && current != generation && !confirmed { confirmed = sessionEnded() }
            switch gate.check(now: now, generation: current, confirmed: confirmed, interrupted: interrupted) {
            case .cancel: return nil
            case .wait: try await Task.sleep(for: .milliseconds(released ? 40 : 120))
            case .deliver:
                let allowed = Set(["public.utf8-plain-text", "NSStringPboardType"])
                guard let types = board.types, types.allSatisfy({ allowed.contains($0.rawValue) }),
                      board.pasteboardItems?.count == 1,
                      let text = board.string(forType: .string),
                      !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                      board.changeCount == current else { return nil }
                return text
            }
        }
    }
}
