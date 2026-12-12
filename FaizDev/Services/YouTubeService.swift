import Foundation

public enum YouTubeAPIError: LocalizedError, Equatable, Sendable {
    case notConfigured
    case invalidURL
    case quotaExceeded
    case httpError(statusCode: Int, message: String)
    case decodingFailed
    case network(String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "YouTube Data API v3 is not configured. Add YOUTUBE_API_KEY in Config/Secrets.xcconfig or set a backend proxy URL."
        case .invalidURL:
            return "Failed to construct a valid YouTube API request."
        case .quotaExceeded:
            return "YouTube Data API daily quota exceeded. Try again after quota resets or switch to a backend proxy."
        case .httpError(let statusCode, let message):
            return "YouTube API error (\(statusCode)): \(message)"
        case .decodingFailed:
            return "Unable to parse YouTube Data API response."
        case .network(let detail):
            return "Network error: \(detail)"
        }
    }
}

public struct YouTubeSearchPage: Equatable, Sendable {
    public let items: [YouTubeVideoItem]
    public let nextPageToken: String?
}

/// Official YouTube Data API v3 client (search + video metadata/embeddability check).
/// Does NOT scrape HTML, extract streams, or bypass ads/restrictions.
@MainActor
public final class YouTubeService: ObservableObject {
    @Published public private(set) var featuredVideos: [YouTubeVideoItem] = []
    @Published public private(set) var isLoadingFeatured = false
    @Published public private(set) var featuredError: String?

    private let session: URLSession
    private let decoder: JSONDecoder

    public init(session: URLSession = .shared) {
        self.session = session
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    public var isConfigured: Bool {
        APIConfiguration.isYouTubeConfigured
    }

    public func refreshConfigurationState() async {
        objectWillChange.send()
        await loadFeaturedIfConfigured()
    }

    public func loadFeaturedIfConfigured() async {
        guard isConfigured else {
            featuredVideos = []
            featuredError = nil
            return
        }
        guard featuredVideos.isEmpty else { return }

        isLoadingFeatured = true
        featuredError = nil
        do {
            let page = try await fetchPopularVideos(regionCode: Locale.current.region?.identifier ?? "US", maxResults: 10)
            featuredVideos = page.items
        } catch {
            featuredError = error.localizedDescription
        }
        isLoadingFeatured = false
    }

    public func searchVideos(query: String, pageToken: String? = nil, maxResults: Int = 15) async throws -> YouTubeSearchPage {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return YouTubeSearchPage(items: [], nextPageToken: nil)
        }

        var queryItems = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "type", value: "video"),
            URLQueryItem(name: "videoEmbeddable", value: "true"),
            URLQueryItem(name: "maxResults", value: "\(maxResults)"),
            URLQueryItem(name: "q", value: trimmed)
        ]
        if let pageToken {
            queryItems.append(URLQueryItem(name: "pageToken", value: pageToken))
        }

        let searchData = try await performRequest(path: "search", queryItems: queryItems)
        let searchResponse = try decodeSearchResponse(searchData)

        let ids = searchResponse.items.compactMap { $0.id.videoId }
        guard !ids.isEmpty else {
            return YouTubeSearchPage(items: [], nextPageToken: searchResponse.nextPageToken)
        }

        // Enrich with official /videos endpoint for exact duration & embeddability status
        let details = try? await fetchVideoDetails(videoIds: ids)
        let enriched = searchResponse.items.compactMap { item -> YouTubeVideoItem? in
            guard let videoId = item.id.videoId else { return nil }
            let detail = details?[videoId]
            return YouTubeVideoItem(
                id: videoId,
                title: item.snippet.title.htmlEntityDecoded,
                channelTitle: item.snippet.channelTitle.htmlEntityDecoded,
                channelId: item.snippet.channelId,
                descriptionText: item.snippet.description.htmlEntityDecoded,
                thumbnailURL: item.snippet.thumbnails.bestURL,
                publishedAt: item.snippet.publishedAt,
                durationISO8601: detail?.contentDetails?.duration,
                isEmbeddable: detail?.status?.embeddable ?? true
            )
        }

        return YouTubeSearchPage(items: enriched, nextPageToken: searchResponse.nextPageToken)
    }

    public func fetchPopularVideos(regionCode: String = "US", pageToken: String? = nil, maxResults: Int = 10) async throws -> YouTubeSearchPage {
        var queryItems = [
            URLQueryItem(name: "part", value: "snippet,contentDetails,status"),
            URLQueryItem(name: "chart", value: "mostPopular"),
            URLQueryItem(name: "regionCode", value: regionCode),
            URLQueryItem(name: "maxResults", value: "\(maxResults)")
        ]
        if let pageToken {
            queryItems.append(URLQueryItem(name: "pageToken", value: pageToken))
        }

        let data = try await performRequest(path: "videos", queryItems: queryItems)
        return try decodeVideosListResponse(data)
    }

    private func fetchVideoDetails(videoIds: [String]) async throws -> [String: VideoDetailDTO] {
        let queryItems = [
            URLQueryItem(name: "part", value: "contentDetails,status"),
            URLQueryItem(name: "id", value: videoIds.joined(separator: ","))
        ]
        let data = try await performRequest(path: "videos", queryItems: queryItems)
        let decoded = try decoder.decode(VideosListResponseDTO.self, from: data)
        var map: [String: VideoDetailDTO] = [:]
        for item in decoded.items {
            map[item.id] = item
        }
        return map
    }

    private func performRequest(path: String, queryItems: [URLQueryItem]) async throws -> Data {
        var components: URLComponents?
        var finalItems = queryItems

        if let proxyBase = APIConfiguration.youtubeProxyBaseURL {
            components = URLComponents(url: proxyBase.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        } else if let apiKey = APIConfiguration.youtubeAPIKey {
            components = URLComponents(string: "https://www.googleapis.com/youtube/v3/\(path)")
            finalItems.append(URLQueryItem(name: "key", value: apiKey))
        } else {
            throw YouTubeAPIError.notConfigured
        }

        components?.queryItems = finalItems
        guard let url = components?.url else {
            throw YouTubeAPIError.invalidURL
        }

        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse else {
                throw YouTubeAPIError.network("Invalid HTTP response")
            }
            if (200...299).contains(http.statusCode) {
                return data
            }
            throw parseError(statusCode: http.statusCode, data: data)
        } catch let apiError as YouTubeAPIError {
            throw apiError
        } catch {
            throw YouTubeAPIError.network(error.localizedDescription)
        }
    }

    public func decodeSearchResponse(_ data: Data) throws -> SearchResponseDTO {
        do {
            return try decoder.decode(SearchResponseDTO.self, from: data)
        } catch {
            throw YouTubeAPIError.decodingFailed
        }
    }

    public func decodeVideosListResponse(_ data: Data) throws -> YouTubeSearchPage {
        do {
            let decoded = try decoder.decode(VideosListResponseDTO.self, from: data)
            let items = decoded.items.compactMap { dto -> YouTubeVideoItem? in
                guard let snippet = dto.snippet else { return nil }
                return YouTubeVideoItem(
                    id: dto.id,
                    title: snippet.title.htmlEntityDecoded,
                    channelTitle: snippet.channelTitle.htmlEntityDecoded,
                    channelId: snippet.channelId,
                    descriptionText: snippet.description.htmlEntityDecoded,
                    thumbnailURL: snippet.thumbnails.bestURL,
                    publishedAt: snippet.publishedAt,
                    durationISO8601: dto.contentDetails?.duration,
                    isEmbeddable: dto.status?.embeddable ?? true
                )
            }
            return YouTubeSearchPage(items: items, nextPageToken: decoded.nextPageToken)
        } catch {
            throw YouTubeAPIError.decodingFailed
        }
    }

    public func parseError(statusCode: Int, data: Data) -> YouTubeAPIError {
        if let errDTO = try? decoder.decode(YouTubeAPIErrorEnvelope.self, from: data) {
            let reasons = errDTO.error.errors?.map(\.reason) ?? []
            if statusCode == 403 && reasons.contains(where: { $0.localizedCaseInsensitiveContains("quota") }) {
                return .quotaExceeded
            }
            return .httpError(statusCode: statusCode, message: errDTO.error.message)
        }
        return .httpError(statusCode: statusCode, message: HTTPURLResponse.localizedString(forStatusCode: statusCode))
    }
}

// MARK: - YouTube API DTOs
public struct SearchResponseDTO: Decodable {
    public let nextPageToken: String?
    public let items: [SearchItemDTO]
}

public struct SearchItemDTO: Decodable {
    public struct IDDTO: Decodable {
        public let videoId: String?
    }
    public let id: IDDTO
    public let snippet: SnippetDTO
}

public struct VideosListResponseDTO: Decodable {
    public let nextPageToken: String?
    public let items: [VideoDetailDTO]
}

public struct VideoDetailDTO: Decodable {
    public struct ContentDetailsDTO: Decodable {
        public let duration: String?
    }
    public struct StatusDTO: Decodable {
        public let embeddable: Bool?
    }
    public let id: String
    public let snippet: SnippetDTO?
    public let contentDetails: ContentDetailsDTO?
    public let status: StatusDTO?
}

public struct SnippetDTO: Decodable {
    public let title: String
    public let channelTitle: String
    public let channelId: String
    public let description: String
    public let publishedAt: Date?
    public let thumbnails: ThumbnailsDTO
}

public struct ThumbnailsDTO: Decodable {
    public struct ThumbnailEntry: Decodable {
        public let url: String
    }
    public let medium: ThumbnailEntry?
    public let high: ThumbnailEntry?
    public let `default`: ThumbnailEntry?

    public var bestURL: URL? {
        let candidate = high?.url ?? medium?.url ?? `default`?.url
        return candidate.flatMap(URL.init(string:))
    }
}

private struct YouTubeAPIErrorEnvelope: Decodable {
    struct ErrorDetail: Decodable {
        let reason: String
    }
    struct ErrorBody: Decodable {
        let message: String
        let errors: [ErrorDetail]?
    }
    let error: ErrorBody
}

private extension String {
    var htmlEntityDecoded: String {
        self
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
    }
}
