@testable import EasyMock

import Testing

/// Signals the delay for each call. Finishing the stream also lets later calls through.
private struct ControlledWait: Sendable {
    private let started = AsyncStream<Double>.makeStream()
    private let release = AsyncStream<Void>.makeStream()

    var sleeper: Sleeper {
        Sleeper { delay in
            started.continuation.yield(delay)
            for await _ in release.stream {}
        }
    }

    func nextDelay() async -> Double? {
        var iterator = started.stream.makeAsyncIterator()
        return await iterator.next()
    }

    func resume() {
        release.continuation.finish()
    }
}

@Suite("Async call timing", .timeLimit(.minutes(1)))
struct AsyncCallTests {
    private enum Failure: Error { case offline }

    @Test(arguments: [false, true])
    func `async mock captures the result and observers before waiting`(cancel: Bool) async {
        let wait = ControlledWait()
        let mock = AsyncMock<Int, String>("A", sleeper: wait.sleeper)
        let events = Recorder<Int>()
        mock.mock(delay: 1)
        mock.observe { events.append($0) }

        let task = Task { await mock.synchronize(1) }
        #expect(await wait.nextDelay() == 1)
        #expect(mock.spies == [1])
        #expect(events.values == [1])

        mock.mock(delay: 2)
        mock.mock(returning: "B")
        mock.observe { events.append(-$0) }
        if cancel { task.cancel() } else { wait.resume() }
        #expect(await task.value == "A")
        #expect(mock.spies == [1])
        #expect(events.values == [1])

        wait.resume()
        #expect(await mock.synchronize(2) == "B")
        #expect(await wait.nextDelay() == 2)
        #expect(events.values == [1, 2, -2])
    }

    @Test(arguments: [false, true])
    func `async throwable mock captures the result and observers after waiting`(cancel: Bool) async throws {
        let wait = ControlledWait()
        let mock = AsyncThrowableMock<Int, String>("A", sleeper: wait.sleeper)
        let events = Recorder<Int>()
        mock.mock(delay: 1)
        mock.mock(throwing: Failure.offline)
        mock.observe { events.append($0) }

        let task = Task { try await mock.synchronize(1) }
        #expect(await wait.nextDelay() == 1)
        #expect(mock.spies.isEmpty)
        #expect(events.values.isEmpty)

        mock.mock(delay: 2)
        mock.mock(returning: "B")
        mock.mock(throwing: nil)
        mock.observe { events.append(-$0) }
        if cancel { task.cancel() } else { wait.resume() }
        #expect(try await task.value == "B")
        #expect(mock.spies == [1])
        #expect(events.values == [1, -1])

        wait.resume()
        #expect(try await mock.synchronize(2) == "B")
        #expect(await wait.nextDelay() == 2)
        #expect(events.values == [1, -1, 2, -2])
    }

    @Test(arguments: [false, true])
    func `cancellation preserves the configured failure and notification`(explicitCancellation: Bool) async {
        let wait = ControlledWait()
        let mock = AsyncThrowableMock<Int, Int>(0, sleeper: wait.sleeper)
        mock.mock(delay: 1)
        let events = Recorder<Int>()
        mock.observe { [weak mock] input in
            events.append(input)
            mock?.mock(throwing: nil)
        }

        let task = Task { try await mock.synchronize(1) }
        #expect(await wait.nextDelay() == 1)
        if explicitCancellation {
            mock.mock(throwing: CancellationError())
        } else {
            mock.mock(throwing: Failure.offline)
        }
        task.cancel()

        if explicitCancellation {
            await #expect(throws: CancellationError.self) { try await task.value }
        } else {
            await #expect(throws: Failure.offline) { try await task.value }
        }
        #expect(mock.spies == [1])
        #expect(events.values == [1])
    }
}
