**English** · [Português (Brasil)](i18n/README.pt-BR.md) · [Español](i18n/README.es.md)

[![Swift](https://github.com/PaoloProdossimoLopes/easy-mock-swift-package/actions/workflows/build_and_test_packages.yml/badge.svg)](https://github.com/PaoloProdossimoLopes/easy-mock-swift-package/actions/workflows/build_and_test_packages.yml)

# Simulate. Test. Verify

A lightweight and expressive library for unit testing in Swift — supporting `async/await`, delays, error simulation, and call tracking.

## Overview

**EasyMock** is a test utility designed for creating mock objects (test doubles) in Swift with minimal setup and maximum readability.

It’s ideal for testing interactions, async flows, and error handling — without boilerplate.

### ✨ Features

- ✅ Controlled input/output (stubbing)
- 🔍 Call tracking (spies)
- ⏱ Simulated delays (like network latency)
- 🌀 Full `async/await` support
- ❗ Error simulation (`throw`)
- 🧪 Designed for clarity in unit tests

## Why Use EasyMock?

### Replace This:

```swift
final class AuthenticatorMock: Authenticator {
    private(set) var authenticateCallCount = 0
    private(set) var wasCalledWithCredential: Credential?
    var credentialDelay: Double?
    var authenticateStub = makeAnyAuthenticated()
    var authenticateErrorStub: Error?

    func authenticate(_ credential: Credential) async throws -> Authenticated {
        if let delay = credentialDelay {
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }

        if let authenticateErrorStub {
            throw authenticateErrorStub
        }

        authenticateCallCount += 1
        wasCalledWithCredential = credential
        return authenticateStub
    }
}
```

### With This:

```swift
struct AuthenticatorMock: Authenticator {
    let authenticateMocked = AsyncThrowableMock<Credential, Authenticated>(makeAnyAuthenticated())

    func authenticate(_ credential: Credential) async throws -> Authenticated {
        try await authenticateMocked.synchronize(credential)
    }
}
```

## Installation

### Using Swift Package Manager

In Xcode, add `https://github.com/PaoloProdossimoLopes/easy-mock-swift-package.git` as a package dependency and select the `EasyMock` product for your test target.

If you use a `Package.swift` manifest, add the package to your dependencies.

```swift
dependencies: [
    .package(
        url: "https://github.com/PaoloProdossimoLopes/easy-mock-swift-package.git",
        from: "0.1.0"
    )
]
```

Then add the `EasyMock` product to your test target.

```swift
.testTarget(
    name: "YourAppTests",
    dependencies: [
        .product(name: "EasyMock", package: "easy-mock-swift-package")
    ]
)
```

### Coding agents

The [easy-mock-swift-package-guide skill](skills/easy-mock-swift-package-guide/SKILL.md) shows coding agents how to build protocol doubles and verify calls with Swift Testing or XCTest. From your project directory, run

```sh
npx skills add PaoloProdossimoLopes/easy-mock-swift-package --skill easy-mock-swift-package-guide
```

For manual installation, copy the entire [easy-mock-swift-package-guide folder](skills/easy-mock-swift-package-guide) into your agent’s project skills directory, such as `.agents/skills/`. Install the Swift package separately in your test target.

## Examples

### Basic Mock

```swift
let mock = Mock<String, Bool>(true)
let result = mock.synchronize("input")

#expect(mock.spies == ["input"])
#expect(result == true)
```

### AsyncMock

```swift
let asyncMock = AsyncMock<Void, String>("Done")
asyncMock.mock(delay: 1.0)

let result = await asyncMock.synchronize()
#expect(result == "Done")
```

### ThrowableMock

```swift
enum LoginError: Error { case invalid }

let mock = ThrowableMock<String, Bool>(false)
mock.mock(throwing: LoginError.invalid)

XCTAssertThrowsError(try mock.synchronize("admin"))
```

### AsyncThrowableMock

```swift
let asyncMock = AsyncThrowableMock<String, Int>(42)
asyncMock.mock(delay: 0.5)
asyncMock.mock(throwing: nil)

let value = try await asyncMock.synchronize("ping")
XCTAssertEqual(value, 42)
```

## Migrating to Swift 6 concurrency

All four mocks conform to `Sendable` only when both `Input` and `Output` do. To share a mock across tasks, use transferable values such as an `Int` ID. If you need a mutable, non-`Sendable` model, keep the mock and the model within the same isolation domain.

Both forms of `observe` require `@Sendable` closures. Replace a captured mutable array with a synchronized collector. This example uses a second mock to track notifications. To check only the calls, read `mock.spies` directly.

```swift
import EasyMock
import Testing

@Test func collectsConcurrentInputs() async {
    let mock = AsyncMock<Int, String>("ok")
    let received = Mock<Int, Void>()
    mock.observe { received.synchronize($0) }

    await withTaskGroup(of: Void.self) { group in
        for id in 1...3 {
            group.addTask { await mock.synchronize(id) }
        }
    }

    #expect(received.spies.sorted() == [1, 2, 3])
}
```

You can read history, change configuration and add observers while calls run. Each operation is independent. For a consistent count and list, read `spies` once and use that array’s `count`.

| Mock | When it records the input and notifies observers |
| --- | --- |
| `Mock`, `ThrowableMock` | Immediately, even on failure |
| `AsyncMock` | Before the delay |
| `AsyncThrowableMock` | After the delay, even on failure |

Each call captures the return value, error and observer list when it records the input. Callbacks run in registration order for each call and finish before it returns or throws. Different calls can notify concurrently. An observer can inspect or reconfigure the mock and make a bounded nested call. Changing the error inside an observer now affects only calls recorded afterwards.

Both async mocks take the delay at the start of the call. Cancellation can shorten the wait while preserving the configured result. To simulate a cancellation error, set `mock(throwing: CancellationError())` on a throwing mock.

## Supported Platforms

- iOS 13+
- macOS 10.15+
- Swift 6.0+

## Author

Created by [Paolo Prodossimo Lopes](https://github.com/PaoloProdossimoLopes)

Feel free to contribute, open issues, or suggest improvements.
