# EasyMock

## Commands

Run `swift test` from the repository root with Swift 6.2 or later. The tests use backticks to include spaces in function names.

## Structure

- `Package.swift` defines the `EasyMock` library and the `EasyMockTests` test target.
- `Sources/EasyMock/` groups each mock with its `Void` input and output extensions. `Mock/` and `ThrowableMock/` handle synchronous calls. `AsyncMock/` and `AsyncThrowableMock/` use `Sleeper.swift` to simulate delays.
- `Tests/EasyMockTests/` contains one Swift Testing suite per mock and one for `Sleeper`.
- `.github/workflows/` runs `swift test` on macOS for pushes and pull requests targeting `main`.
- `.swiftpm/xcode/xcshareddata/xcschemes/` contains the shared EasyMock scheme. It selects `EasyMock.xctestplan` at the repository root for randomized test order and the EasyMock coverage target in Xcode. Keep the scheme and plan together.
- `skills/easy-mock-swift-package-guide/SKILL.md` guides coding agents using EasyMock in consumer projects.
- `README.md` is the English guide. Keep `i18n/README.pt-BR.md` and `i18n/README.es.md` in sync with it, including code examples and language links.
- `AGENTS.md` contains these repository instructions.
