@testable import EasyMock

import Testing
import Foundation

@Suite("ThrowableMock")
struct ThrowableMockTests {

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
    func `should add input to spies when synchronized`() throws {
        let input = "any-input-mock"
        let sut = makeSut()
        
        try sut.synchronize(input)
        
        #expect(sut.spies == [input])
    }

    @Test
    func `should increase call count after synchronization`() throws {
        let input = "any-input-mock"
        let sut = makeSut()
        
        try sut.synchronize(input)
        
        #expect(sut.callCount == 1)
    }

    @Test
    func `should be marked as called after synchronization`() throws {
        let input = "any-input-mock"
        let sut = makeSut()
        
        try sut.synchronize(input)
        
        #expect(sut.wasCalled == true)
    }

    @Test
    func `should maintain return value after synchronization`() throws {
        let output = "any-output-mock"
        let sut = makeSut(output: output)
        
        try sut.synchronize("any-output-mock")
        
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
    func `should notify observers in correct order during sync`() throws {
        let input = "any-input-mock"
        let received = Recorder<String?>()
        let sut = makeSut()
        sut.observe { received.append($0) }
        sut.observe { received.append(nil) }
        
        try sut.synchronize(input)
        
        #expect(received.values == [input, nil])
    }
    
    @Test
    func `should return initial mocked output when synchronized`() throws {
        let output = "any-output-mock"
        let sut = makeSut(output: output)
        
        let synchronizedValue = try sut.synchronize("any")
        
        #expect(synchronizedValue == output)
    }
    
    @Test
    func `should return newly mocked output after override`() throws {
        let output = "any-other-output-mock"
        let sut = makeSut(output: "any-output-mock")
        sut.mock(returning: output)
        
        let synchronizedValue = try sut.synchronize("any")
        
        #expect(synchronizedValue == output)
    }
    
    @Test
    func `should return mocked output when input is Void`() throws {
        let output = "output-mock"
        let sut = ThrowableMock<Void, String>(output)
        
        #expect(try sut.synchronize() == output)
    }
    
    @Test
    func `should return Void when output type is Void`() throws {
        let sut = ThrowableMock<String, Void>()
        
        #expect(try sut.synchronize("input-mock") == ())
    }
    
    @Test
    func `should throw the configured error on synchronize`() {
        let errorMock = makeError()
        let sut = makeSut()
        sut.mock(throwing: errorMock)
        
        do {
            try sut.synchronize("any")
            Issue.record("Expected error, but no error was thrown")
        } catch {
            #expect(error as NSError == errorMock)
        }
    }
    
    @Test
    func `should throw the configured error when output is Void`() {
        let errorMock = makeError()
        let sut = ThrowableMock<Void, String>("any")
        sut.mock(throwing: errorMock)
        
        do {
            try sut.synchronize()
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
    func `should safely handle concurrent synchronize calls`() async throws {
        let sut = makeSut()
        let iterations = 100

        try await withThrowingTaskGroup(of: Void.self) { group in
            for i in 0..<iterations {
                group.addTask {
                    _ = try sut.synchronize("input-\(i)")
                }
            }
            try await group.waitForAll()
        }

        #expect(sut.spies.count == iterations)
    }

    private func makeSut(output: String = "ouput-mock") -> ThrowableMock<String, String> {
        ThrowableMock<String, String>(output)
    }
}
