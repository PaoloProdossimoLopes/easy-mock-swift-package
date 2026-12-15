@testable import EasyMock

import Testing
import Foundation

@Suite("AsyncThrowableMock")
struct AsyncThrowableMockTests {

    @Test
    func `should not be marked as called initially`() {
        let sut = makeSut()
        
        #expect(sut.wasCalled == false)
    }

    @Test
    func `should return the configured output`() {
        let output = "any-ouput-mock"
        
        let sut = makeSut(output: output)
        
        #expect(sut.returnValue == output)
    }

    @Test
    func `should start with call count equal to 0`() {
        let sut = makeSut()
        
        #expect(sut.callCount == 0)
    }

    @Test
    func `should start with empty spies list`() {
        let sut = makeSut()
        
        #expect(sut.spies == [])
    }

    @Test
    func `should add input to spies when synchronized`() async throws {
        let input = "any-input-mock"
        let sut = makeSut()
        
        try await sut.synchronize(input)
        
        #expect(sut.spies == [input])
    }

    @Test
    func `should increase call count after synchronization`() async throws {
        let input = "any-input-mock"
        let sut = makeSut()
        
        try await sut.synchronize(input)
        
        #expect(sut.callCount == 1)
    }

    @Test
    func `should be marked as called after synchronization`() async throws {
        let input = "any-input-mock"
        let sut = makeSut()
        
        try await sut.synchronize(input)
        
        #expect(sut.wasCalled == true)
    }

    @Test
    func `should maintain return value after synchronization`() async throws {
        let output = "any-output-mock"
        let sut = makeSut(output: output)
        
        try await sut.synchronize("any-output-mock")
        
        #expect(sut.returnValue == output)
    }

    @Test
    func `should override return value after mock call`() {
        let output = "any-other-output"
        let sut = makeSut(output: "any-output-mock")
        
        sut.mock(returning: output)
        
        #expect(sut.returnValue == output)
    }

    @Test
    func `should not trigger observers immediately when subscribing`() {
        let sut = makeSut()
        
        sut.observe { _ in Issue.record("must not be called whe subscribe") }
        sut.observe { Issue.record("must not be called whe subscribe") }
    }

    @Test
    func `should not trigger observers when mocking return value`() {
        let sut = makeSut()
        sut.observe { _ in Issue.record("must not be called whe mocking") }
        sut.observe { Issue.record("must not be called whe mocking") }
        
        sut.mock(returning: "any-output")
    }

    @Test
    func `should notify observers in correct order during sync`() async throws {
        let input = "any-input-mock"
        let received = Recorder<String?>()
        let sut = makeSut()
        sut.observe { received.append($0) }
        sut.observe { received.append(nil) }
        
        try await sut.synchronize(input)
        
        #expect(received.values == [input, nil])
    }
    
    @Test
    func `should return initial mocked output when synchronized`() async throws {
        let output = "any-output-mock"
        let sut = makeSut(output: output)
        
        let synchronizedValue = try await sut.synchronize("any")
        
        #expect(synchronizedValue == output)
    }
    
    @Test
    func `should return newly mocked output after override`() async throws {
        let output = "any-other-output-mock"
        let sut = makeSut(output: "any-output-mock")
        sut.mock(returning: output)
        
        let synchronizedValue = try await sut.synchronize("any")
        
        #expect(synchronizedValue == output)
    }
    
    @Test
    func `should return mocked output when input is Void`() async throws {
        let output = "output-mock"
        let sut = AsyncThrowableMock<Void, String>(output)
        
        #expect(try await sut.synchronize() == output)
    }
    
    @Test
    func `should return Void when output type is Void`() async throws {
        let sut = AsyncThrowableMock<String, Void>()
        
        #expect(try await sut.synchronize("input-mock") == ())
    }
    
    @Test
    func `should throw the configured error on synchronize`() async {
        let errorMock = makeError()
        let sut = makeSut()
        sut.mock(throwing: errorMock)
        
        do {
            try await sut.synchronize("any")
            Issue.record("Expected error, but no error was thrown")
        } catch {
            #expect(error as NSError == errorMock)
        }
    }
    
    @Test
    func `should throw the configured error when output is Void`() async {
        let errorMock = makeError()
        let sut = AsyncThrowableMock<Void, String>("any")
        sut.mock(throwing: errorMock)
        
        do {
            try await sut.synchronize()
            Issue.record("Expected error, but no error was thrown")
        } catch {
            #expect(error as NSError == errorMock)
        }
    }
    
    @Test
    func `should not trigger observers when mocking throws error value`() {
        let sut = makeSut()
        sut.observe { _ in Issue.record("must not be called whe mocking") }
        sut.observe { Issue.record("must not be called whe mocking") }
        
        sut.mock(throwing: makeError())
    }
    
    @Test
    func `should wait for the configured delay before completing`() async throws {
        let delay = 0.2
        let tolerance = 0.2
        let clock = ContinuousClock()
        let start = clock.now
        let sut = makeSut()
        sut.mock(delay: delay)

        try await sut.synchronize("any-input")

        let duration = start.duration(to: clock.now)
        let minimumExpected = delay
        let maximumExpected = delay + tolerance

        #expect(
            duration >= .seconds(minimumExpected) && duration <= .seconds(maximumExpected),
            "Duration (\(duration)) was not within the expected range (\(minimumExpected)s to \(maximumExpected)s)"
        )
    }
    
    @Test
    func `should not trigger observers when mocking delay`() {
        let sut = makeSut()
        sut.observe { _ in Issue.record("must not be called whe mocking") }
        sut.observe { Issue.record("must not be called whe mocking") }
        
        sut.mock(delay: 10)
    }
    
    @Test
    func `should safely handle concurrent synchronize calls`() async throws {
        let sut = makeSut()
        let iterations = 100

        try await withThrowingTaskGroup(of: Void.self) { group in
            for i in 0..<iterations {
                group.addTask {
                    _ = try await sut.synchronize("input-\(i)")
                }
            }
            try await group.waitForAll()
        }

        #expect(sut.spies.count == iterations)
    }

    private func makeSut(output: String = "ouput-mock") -> AsyncThrowableMock<String, String> {
        AsyncThrowableMock<String, String>(output)
    }
}
