//
// Created by Paolo Prodossimo Lopes
// Open-source utility for testing - Use freely with attribution.
//

import Foundation

/// A synchronous test double that records inputs and returns a configured value.
///
/// Recording the input captures the return value and observers together.
///
/// Share this mock across tasks when both generic arguments are `Sendable`.
/// Both `observe` overloads require `@Sendable` closures. They run synchronously in
/// subscription order per call, outside the lock. Different calls may notify concurrently.
/// Observers may inspect or reconfigure the mock and make bounded nested calls.
///
/// ## Quick Example
/// ```swift
/// let mock = Mock<String, Bool>(true)
/// mock.mock(returning: false)
/// let result = mock.synchronize("input")
/// ```
///
/// ## Complete example
/// ```swift
/// protocol Interface {
///     func perform()
///     func performWithInput(input: Int)
///     func performWithReturn() -> String
///     func performWithInputAndReturn(input: Int) -> String
/// }
///
/// struct InterfaceMock: Interface {
///     let performMocked = Mock<Void, Void>()
///     let performWithInputMocked = Mock<Int, Void>()
///     let performWithReturnMocked = Mock<Void, String>("")
///     let performWithInputAndReturnMocked = Mock<Int, String>("")
///
///     func perform() {
///         performMocked.synchronize()
///     }
///
///     func performWithInput(input: Int) {
///         performWithInputMocked.synchronize(input)
///     }
///
///     func performWithReturn() -> String {
///         performWithReturnMocked.synchronize()
///     }
///
///     func performWithInputAndReturn(input: Int) -> String {
///         performWithInputAndReturnMocked.synchronize(input)
///     }
/// }
///
/// let interfaceMock = InterfaceMock()
/// interfaceMock.perform()
/// interfaceMock.performWithInput(input: 42)
/// interfaceMock.performWithReturnMocked.mock(returning: "Hello")
/// interfaceMock.performWithInputAndReturnMocked.mock(returning: "World")
///
/// #expect(interfaceMock.performMocked.wasCalled == true)
/// #expect(interfaceMock.performWithInputMocked.spies == [42])
/// #expect(interfaceMock.performWithReturnMocked.returnValue == "Hello")
/// ```
///
public final class Mock<Input, Output> {

    // MARK: - Private Properties

    private let state: MockState<Input, Output>

    // MARK: - Public Properties

    ///
    /// The value that will be returned when `synchronize` is called.
    ///
    public var returnValue: Output {
        state.returnValue
    }

    ///
    /// All input values that were passed to the mock.
    ///
    /// Use this to assert the sequence or content of invocations.
    ///
    public var spies: [Input] {
        state.spies
    }

    ///
    /// The number of times the mock was called.
    ///
    public var callCount: Int {
        state.callCount
    }

    ///
    /// Indicates whether the mock has been called at least once.
    ///
    public var wasCalled: Bool {
        state.callCount > 0
    }

    // MARK: - Initialization

    ///
    /// Initializes the mock with an initial return value.
    ///
    /// - Parameter initialValue: The value to be returned by default.
    ///
    public init(_ initialValue: Output) {
        state = MockState(initialValue)
    }

    // MARK: - Behavior

    ///
    /// Simulates an invocation of the dependency, recording the input and returning the mocked output.
    ///
    /// - Parameter input: The input to store and forward to observers.
    /// - Returns: The value currently set in `returnValue`.
    ///
    /// - Example:
    /// ```swift
    /// let result = mock.synchronize("data") // Triggers observers, stores input
    /// ```
    ///
    @discardableResult public func synchronize(_ input: Input) -> Output {
        state.record(input).output
    }

    ///
    /// Sets a new return value for future calls.
    ///
    /// - Parameter returning: The value to be returned by subsequent `synchronize` calls.
    ///
    public func mock(returning: Output) {
        state.setOutput(returning)
    }

    // MARK: - Observation

    ///
    /// Adds an observer that receives the input whenever the mock is called.
    ///
    /// - Parameter completion: A closure that receives the input.
    ///
    public func observe(_ completion: @escaping @Sendable (Input) -> Void) {
        state.observe(completion)
    }

    ///
    /// Adds an observer that is triggered on each call regardless of input.
    ///
    /// - Parameter completion: A closure called every time `synchronize` is invoked.
    ///
    public func observe(_ completion: @escaping @Sendable () -> Void) {
        state.observe { _ in completion() }
    }
}

extension Mock: Sendable where Input: Sendable, Output: Sendable {}
