import Foundation

/// One JSON file. An original that cannot be read is renamed, never overwritten.
/// The lock covers saves from both the main thread and the work queue.
public final class HistoryFile<Value: Codable> {
  public enum Opened {
    case value(Value)
    case missing
    /// The file exists but could not be read. `kept` is nil while it is still in place.
    case unreadable(kept: URL?)
  }

  private let url: URL
  private let lock = NSLock()
  private var blocked = false

  public init(_ url: URL) { self.url = url }

  public func load(now: Date = Date()) -> Opened {
    lock.lock()
    defer { lock.unlock() }
    do {
      let value = try JSONDecoder().decode(Value.self, from: Data(contentsOf: url))
      blocked = false
      return .value(value)
    } catch CocoaError.fileReadNoSuchFile {
      blocked = false
      return .missing
    } catch {
      blocked = true
      return .unreadable(kept: try? setAside(now))
    }
  }

  /// Throws without writing while an unreadable original cannot be set aside.
  public func save(_ value: Value, now: Date = Date()) throws {
    let data = try JSONEncoder().encode(value)
    lock.lock()
    defer { lock.unlock() }
    if blocked { _ = try setAside(now) }
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o700])
    try data.write(to: url, options: .atomic)
  }

  /// A rename needs no extra disk space and keeps the file's permissions.
  private func setAside(_ now: Date) throws -> URL {
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.dateFormat = "yyyyMMdd-HHmmss"
    let stem = url.deletingPathExtension().lastPathComponent + "-unreadable-"
    let base = stem + format.string(from: now)
    let folder = url.deletingLastPathComponent()
    var kept = folder.appending(path: base + ".json")
    var copy = 2
    while FileManager.default.fileExists(atPath: kept.path) {
      kept = folder.appending(path: "\(base)-\(copy).json")
      copy += 1
    }
    try FileManager.default.moveItem(at: url, to: kept)
    blocked = false
    return kept
  }
}
