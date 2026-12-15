[English](../README.md) · [Português (Brasil)](README.pt-BR.md) · **Español**

[![Swift](https://github.com/PaoloProdossimoLopes/easy-mock-swift-package/actions/workflows/build_and_test_packages.yml/badge.svg)](https://github.com/PaoloProdossimoLopes/easy-mock-swift-package/actions/workflows/build_and_test_packages.yml)

# Simula. Prueba. Verifica.

Una biblioteca ligera para pruebas unitarias en Swift, con soporte para `async/await`, simulación de demoras y errores y registro de llamadas.

## Descripción general

Con **EasyMock** puedes crear dobles de prueba en Swift con poca configuración y mantener las pruebas fáciles de leer.

Úsala para probar interacciones, flujos asíncronos y el manejo de errores sin repetir código.

### ✨ Funciones

- ✅ Control de entradas y salidas (stubs)
- 🔍 Registro de llamadas (spies)
- ⏱ Simulación de demoras, como la latencia de red
- 🌀 Compatibilidad completa con `async/await`
- ❗ Simulación de errores (`throw`)
- 🧪 Pruebas unitarias fáciles de leer

## ¿Por qué usar EasyMock?

### Implementación manual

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

### Con EasyMock

```swift
struct AuthenticatorMock: Authenticator {
    let authenticateMocked = AsyncThrowableMock<Credential, Authenticated>(makeAnyAuthenticated())

    func authenticate(_ credential: Credential) async throws -> Authenticated {
        try await authenticateMocked.synchronize(credential)
    }
}
```

## Instalación

### Con Swift Package Manager

En Xcode, agrega `https://github.com/PaoloProdossimoLopes/easy-mock-swift-package.git` como dependencia de paquete y selecciona el producto `EasyMock` para el target de pruebas.

Si usas un manifiesto `Package.swift`, agrega el paquete a las dependencias.

```swift
dependencies: [
    .package(
        url: "https://github.com/PaoloProdossimoLopes/easy-mock-swift-package.git",
        from: "0.1.0"
    )
]
```

Luego, agrega el producto `EasyMock` al target de pruebas.

```swift
.testTarget(
    name: "YourAppTests",
    dependencies: [
        .product(name: "EasyMock", package: "easy-mock-swift-package")
    ]
)
```

### Agentes de programación

La [skill easy-mock](../skills/easy-mock/SKILL.md) enseña a los agentes de programación a crear dobles de prueba para protocolos y verificar llamadas con Swift Testing o XCTest. Ejecuta el siguiente comando en el directorio de tu proyecto.

```sh
npx skills add PaoloProdossimoLopes/easy-mock-swift-package --skill easy-mock
```

Para instalar la skill manualmente, copia la [carpeta easy-mock](../skills/easy-mock) completa al directorio de skills que usa tu agente en el proyecto, como `.agents/skills/`. Instala el paquete Swift por separado en el target de pruebas.

## Ejemplos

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

## Plataformas compatibles

- iOS 13+
- macOS 10.15+
- Swift 6.0+

## Autor

Creado por [Paolo Prodossimo Lopes](https://github.com/PaoloProdossimoLopes)

Te invitamos a contribuir, abrir issues y proponer mejoras.
