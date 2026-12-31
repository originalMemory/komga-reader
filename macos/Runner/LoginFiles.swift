import CryptoKit
import Foundation

struct LoginFiles {
    let directory: URL

    init(directory: URL) throws {
        self.directory = directory
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
    }

    private func key() throws -> SymmetricKey {
        let url = directory.appendingPathComponent("key")
        if !FileManager.default.fileExists(atPath: url.path) {
            guard !FileManager.default.fileExists(atPath: session.path) else {
                throw CocoaError(.fileReadNoSuchFile)
            }
            let bytes = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
            try save(bytes, to: url)
        }
        let data = try Data(contentsOf: url)
        guard data.count == 32 else { throw CocoaError(.fileReadCorruptFile) }
        return SymmetricKey(data: data)
    }

    private func save(_ data: Data, to url: URL) throws {
        let temp = directory.appendingPathComponent(UUID().uuidString)
        guard FileManager.default.createFile(atPath: temp.path, contents: data, attributes: [.posixPermissions: 0o600])
        else {
            throw CocoaError(.fileWriteUnknown)
        }
        guard rename(temp.path, url.path) == 0 else {
            try FileManager.default.removeItem(at: temp)
            throw CocoaError(.fileWriteUnknown)
        }
    }

    private var session: URL { directory.appendingPathComponent("session") }

    func read() throws -> [String: String] {
        guard FileManager.default.fileExists(atPath: session.path) else { return [:] }
        let box = try AES.GCM.SealedBox(combined: Data(contentsOf: session))
        let data = try AES.GCM.open(box, using: key(), authenticating: Data(directory.lastPathComponent.utf8))
        return try JSONDecoder().decode([String: String].self, from: data)
    }

    func set(_ name: String, value: String?) throws {
        var values = try read()
        values[name] = value
        if values.isEmpty { return try clear() }
        let box = try AES.GCM.seal(JSONEncoder().encode(values), using: key(),
                                   authenticating: Data(directory.lastPathComponent.utf8))
        guard let data = box.combined else { throw CocoaError(.fileWriteUnknown) }
        try save(data, to: session)
        guard try read() == values else { throw CocoaError(.fileReadCorruptFile) }
    }

    func clear() throws {
        if FileManager.default.fileExists(atPath: session.path) { try FileManager.default.removeItem(at: session) }
    }
}
