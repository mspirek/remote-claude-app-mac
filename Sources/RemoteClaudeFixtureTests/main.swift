import Foundation
import RemoteClaudeCore

@main
struct RemoteClaudeFixtureTests {
    static func main() async {
        do {
            try await runAll()
            print("fixture tests passed")
        } catch {
            fputs("fixture tests failed: \(error)\n", stderr)
            exit(1)
        }
    }

    private static func runAll() async throws {
        try testInstanceLockExcludesSecondOwnerAndRecovers()
        try testClaudeFreshCopy()
    }

    private static func testInstanceLockExcludesSecondOwnerAndRecovers() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let path = directory.appendingPathComponent("instance.lock")
        let first = SingleInstanceLock(), second = SingleInstanceLock()
        try expectEqual(try first.acquire(at: path), true)
        try expectEqual(try second.acquire(at: path), false)
        first.release()
        try expectEqual(try second.acquire(at: path), true)
        second.release()
    }

    private static func testClaudeFreshCopy() throws {
        var pending = ClaudeCopyGate(generation: 42, now: 0)
        var short = pending
        short.release(at: 0.1)
        try expectEqual(short.check(now: 1, generation: 43, confirmed: true, interrupted: false), .cancel)
        var early = pending
        try expectEqual(early.check(now: 1, generation: 43, confirmed: true, interrupted: false), .cancel)
        pending.release(at: 2)
        try expectEqual(pending.check(now: 2.1, generation: 42, confirmed: true, interrupted: false), .wait)
        try expectEqual(pending.check(now: 2.2, generation: 43, confirmed: false, interrupted: false), .wait)
        try expectEqual(pending.check(now: 2.3, generation: 43, confirmed: true, interrupted: false), .wait)
        try expectEqual(pending.check(now: 2.5, generation: 43, confirmed: false, interrupted: false), .wait)
        var competing = pending, interrupted = pending, expired = pending
        try expectEqual(competing.check(now: 3, generation: 44, confirmed: true, interrupted: false), .cancel)
        try expectEqual(interrupted.check(now: 3, generation: 43, confirmed: true, interrupted: true), .cancel)
        try expectEqual(expired.check(now: 11, generation: 43, confirmed: true, interrupted: false), .cancel)
        try expectEqual(pending.check(now: 3, generation: 43, confirmed: true, interrupted: false), .deliver)
        try expectEqual(pending.check(now: 4, generation: 43, confirmed: true, interrupted: false), .cancel)
    }

    private static func expectEqual<T: Equatable>(_ actual: T, _ expected: T) throws {
        if actual != expected {
            throw TestFailure("Expected \(expected), got \(actual)")
        }
    }

}

private struct TestFailure: Error {
    let message: String
    init(_ message: String) { self.message = message }
}
