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
  /// A cancelled check returns early. Its reading must not be used.
  public static func measure<Reading>(
    expected: Bool, connected: (Reading) -> Bool,
    clock: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
    cancelled: () -> Bool = { false }, wait: (Reading) -> Void, read: () -> Reading
  ) -> Reading {
    let start = clock()
    var reading = read()
    while expected, !connected(reading), !cancelled(), clock() - start < limit {
      wait(reading)
      if cancelled() { break }
      reading = read()
    }
    return reading
  }
}

/// Ends a check that began before the Mac slept, so waking starts a new one at once.
public final class CheckToken: @unchecked Sendable {
  private let lock = NSLock()
  private var ended = false
  public init() {}
  public var cancelled: Bool { lock.withLock { ended } }
  public func cancel() { lock.withLock { ended = true } }
}
