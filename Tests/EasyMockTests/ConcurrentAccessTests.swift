@testable import EasyMock

import Dispatch
import Testing

private protocol ConcurrentMock: Sendable {
    var spies: [Int] { get }
    var callCount: Int { get }
    var wasCalled: Bool { get }
    var returnValue: Int { get }
    func synchronize(_ input: Int) async throws -> Int
    func observe(_ observer: @escaping @Sendable (Int) -> Void)
}

extension Mock: ConcurrentMock where Input == Int, Output == Int {}
extension ThrowableMock: ConcurrentMock where Input == Int, Output == Int {}
extension AsyncMock: ConcurrentMock where Input == Int, Output == Int {}
extension AsyncThrowableMock: ConcurrentMock where Input == Int, Output == Int {}

@Suite("Concurrent access")
struct ConcurrentAccessTests {
    private enum Failure: Error { case expected }

    @Test
    func `should protect synchronous calls during reconfiguration`() async {
        let mock = Mock<Int, Int>(0)
        await exercise(mock) { mock.mock(returning: $0) }
    }

    @Test
    func `should protect throwing calls during reconfiguration`() async {
        let mock = ThrowableMock<Int, Int>(0)
        await exercise(mock) { value in
            mock.mock(returning: value)
            mock.mock(throwing: value == 0 ? Failure.expected : nil)
        }
    }

    @Test
    func `should protect async calls during reconfiguration`() async {
        let mock = AsyncMock<Int, Int>(0)
        await exercise(mock) { value in
            mock.mock(returning: value)
            mock.mock(delay: Double(value) / 1_000_000)
        }
    }

    @Test
    func `should protect async throwing calls during reconfiguration`() async {
        let mock = AsyncThrowableMock<Int, Int>(0)
        await exercise(mock) { value in
            mock.mock(returning: value)
            mock.mock(throwing: value == 0 ? Failure.expected : nil)
            mock.mock(delay: Double(value) / 1_000_000)
        }
    }

    private func exercise(
        _ mock: some ConcurrentMock,
        configure: @escaping @Sendable (Int) -> Void
    ) async {
        let inputs = Array(0..<100)
        let histories = Recorder<[Int]>()
        let notifications = Recorder<Int>()
        mock.observe { notifications.append($0) }

        await withTaskGroup(of: Void.self) { group in
            for input in inputs {
                group.addTask {
                    do {
                        let result = try await mock.synchronize(input)
                        #expect(result == 0 || result == 1)
                    } catch Failure.expected {
                        // Configured failures still have to record and notify exactly once.
                    } catch {
                        Issue.record(error)
                    }
                }
                group.addTask {
                    configure(input % 2)
                    mock.observe { _ in }
                    histories.append(mock.spies)
                    #expect((0...inputs.count).contains(mock.callCount))
                    #expect([0, 1].contains(mock.returnValue))
                    _ = mock.wasCalled
                }
            }
        }

        let history = mock.spies
        #expect(history.sorted() == inputs)
        #expect(notifications.values.sorted() == inputs)
        #expect(mock.callCount == inputs.count)
        #expect(mock.wasCalled)
        #expect(histories.values.allSatisfy { history.starts(with: $0) })
    }

    @Test
    func `should use a separate snapshot for a nested call`() {
        let mock = Mock<Int, String>("first")
        let events = Recorder<String>()
        mock.observe { [weak mock] input in
            events.append("a\(input)")
            guard input == 1, let mock else { return }
            #expect(mock.spies == [1])
            mock.mock(returning: "next")
            mock.observe { events.append("c\($0)") }
            #expect(mock.synchronize(2) == "next")
        }
        mock.observe { events.append("b\($0)") }

        #expect(mock.synchronize(1) == "first")
        #expect(mock.spies == [1, 2])
        #expect(events.values == ["a1", "a2", "b2", "c2", "b1"])
    }

    @Test
    func `should retain the captured error when a callback clears it`() {
        let mock = ThrowableMock<Int, String>("ok")
        mock.mock(throwing: Failure.expected)
        let events = Recorder<String>()
        mock.observe { [weak mock] input in
            events.append("a\(input)")
            guard input == 1, let mock else { return }
            mock.mock(throwing: nil)
            mock.observe { events.append("c\($0)") }
            do {
                #expect(try mock.synchronize(2) == "ok")
            } catch {
                Issue.record(error)
            }
        }

        mock.observe { events.append("b\($0)") }
        #expect(throws: Failure.expected) { try mock.synchronize(1) }
        #expect(mock.spies == [1, 2])
        #expect(events.values == ["a1", "a2", "b2", "c2", "b1"])
    }

    @Test
    func `replacing a value allows its deinitializer to read the mock`() {
        final class Token {
            var onRelease: (() -> Void)?
            deinit { onRelease?() }
        }

        let mock = Mock<Void, Token>(Token())
        var count: Int?
        mock.returnValue.onRelease = { [weak mock] in count = mock?.callCount }
        mock.mock(returning: Token())
        #expect(count == 0)
    }

    @Test
    func `another call can finish while the first observer is running`() {
        let mock = Mock<Int, Void>()
        checkOverlap(observe: mock.observe, call: mock.synchronize)
    }

    @Test
    func `throwing calls can notify concurrently`() {
        let mock = ThrowableMock<Int, Void>()
        mock.mock(throwing: Failure.expected)
        checkOverlap(observe: mock.observe) { input in
            #expect(throws: Failure.expected) { try mock.synchronize(input) }
        }
    }

    @available(macOS 15.4, iOS 18.4, tvOS 18.4, watchOS 11.4, visionOS 2.4, *)
    @Test
    func `async calls can notify concurrently`() {
        let mock = AsyncMock<Int, Void>()
        checkOverlap(observe: mock.observe) { input in
            runOnSeparateQueue { await mock.synchronize(input) }
        }
    }

    @available(macOS 15.4, iOS 18.4, tvOS 18.4, watchOS 11.4, visionOS 2.4, *)
    @Test
    func `async throwing calls can notify concurrently`() {
        let mock = AsyncThrowableMock<Int, Void>()
        mock.mock(throwing: Failure.expected)
        checkOverlap(observe: mock.observe) { input in
            runOnSeparateQueue {
                await #expect(throws: Failure.expected) { try await mock.synchronize(input) }
            }
        }
    }

    // Each blocked observer needs its own executor, independent of the cooperative pool.
    @available(macOS 15.4, iOS 18.4, tvOS 18.4, watchOS 11.4, visionOS 2.4, *)
    private func runOnSeparateQueue(_ call: @escaping @Sendable () async -> Void) {
        let finished = DispatchSemaphore(value: 0)
        let task = Task(executorPreference: DispatchQueue(label: "EasyMockTests.call")) {
            defer { finished.signal() }
            await call()
        }
        defer { task.cancel() }
        #expect(finished.wait(timeout: .now() + 10) == .success)
    }

    private func checkOverlap(
        observe: (@escaping @Sendable (Int) -> Void) -> Void,
        call: @escaping @Sendable (Int) -> Void
    ) {
        let started = DispatchSemaphore(value: 0)
        let resume = DispatchSemaphore(value: 0)
        let finished = DispatchGroup()
        let events = Recorder<String>()
        observe { input in
            if input == 1 {
                started.signal()
                #expect(resume.wait(timeout: .now() + 5) == .success)
            }
            events.append("observed \(input)")
        }

        DispatchQueue.global().async(group: finished) {
            call(1)
            events.append("returned 1")
        }
        #expect(started.wait(timeout: .now() + 5) == .success)
        call(2)
        events.append("returned 2")
        resume.signal()
        #expect(finished.wait(timeout: .now() + 5) == .success)
        #expect(events.values == ["observed 2", "returned 2", "observed 1", "returned 1"])
    }
}
