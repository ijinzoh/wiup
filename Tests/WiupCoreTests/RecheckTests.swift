import Foundation
import Testing

@testable import WiupCore

struct RecheckTests {
  /// The connection comes back `joined` seconds after the first attempt. Each attempt takes `cost`.
  func run(joined: Double?, cost: Double = 0, expected: Bool = true)
    -> (result: Bool, reads: Int, time: Double)
  {
    var time = 0.0
    var reads = 0
    let result = Recheck.measure(
      expected: expected, connected: { $0 }, clock: { time }, wait: { time += Recheck.delay },
      read: {
        reads += 1
        let connected = joined.map { time >= $0 } ?? false
        time += cost
        return connected
      })
    return (result, reads, time)
  }
  @Test func measuresUntilTheConnectionReturns() {
    #expect(run(joined: 1) == (true, 2, 2))
    // Recorded after opening the Mac in a new place: an address arrived after 10 seconds.
    #expect(run(joined: 10) == (true, 6, 10))
  }
  @Test func lostNetworkEndsBeforeTheNextCheck() {
    let lost = run(joined: nil)
    #expect(!lost.result && lost.time == Recheck.limit)
    // Attempts cut short by roaming take several seconds each.
    let slow = run(joined: nil, cost: 5)
    #expect(!slow.result && slow.time < 27)
  }
  @Test func ordinaryChecksAreNotRepeated() {
    #expect(run(joined: 0) == (true, 1, 0))
    #expect(run(joined: nil, expected: false) == (false, 1, 0))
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
