[English](../README.md) · **Português (Brasil)** · [Español](README.es.md)

[![Swift](https://github.com/PaoloProdossimoLopes/easy-mock-swift-package/actions/workflows/build_and_test_packages.yml/badge.svg)](https://github.com/PaoloProdossimoLopes/easy-mock-swift-package/actions/workflows/build_and_test_packages.yml)

# Simule. Teste. Verifique.

Uma biblioteca leve para testes unitários em Swift, com suporte a `async/await`, simulação de atrasos e erros e registro de chamadas.

## Visão geral

Com o **EasyMock**, você cria dublês de teste em Swift com pouca configuração e mantém os testes fáceis de ler.

Use a biblioteca para testar interações, fluxos assíncronos e tratamento de erros sem repetir código.

### ✨ Recursos

- ✅ Controle de entradas e saídas (stubs)
- 🔍 Registro de chamadas (spies)
- ⏱ Simulação de atrasos, como a latência de rede
- 🌀 Suporte completo a `async/await`
- ❗ Simulação de erros (`throw`)
- 🧪 Testes unitários fáceis de ler

## Por que usar o EasyMock?

### Implementação manual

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

### Com o EasyMock

```swift
struct AuthenticatorMock: Authenticator {
    let authenticateMocked = AsyncThrowableMock<Credential, Authenticated>(makeAnyAuthenticated())

    func authenticate(_ credential: Credential) async throws -> Authenticated {
        try await authenticateMocked.synchronize(credential)
    }
}
```

## Instalação

### Com o Swift Package Manager

No Xcode, adicione `https://github.com/PaoloProdossimoLopes/easy-mock-swift-package.git` como dependência de pacote e selecione o produto `EasyMock` para o target de testes.

Se você usa um manifesto `Package.swift`, adicione o pacote às dependências.

```swift
dependencies: [
    .package(
        url: "https://github.com/PaoloProdossimoLopes/easy-mock-swift-package.git",
        from: "0.1.0"
    )
]
```

Em seguida, adicione o produto `EasyMock` ao target de testes.

```swift
.testTarget(
    name: "YourAppTests",
    dependencies: [
        .product(name: "EasyMock", package: "easy-mock-swift-package")
    ]
)
```

### Agentes de codificação

A [skill easy-mock-swift-package-guide](../skills/easy-mock-swift-package-guide/SKILL.md) ensina agentes de codificação a criar dublês de teste para protocolos e verificar chamadas com Swift Testing ou XCTest. Execute o comando a seguir no diretório do seu projeto.

```sh
npx skills add PaoloProdossimoLopes/easy-mock-swift-package --skill easy-mock-swift-package-guide
```

Para instalar a skill manualmente, copie a [pasta easy-mock-swift-package-guide](../skills/easy-mock-swift-package-guide) inteira para o diretório de skills que seu agente usa no projeto, como `.agents/skills/`. Instale o pacote Swift separadamente no target de testes.

## Exemplos

### Mock básico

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

## Migração para concorrência no Swift 6

Os quatro mocks só são `Sendable` quando `Input` e `Output` também são. Para compartilhar um mock entre tarefas, use valores transferíveis, como um ID do tipo `Int`. Se precisar de um modelo mutável que não seja `Sendable`, mantenha o mock e o modelo no mesmo domínio de isolamento.

As duas formas de `observe` exigem closures `@Sendable`. Substitua a captura de um array mutável por um coletor sincronizado. Este exemplo usa um segundo mock para registrar as notificações. Para conferir apenas as chamadas, consulte `mock.spies` diretamente.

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

Você pode consultar o histórico, alterar a configuração e adicionar observadores durante as chamadas. Cada operação é independente. Para obter uma contagem consistente com a lista, leia `spies` uma vez e use o `count` desse array.

| Mock | Quando registra a entrada e notifica os observadores |
| --- | --- |
| `Mock`, `ThrowableMock` | Imediatamente, inclusive em caso de erro |
| `AsyncMock` | Antes da espera |
| `AsyncThrowableMock` | Depois da espera, inclusive em caso de erro |

O registro fixa o retorno, o erro e a lista de observadores. Em cada chamada, os observadores executam na ordem de inscrição e terminam antes do retorno ou lançamento do erro. Chamadas diferentes podem notificar ao mesmo tempo. Um observador pode consultar ou reconfigurar o mock e fazer uma chamada aninhada com condição de parada. Alterar o erro dentro de um observador agora afeta apenas chamadas registradas depois da alteração.

Os dois mocks assíncronos fixam o atraso no início da chamada. O cancelamento pode encurtar a espera e preserva o resultado configurado. Para simular um erro de cancelamento, use `mock(throwing: CancellationError())` em uma variante que lança erros.

## Plataformas compatíveis

- iOS 13+
- macOS 10.15+
- Swift 6.0+

## Autor

Criado por [Paolo Prodossimo Lopes](https://github.com/PaoloProdossimoLopes)

Contribuições, issues e sugestões de melhoria são bem-vindas.
