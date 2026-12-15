@testable import EasyMock

import Testing

@Suite("Mock")
struct MockTests {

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
    func `should add input to spies when synchronized`() {
        let input = "any-input-mock"
        let sut = makeSut()
        
        sut.synchronize(input)
        
        #expect(sut.spies == [input])
    }

    @Test
    func `should increase call count after synchronization`() {
        let input = "any-input-mock"
        let sut = makeSut()
        
        sut.synchronize(input)
        
        #expect(sut.callCount == 1)
    }

    @Test
    func `should be marked as called after synchronization`() {
        let input = "any-input-mock"
        let sut = makeSut()
        
        sut.synchronize(input)
        
        #expect(sut.wasCalled == true)
    }

    @Test
    func `should maintain return value after synchronization`() {
        let output = "any-output-mock"
        let sut = makeSut(output: output)
        
        sut.synchronize("any-output-mock")
        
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
    func `should notify observers in correct order during sync`() {
        let input = "any-input-mock"
        let received = Recorder<String?>()
        let sut = makeSut()
        sut.observe { received.append($0) }
        sut.observe { received.append(nil) }
        
        sut.synchronize(input)
        
        #expect(received.values == [input, nil])
    }
    
    @Test
    func `should return initial mocked output when synchronized`() {
        let output = "any-output-mock"
        let sut = makeSut(output: output)
        
        let synchronizedValue = sut.synchronize("any")
        
        #expect(synchronizedValue == output)
    }
    
    @Test
    func `should return newly mocked output after override`() {
        let output = "any-other-output-mock"
        let sut = makeSut(output: "any-output-mock")
        sut.mock(returning: output)
        
        let synchronizedValue = sut.synchronize("any")
        
        #expect(synchronizedValue == output)
    }
    
    @Test
    func `should return mocked output when input is Void`() {
        let output = "output-mock"
        let sut = Mock<Void, String>(output)
        
        #expect(sut.synchronize() == output)
    }
    
    @Test
    func `should return Void when output type is Void`() {
        let sut = Mock<String, Void>()
        
        #expect(sut.synchronize("input-mock") == ())
    }
    
    @Test
    func `should safely handle concurrent synchronize calls`() async {
        let sut = makeSut()
        let iterations = 100

        await withTaskGroup(of: Void.self) { group in
            for i in 0..<iterations {
                group.addTask {
                    sut.synchronize("input-\(i)")
                }
            }
        }

        #expect(sut.spies.count == iterations)
    }
    
    @Sendable
    private func makeSut(output: String = "ouput-mock") -> Mock<String, String> {
        Mock<String, String>(output)
    }
}
