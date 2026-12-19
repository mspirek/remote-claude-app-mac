import Foundation

/// One physical hold authorizes at most one fresh, stable copy. A competing
/// input, second write or timeout invalidates the entire attempt.
public struct ClaudeCopyGate {
    public enum Decision { case wait, cancel, deliver }
    private let generation: Int
    private let started: TimeInterval
    private var released: TimeInterval?
    private var changed: TimeInterval?
    private var finished = false

    public init(generation: Int, now: TimeInterval) {
        self.generation = generation
        started = now
    }

    public mutating func release(at now: TimeInterval) {
        guard released == nil, now - started >= 0.5 else { finished = true; return }
        released = now
    }

    public mutating func check(now: TimeInterval, generation current: Int, confirmed: Bool,
                               interrupted: Bool) -> Decision {
        guard !finished, !interrupted, now - started < 130,
              current == generation || current == generation + 1 else {
            finished = true
            return .cancel
        }
        guard let released else {
            if current == generation { return .wait }
            finished = true
            return .cancel
        }
        guard now - released < 8 else { finished = true; return .cancel }
        guard current != generation else { return .wait }
        if changed == nil { changed = now }
        guard confirmed, let changed, now - changed >= 0.25 else { return .wait }
        finished = true
        return .deliver
    }
}
