import Foundation

public final class AssetTempFileStore: @unchecked Sendable {
    private let fileManager: FileManager
    private let temporaryDirectory: URL
    private var createdURLs: [URL] = []

    public init(fileManager: FileManager = .default, temporaryDirectory: URL? = nil) {
        self.fileManager = fileManager
        self.temporaryDirectory = temporaryDirectory ?? fileManager.temporaryDirectory
    }

    public func write(data: Data, fileExtension: String) throws -> URL {
        let ext = fileExtension.hasPrefix(".") ? String(fileExtension.dropFirst()) : fileExtension
        let url = temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
        try data.write(to: url, options: .atomic)
        createdURLs.append(url)
        return url
    }

    public func cleanup() {
        for url in createdURLs {
            try? fileManager.removeItem(at: url)
        }
        createdURLs.removeAll()
    }

    public func allCreatedURLs() -> [URL] {
        createdURLs
    }
}