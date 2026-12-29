import Foundation

/// An empty reading is often a moment between two access points, not a lost network.
/// Measuring again tells them apart without waiting for the next timer.
public enum Recheck {
  /// Time between two attempts.
  public static let delay: TimeInterval = 2
  /// Joining in a new place took 10 seconds after opening the Mac. Stop well before the
  /// next scheduled check, 30 seconds after the first attempt.
  public static let limit: TimeInterval = 16

  /// Pass `expected` when a connection was seen last time, or after waking or launching.
  /// A Mac that stays offline is measured once per check, as before.
  public static func measure<Reading>(
    expected: Bool, connected: (Reading) -> Bool,
    clock: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
    wait: () -> Void, read: () -> Reading
  ) -> Reading {
    let start = clock()
    var reading = read()
    while expected, !connected(reading), clock() - start < limit {
      wait()
      reading = read()
    }
    return reading
  }
}
