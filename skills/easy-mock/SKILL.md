---
name: easy-mock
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

## Exercise the subject with Swift Testing

```swift
import EasyMock
import Testing

protocol Directory {
    func name(for id: Int) async throws -> String
}

struct DirectoryDouble: Directory {
    let lookup = AsyncThrowableMock<Int, String>("Ada")

    func name(for id: Int) async throws -> String {
        try await lookup.synchronize(id)
    }
}

struct Greeting {
    let directory: any Directory

    func message(for id: Int) async throws -> String {
        let name = try await directory.name(for: id)
        return "Hello, \(name)!"
    }
}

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

For an XCTest target, reuse the double and subject above. Import XCTest instead of Testing and replace the test function with this test case. Await the result before using synchronous assertion autoclosures.

```swift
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

- Use `wasCalled` for presence, `callCount` for frequency, and `spies` for the recorded inputs. Check only what matters for the behavior under test. Concurrent calls have no guaranteed order.
- Use a fresh double per test. Calls and observers accumulate. Register `observe { input in … }` or a zero-argument closure before exercising the subject. Keep callbacks short and never reenter the same mock from its observer.
- Configure before starting concurrent work and inspect after it finishes. The mocks use `@unchecked Sendable`. Concurrent reads and configuration changes can race.
- Use `mock(delay:)` only for async methods where latency matters. Pass a small nonnegative interval in seconds. `AsyncMock` records before waiting and `AsyncThrowableMock` records after waiting. The delay ignores cancellation. Use explicit signals for coordination and a dedicated fake for cancellation behavior.
- Run the affected tests with the consumer’s test command. For a Swift package, run `swift test` from the package root.
