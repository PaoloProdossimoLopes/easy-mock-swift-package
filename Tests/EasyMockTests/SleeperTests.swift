@testable import EasyMock

import Testing

@Suite("Sleeper")
struct SleeperTests {

    @Test
    func `should return immediately when delay is zero`() async throws {
        let sut = Sleeper()
        let start = ContinuousClock().now
        
        try await sut.wait()
        
        let duration = start.duration(to: ContinuousClock().now)
        #expect(duration < .milliseconds(10))
    }

    @Test
    func `should wait approximately the configured delay`() async throws {
        var sut = Sleeper()
        sut.set(0.2)
        
        let start = ContinuousClock().now
        
        try await sut.wait()
        
        let duration = start.duration(to: ContinuousClock().now)
        
        #expect(duration >= .milliseconds(200))
        #expect(duration <= .milliseconds(300))
    }

    @Test
    func `should wait different delays on multiple calls`() async throws {
        var sut = Sleeper()

        sut.set(0.1)
        let start1 = ContinuousClock().now
        try await sut.wait()
        let duration1 = start1.duration(to: ContinuousClock().now)
        #expect(duration1 >= .milliseconds(100))

        sut.set(0.05)
        let start2 = ContinuousClock().now
        try await sut.wait()
        let duration2 = start2.duration(to: ContinuousClock().now)
        #expect(duration2 >= .milliseconds(50))
        #expect(duration2 < duration1)
    }
}
