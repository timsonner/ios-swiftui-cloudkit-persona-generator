import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

enum RandomPortraitDownloader {
    static func download() async throws -> Data {
        guard let url = URL(string: "https://thispersondoesnotexist.com/image") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "GET"
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        if let mime = http.mimeType?.lowercased(), !mime.contains("image") {
            throw URLError(.cannotDecodeContentData)
        }
        return data
    }
}