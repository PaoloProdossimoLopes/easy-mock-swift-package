import Foundation

/// Each mock owns one state. All mutable fields are accessed under the same lock.
final class MockState<Input, Output> {
    typealias Observer = @Sendable (Input) -> Void

    private let lock = NSLock()
    private var inputs: [Input] = []
    private var observers: [Observer] = []
    private var output: Output
    private var error: Error?
    private var delay: Double = 0

    init(_ output: Output) {
        self.output = output
    }

    var spies: [Input] { lock.withLock { inputs } }
    var callCount: Int { lock.withLock { inputs.count } }
    var returnValue: Output { lock.withLock { output } }
    var currentDelay: Double { lock.withLock { delay } }

    func setOutput(_ value: Output) {
        // Release the replaced value after unlocking, since deinit may call back into the mock.
        var previous = value
        lock.withLock { swap(&output, &previous) }
        withExtendedLifetime(previous) {}
    }

    func setError(_ value: Error?) {
        var previous = value
        lock.withLock { swap(&error, &previous) }
        withExtendedLifetime(previous) {}
    }

    func setDelay(_ value: Double) {
        lock.withLock { delay = value }
    }

    func observe(_ observer: @escaping Observer) {
        lock.withLock { observers.append(observer) }
    }

    func record(_ input: Input) -> (output: Output, error: Error?, delay: Double) {
        let (result, callbacks) = lock.withLock {
            inputs.append(input)
            return ((output, error, delay), observers)
        }
        // Callbacks may register more observers or make a nested call.
        for callback in callbacks {
            callback(input)
        }
        return result
    }
}

// The lock protects every read and write. Only snapshots of transferable values
// and @Sendable observers leave the critical section when shared between tasks.
extension MockState: @unchecked Sendable where Input: Sendable, Output: Sendable {}
