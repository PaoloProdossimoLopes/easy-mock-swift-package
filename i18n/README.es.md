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

La [skill easy-mock-swift-package-guide](../skills/easy-mock-swift-package-guide/SKILL.md) enseña a los agentes de programación a crear dobles de prueba para protocolos y verificar llamadas con Swift Testing o XCTest. Ejecuta el siguiente comando en el directorio de tu proyecto.

```sh
npx skills add PaoloProdossimoLopes/easy-mock-swift-package --skill easy-mock-swift-package-guide
```

Para instalar la skill manualmente, copia la [carpeta easy-mock-swift-package-guide](../skills/easy-mock-swift-package-guide) completa al directorio de skills que usa tu agente en el proyecto, como `.agents/skills/`. Instala el paquete Swift por separado en el target de pruebas.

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

## Migración a la concurrencia de Swift 6

Los cuatro mocks solo cumplen con `Sendable` cuando tanto `Input` como `Output` también lo hacen. Para compartir un mock entre tareas, usa valores transferibles, como un identificador de tipo `Int`. Si necesitas un modelo mutable que no sea `Sendable`, mantén el mock y el modelo en el mismo dominio de aislamiento.

Las dos formas de `observe` requieren closures `@Sendable`. Sustituye la captura de un array mutable por un colector sincronizado. Este ejemplo usa un segundo mock para registrar las notificaciones. Para comprobar solo las llamadas, consulta `mock.spies` directamente.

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

Puedes consultar el historial, cambiar la configuración y añadir observadores durante las llamadas. Cada operación es independiente. Para obtener un recuento coherente con la lista, lee `spies` una vez y usa el `count` de ese array.

| Mock | Cuándo registra la entrada y notifica a los observadores |
| --- | --- |
| `Mock`, `ThrowableMock` | De inmediato, incluso si hay un error |
| `AsyncMock` | Antes de la espera |
| `AsyncThrowableMock` | Después de la espera, incluso si hay un error |

El registro fija el valor de retorno, el error y la lista de observadores. En cada llamada, los observadores se ejecutan en orden de inscripción y terminan antes de devolver el valor o lanzar el error. Las llamadas distintas pueden notificar al mismo tiempo. Un observador puede consultar o reconfigurar el mock y hacer una llamada anidada con una condición de parada. Cambiar el error dentro de un observador ahora solo afecta a las llamadas registradas después del cambio.

Ambos mocks asíncronos fijan el retraso al inicio de la llamada. La cancelación puede acortar la espera y conserva el resultado configurado. Para simular un error de cancelación, usa `mock(throwing: CancellationError())` en una variante que lance errores.

## Plataformas compatibles

- iOS 13+
- macOS 10.15+
- Swift 6.0+

## Autor

Creado por [Paolo Prodossimo Lopes](https://github.com/PaoloProdossimoLopes)

Te invitamos a contribuir, abrir issues y proponer mejoras.
