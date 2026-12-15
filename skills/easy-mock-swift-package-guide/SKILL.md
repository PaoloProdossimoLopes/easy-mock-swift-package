---
name: easy-mock-swift-package-guide
description: Write or refactor Swift unit tests using the EasyMock Swift package. Use when adding EasyMock to a test target, replacing hand-written protocol doubles, stubbing sync or async results and errors, or checking calls with Swift Testing or XCTest.
---

# EasyMock for Swift tests

## Set up the test target

Check the existing package dependencies and test framework first. For SwiftPM, add `.package(url: "https://github.com/PaoloProdossimoLopes/easy-mock-swift-package.git", from: "0.1.0")` once and include `.product(name: "EasyMock", package: "easy-mock-swift-package")` in the test target’s dependencies. In Xcode, add the same URL and select the EasyMock product for the test target. Use `import EasyMock` in test code.

## Match the dependency

Conform a test double to the protocol the subject already accepts. Give each requirement its own stored `let` mock. Forward the arguments exactly once in the protocol method. Inject the double, exercise the subject, and check the stored mock on that same instance.

| Requirement | Stored mock | Forwarding expression |
| --- | --- | --- |
| `(I) -> O` | `Mock<I, O>` | `call.synchronize(input)` |
| `(I) throws -> O` | `ThrowableMock<I, O>` | `try call.synchronize(input)` |
| `(I) async -> O` | `AsyncMock<I, O>` | `await call.synchronize(input)` |
| `(I) async throws -> O` | `AsyncThrowableMock<I, O>` | `try await call.synchronize(input)` |

- Pass the initial output to the initializer. For a method returning nothing, use `Void` as output and initialize with `()`, as in `Mock<String, Void>()`.
- For no arguments, use `Void` as input and call `synchronize()`. For several arguments, pass a single tuple or a small input struct. Prefer an `Equatable` struct when comparing the full input history.
- Set the next result with `mock(returning:)`. It persists until changed. A throwing mock still needs an initial value for a non-void output. Use a valid fixture.
- Set an error with `mock(throwing:)`. Clear it with `mock(throwing: nil)` before expecting success. Changing the return value preserves the error. Failed calls count and notify observers too.

## Shared example

Both tests exercise `Greeting` through the same `Directory` protocol. Use these declarations and the double below with either test framework.

```swift
protocol Directory {
    func name(for id: Int) async throws -> String
}

struct Greeting {
    let directory: any Directory

    func message(for id: Int) async throws -> String {
        let name = try await directory.name(for: id)
        return "Hello, \(name)!"
    }
}
```

### `DirectoryDouble.swift`

Keep each `*Double` in its own file in the test target so multiple tests can reuse it.

```swift
import EasyMock

struct DirectoryDouble: Directory {
    let lookup = AsyncThrowableMock<Int, String>("Ada")

    func name(for id: Int) async throws -> String {
        try await lookup.synchronize(id)
    }
}
```

## Exercise the subject with Swift Testing

```swift
import EasyMock
import Testing

@Test func greetsTheRequestedPerson() async throws {
    let directory = DirectoryDouble()
    directory.lookup.mock(returning: "Sam")
    let greeting = Greeting(directory: directory)

    let message = try await greeting.message(for: 7)

    #expect(message == "Hello, Sam!")
    #expect(directory.lookup.spies == [7])
}
```

## Check failures with XCTest

Await the result before using synchronous XCTest assertions.

```swift
import EasyMock
import XCTest

final class GreetingTests: XCTestCase {
    enum Failure: Error { case offline }

    func testPropagatesFailure() async throws {
        let directory = DirectoryDouble()
        directory.lookup.mock(throwing: Failure.offline)
        let greeting = Greeting(directory: directory)

        do {
            _ = try await greeting.message(for: 7)
            XCTFail("Expected the directory error")
        } catch Failure.offline {
            XCTAssertEqual(directory.lookup.callCount, 1)
        }
    }
}
```

## Keep assertions deterministic

All four stored mocks (`Mock`, `ThrowableMock`, `AsyncMock`, and `AsyncThrowableMock`) expose the same call history. Choose the property that matches the behavior under test.

| Property | What it tells you |
| --- | --- |
| `wasCalled: Bool` | Whether the mock recorded at least one call. |
| `callCount: Int` | How many calls the mock recorded, including calls that threw an error. |
| `spies: [Input]` | The inputs in the order the mock recorded them. Concurrent calls have no guaranteed order. |

`returnValue: Output` is the configured output on all four mocks. Reading it does not prove that a call occurred or succeeded. Assert on the subject’s result or error to check the outcome.

- Use a fresh double per test. Calls and observers accumulate. Each read is independent. To compare the count and contents while tasks run, take one copy of `spies` and use its `count`.
- Share a mock across tasks only when both generic arguments are `Sendable`. Pass a transferable ID or keep a non-transferable model and its mock in the same isolation domain.
- Both `observe` overloads require `@Sendable`. Replace a captured mutable array with a synchronized collector. For example, use `let events = Mock<Int, Void>()` and `mock.observe { events.synchronize($0) }` for an integer input.
- Calls can overlap with reads, configuration changes and new observers. Each call captures the result, error and observers when it records the input. Observers run synchronously in subscription order per call, including on failure. They may overlap across calls, inspect or reconfigure the mock, and make bounded nested calls. An error changed by a callback affects only calls recorded afterwards.
- Use small nonnegative delays in seconds. Each async call captures its delay at the start. `AsyncMock` records and notifies before waiting. `AsyncThrowableMock` does both afterwards, so changes during the wait can affect its result. Coordinate tests with signals. Cancellation can shorten the wait but preserves the configured outcome. Explicitly stub `CancellationError()` to simulate a cancellation failure.
- Run the affected tests with the consumer’s test command. For a Swift package, run `swift test` from the package root.
