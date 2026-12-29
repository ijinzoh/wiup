import Foundation

/// An empty reading is often a moment between two access points, not a lost network.
/// One more measurement right away tells them apart without waiting for the next timer.
public enum Recheck {
  /// Time for macOS to settle on an access point before measuring again.
  public static let delay: TimeInterval = 2

  /// Pass `expected` when a connection was seen last time, or after waking or launching.
  /// A Mac that stays offline is measured once per check, as before.
  public static func measure<Reading>(
    expected: Bool, connected: (Reading) -> Bool, wait: () -> Void, read: () -> Reading
  ) -> Reading {
    let first = read()
    guard expected, !connected(first) else { return first }
    wait()
    return read()
  }
}
