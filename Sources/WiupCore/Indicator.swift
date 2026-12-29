import Foundation

/// Overall menu state. A yellow indicator always represents real work.
/// Blue means wiup is measuring again. Gray means there is nothing to measure.
public enum Indicator: String, CaseIterable, Sendable {
  case degraded = "확인 필요"
  case repairing = "자동 개선 중"
  case checking = "다시 확인 중"
  case normal = "조치 불필요"
  case inactive = "관측 꺼짐"

  public static func resolve(
    _ monitor: Monitor, paused: Bool, repairing: Bool, checking: Bool = false,
    remedy: Remedy? = nil
  ) -> Self {
    if paused { return .inactive }
    if repairing { return .repairing }
    if remedy != nil { return .degraded }
    if checking || monitor.confirmingRouter { return .checking }
    return monitor.measured ? .normal : .inactive
  }

  /// The dot keeps moving until the work is done.
  public var moves: Bool { self == .repairing || self == .checking }

  // Center of the dot in a square whose positive Y direction is down.
  public var restY: Double {
    switch self {
    case .normal: return 0.174
    case .repairing, .checking: return 0.37
    case .degraded, .inactive: return 0.562
    }
  }

  public func y(elapsed: Double, from: Double, reduceMotion: Bool) -> Double {
    if reduceMotion { return restY }
    let duration = 0.36
    let t = min(1, max(0, elapsed / duration))
    let interpolated = from + (restY - from) * t * t * (3 - 2 * t)
    if moves && elapsed > duration {
      return restY - 0.083 * sin((elapsed - duration) * 2 * .pi / 1.45)
    }
    return interpolated
  }
}
