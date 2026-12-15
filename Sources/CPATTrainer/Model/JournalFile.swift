import Foundation

struct JournalFile {
    var url: URL

    func load() throws -> Journal {
        do {
            return try JSONDecoder().decode(Journal.self, from: Data(contentsOf: url))
        } catch CocoaError.fileReadNoSuchFile {
            let journal = Journal()
            try save(journal)
            return journal
        }
    }

    func save(_ journal: Journal) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(journal).write(to: url, options: .atomic)
    }
}
