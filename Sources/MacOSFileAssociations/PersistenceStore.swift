import Foundation

final class PersistenceStore {
    private let fileManager = FileManager.default
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func load() -> PersistedState {
        guard let fileURL else { return .empty }
        guard let data = try? Data(contentsOf: fileURL) else { return .empty }
        return (try? decoder.decode(PersistedState.self, from: data)) ?? .empty
    }

    func save(_ state: PersistedState) {
        guard let fileURL else { return }
        do {
            try fileManager.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try encoder.encode(state)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Failed to persist state: \(error)")
        }
    }

    private var fileURL: URL? {
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        return appSupport
            .appendingPathComponent("MacOSFileAssociations", isDirectory: true)
            .appendingPathComponent("state.json")
    }
}
