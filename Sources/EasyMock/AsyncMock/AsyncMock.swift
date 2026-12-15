//
// Created by Paolo Prodossimo Lopes
// Open-source utility for Testing - Use freely with attribution.
//

import Foundation

/// Um mock assíncrono que registra a entrada e notifica os observadores antes da espera.
///
/// O registro fixa o retorno, o atraso e a lista de observadores. Cancelar a tarefa pode
/// encurtar a espera e preserva o retorno configurado.
///
/// Compartilhe o mock entre tarefas quando os dois tipos genéricos forem `Sendable`.
/// As duas formas de `observe` exigem closures `@Sendable`. Elas executam de forma síncrona
/// na ordem de inscrição por chamada, fora do bloqueio. Chamadas distintas podem notificar
/// ao mesmo tempo. Observadores podem consultar e reconfigurar o mock ou fazer uma chamada
/// aninhada com condição de parada.
///
/// ## Quick Example
/// ```swift
/// let mock = AsyncMock<String, Bool>(true)
/// mock.mock(delay: 1.0)
/// let result = await mock.synchronize("loadUser")
/// XCTAssertTrue(result)
/// XCTAssertEqual(mock.spies, ["loadUser"])
/// ```
///
/// ## Complete example
/// ```swift
/// protocol AsyncInterface {
///     func load() async
///     func fetch(id: Int) async
///     func fetchMessage() async -> String
///     func fetchTitle(id: Int) async -> String
/// }
///
/// struct AsyncInterfaceMock: AsyncInterface {
///     let loadMocked = AsyncMock<Void, Void>(())
///     let fetchMocked = AsyncMock<Int, Void>(())
///     let fetchMessageMocked = AsyncMock<Void, String>("default")
///     let fetchTitleMocked = AsyncMock<Int, String>("none")
///
///     func load() async {
///         await loadMocked.synchronize()
///     }
///
///     func fetch(id: Int) async {
///         await fetchMocked.synchronize(id)
///     }
///
///     func fetchMessage() async -> String {
///         await fetchMessageMocked.synchronize()
///     }
///
///     func fetchTitle(id: Int) async -> String {
///         await fetchTitleMocked.synchronize(id)
///     }
/// }
///
/// let mock = AsyncInterfaceMock()
/// mock.loadMocked.mock(delay: 0.5)
/// mock.fetchMessageMocked.mock(returning: "Hello")
/// mock.fetchTitleMocked.mock(returning: "Swift")
///
/// let message = await mock.fetchMessage()
/// let title = await mock.fetchTitle(id: 1)
///
/// #expect(message == "Hello")
/// #expect(title == "Swift")
/// #expect(mock.fetchTitleMocked.callCount == 1)
/// ```
///
@available(iOS 13.0, *)
@available(macOS 10.15, *)
@available(tvOS 13.0, *)
@available(watchOS 6.0, *)
@available(visionOS 1.0, *)
public final class AsyncMock<Input, Output> {

    // MARK: - Private Properties

    private let state: MockState<Input, Output>
    private let sleeper: Sleeper

    // MARK: - Initialization

    ///
    /// Cria um mock assíncrono com um valor inicial de retorno.
    ///
    /// - Parameter initialValue: Valor padrão a ser retornado pelas chamadas.
    ///
    public convenience init(_ initialValue: Output) {
        self.init(initialValue, sleeper: .live)
    }

    init(_ initialValue: Output, sleeper: Sleeper) {
        self.state = MockState(initialValue)
        self.sleeper = sleeper
    }

    // MARK: - Public Properties

    ///
    /// Valor atual que será retornado pelas chamadas de `synchronize`.
    ///
    public var returnValue: Output {
        state.returnValue
    }

    ///
    /// Lista de entradas registradas por chamadas anteriores.
    ///
    public var spies: [Input] {
        state.spies
    }

    ///
    /// Quantidade de vezes que `synchronize` foi chamado.
    ///
    public var callCount: Int {
        state.callCount
    }

    ///
    /// Indica se o mock já foi chamado ao menos uma vez.
    ///
    public var wasCalled: Bool {
        state.callCount > 0
    }

    // MARK: - Behavior

    ///
    /// Simula uma chamada assíncrona:
    /// - Registra a entrada
    /// - Notifica os observadores e aguarda o atraso capturado no registro
    /// - Retorna o valor configurado
    ///
    /// - Parameter input: Valor de entrada a ser registrado.
    /// - Returns: Valor atualmente configurado em `returnValue`.
    ///
    /// - Example:
    /// ```swift
    /// let mock = AsyncMock<String, Int>(1)
    /// mock.mock(delay: 2.0)
    /// let result = await mock.synchronize("ping") // Após 2s, retorna 1
    /// ```
    ///
    @discardableResult
    public func synchronize(_ input: Input) async -> Output {
        let result = state.record(input)
        await sleeper.wait(result.delay)
        return result.output
    }

    ///
    /// Configura um atraso (em segundos) antes de retornar o valor.
    ///
    /// - Parameter delay: Duração do atraso artificial.
    ///
    /// - Example:
    /// ```swift
    /// mock.mock(delay: 0.3) // adiciona 300ms de simulação
    /// ```
    ///
    public func mock(delay: Double) {
        state.setDelay(delay)
    }

    ///
    /// Define um novo valor de retorno para as chamadas.
    ///
    /// - Parameter output: Valor que será retornado pelas próximas chamadas de `synchronize`.
    ///
    public func mock(returning output: Output) {
        state.setOutput(output)
    }

    // MARK: - Observation

    ///
    /// Adiciona um observador que será chamado com o valor de entrada a cada chamada.
    ///
    /// - Parameter completion: Closure que recebe o input.
    ///
    public func observe(_ completion: @escaping @Sendable (Input) -> Void) {
        state.observe(completion)
    }

    ///
    /// Adiciona um observador que será chamado em toda chamada, independentemente do input.
    ///
    /// - Parameter completion: Closure a ser executada.
    ///
    public func observe(_ completion: @escaping @Sendable () -> Void) {
        state.observe { _ in completion() }
    }
}

@available(iOS 13.0, *)
@available(macOS 10.15, *)
@available(tvOS 13.0, *)
@available(watchOS 6.0, *)
@available(visionOS 1.0, *)
extension AsyncMock: Sendable where Input: Sendable, Output: Sendable {}
