import Foundation

/// The case files that Go, Dart, Python and Swift all have to pass.
enum SharedCases {
    static let repository = URL(filePath: #filePath)
        .deletingLastPathComponent()  // WatchCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // WatchCore
        .deletingLastPathComponent()  // watch
        .deletingLastPathComponent()  // apps
        .deletingLastPathComponent()

    static func load<Case: Decodable>(_ path: String) throws -> Case {
        try JSONDecoder().decode(Case.self, from: Data(contentsOf: repository.appending(path: path)))
    }
}

func date(_ text: String) -> Date {
    try! Date(text, strategy: .iso8601)
}
