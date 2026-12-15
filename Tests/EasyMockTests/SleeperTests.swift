@testable import EasyMock

import Testing

@Suite("Sleeper")
struct SleeperTests {

    @Test
    func `should return immediately when delay is zero`() async {
        let sut = Sleeper.live
        let start = ContinuousClock().now
        
        await sut.wait(0)
        
        let duration = start.duration(to: ContinuousClock().now)
        #expect(duration < .milliseconds(10))
    }

    @Test
    func `should wait approximately the configured delay`() async {
        let sut = Sleeper.live
        
        let start = ContinuousClock().now
        
        await sut.wait(0.2)
        
        let duration = start.duration(to: ContinuousClock().now)
        
        #expect(duration >= .milliseconds(200))
        #expect(duration <= .milliseconds(300))
    }

    @Test
    func `should wait different delays on multiple calls`() async {
        let sut = Sleeper.live

        let start1 = ContinuousClock().now
        await sut.wait(0.1)
        let duration1 = start1.duration(to: ContinuousClock().now)
        #expect(duration1 >= .milliseconds(100))

        let start2 = ContinuousClock().now
        await sut.wait(0.05)
        let duration2 = start2.duration(to: ContinuousClock().now)
        #expect(duration2 >= .milliseconds(50))
        #expect(duration2 < duration1)
    }

    @Test
    func `cancellation interrupts a real delay`() async {
        let task = Task { await Sleeper.live.wait(5) }
        task.cancel()
        let start = ContinuousClock.now
        await task.value
        #expect(start.duration(to: .now) < .seconds(2))
    }
}
