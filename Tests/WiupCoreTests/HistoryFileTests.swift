import Foundation
import Testing

@testable import WiupCore

struct HistoryFileTests {
  struct Record: Codable, Equatable { var count: Int }
  let now = Date(timeIntervalSince1970: 2_000_000)

  func withFolder(_ body: (URL) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory.appending(
      path: "wiup-history-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.setAttributes(
        [.posixPermissions: 0o700], ofItemAtPath: folder.path)
      try? FileManager.default.removeItem(at: folder)
    }
    try body(folder)
  }
  func names(_ folder: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
  }

  @Test func missingFileStartsEmptyAndRoundTrips() throws {
    try withFolder { folder in
      let url = folder.appending(path: "new/history.json")
      let file = HistoryFile<Record>(url)
      guard case .missing = file.load() else {
        Issue.record("Expected a missing file")
        return
      }
      try file.save(Record(count: 3))
      guard case .value(let saved) = HistoryFile<Record>(url).load() else {
        Issue.record("Expected the saved value")
        return
      }
      #expect(saved == Record(count: 3))
      #expect(try names(url.deletingLastPathComponent()) == ["history.json"])
    }
  }

  @Test(arguments: ["", #"{"count":"#, #"{"count":"three"}"#])
  func unreadableOriginalSurvivesLaterSaves(_ text: String) throws {
    try withFolder { folder in
      let url = folder.appending(path: "history.json")
      let original = Data(text.utf8)
      try original.write(to: url)
      let file = HistoryFile<Record>(url)
      guard case .unreadable(let kept?) = file.load(now: now) else {
        Issue.record("Expected the original to be set aside")
        return
      }
      try file.save(Record(count: 1))
      try file.save(Record(count: 2))
      #expect(try Data(contentsOf: kept) == original)
      #expect(try JSONDecoder().decode(Record.self, from: Data(contentsOf: url)).count == 2)
      #expect(try names(folder).count == 2)
    }
  }

  @Test func repeatedFailuresKeepEveryOriginal() throws {
    try withFolder { folder in
      let url = folder.appending(path: "history.json")
      for text in ["first", "second", "third"] {
        try Data(text.utf8).write(to: url)
        guard case .unreadable(let kept?) = HistoryFile<Record>(url).load(now: now) else {
          Issue.record("Expected the original to be set aside")
          return
        }
        #expect(try Data(contentsOf: kept) == Data(text.utf8))
      }
      #expect(try names(folder).count == 3)
    }
  }

  @Test func saveStopsUntilTheOriginalCanBeSetAside() throws {
    try withFolder { folder in
      let url = folder.appending(path: "history.json")
      let original = Data("broken".utf8)
      try original.write(to: url)
      let manager = FileManager.default
      try manager.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
      let file = HistoryFile<Record>(url)
      guard case .unreadable(nil) = file.load(now: now) else {
        Issue.record("Expected the original to stay in place")
        return
      }
      #expect(throws: (any Error).self) { try file.save(Record(count: 1), now: now) }
      #expect(try Data(contentsOf: url) == original)

      try manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
      try file.save(Record(count: 1), now: now)
      let kept = try #require(try names(folder).first { $0.contains("unreadable") })
      #expect(try Data(contentsOf: folder.appending(path: kept)) == original)
    }
  }
}
