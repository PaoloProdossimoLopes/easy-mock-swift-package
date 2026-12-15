@available(iOS 13.0, *)
@available(macOS 10.15, *)
struct Sleeper: Sendable {
    let wait: @Sendable (Double) async -> Void

    static let live = Sleeper { delay in
        guard delay > 0 else { return }
        // Cancellation shortens the simulated latency without changing the mock result.
        try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
    }
}
