import Foundation
import Testing

@testable import WiupCore

struct RecheckTests {
  func run(_ readings: [Bool], expected: Bool = true) -> (result: Bool, reads: Int, waits: Int) {
    var reads = 0
    var waits = 0
    let result = Recheck.measure(
      expected: expected, connected: { $0 }, wait: { waits += 1 },
      read: {
        reads += 1
        return readings[reads - 1]
      })
    return (result, reads, waits)
  }
  @Test func emptyReadingIsMeasuredOnceMore() {
    #expect(run([false, true]) == (true, 2, 1))
    // A lost network stays lost, and is never measured a third time.
    #expect(run([false, false, true]) == (false, 2, 1))
  }
  @Test func ordinaryChecksAreNotRepeated() {
    #expect(run([true, false]) == (true, 1, 0))
    #expect(run([false, true], expected: false) == (false, 1, 0))
  }
  @Test func checkingMovesAndNeverHidesARemedyOrPause() {
    func state(paused: Bool = false, repairing: Bool = false, remedy: Remedy? = nil) -> Indicator {
      Indicator.resolve(
        Monitor([]), paused: paused, repairing: repairing, checking: true, remedy: remedy)
    }
    #expect(state() == .checking)
    #expect(state(paused: true) == .inactive)
    #expect(state(repairing: true) == .repairing)
    #expect(state(remedy: .reconnect) == .degraded)
    let healthy = Monitor([Sample(dbm: -60, local: 4, remote: 10)])
    #expect(
      Indicator.resolve(healthy, paused: false, repairing: false, checking: true) == .checking)

    let y = Indicator.checking.y(elapsed: 0.7, from: 0.5, reduceMotion: false)
    #expect(y != Indicator.checking.restY)
    #expect(
      Indicator.checking.y(elapsed: 0.7, from: 0.5, reduceMotion: true) == Indicator.checking.restY)
    #expect(QuickStatus(healthy, checking: true).indicator == .checking)
    #expect(QuickStatus(healthy, checking: true).action == nil)
  }
}
