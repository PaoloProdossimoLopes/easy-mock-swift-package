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

The [easy-mock skill](skills/easy-mock/SKILL.md) shows coding agents how to build protocol doubles and verify calls with Swift Testing or XCTest. From your project directory, run

```sh
npx skills add PaoloProdossimoLopes/easy-mock-swift-package --skill easy-mock
```

For manual installation, copy the entire [easy-mock folder](skills/easy-mock) into your agent’s project skills directory, such as `.agents/skills/`. Install the Swift package separately in your test target.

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

## Supported Platforms

- iOS 13+
- macOS 10.15+
- Swift 6.0+

## Author

Created by [Paolo Prodossimo Lopes](https://github.com/PaoloProdossimoLopes)

Feel free to contribute, open issues, or suggest improvements.
