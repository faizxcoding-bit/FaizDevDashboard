import XCTest
@testable import FaizDev

@MainActor
final class YouTubeModelAndQuotaTests: XCTestCase {
    func testISO8601DurationFormatting() {
        XCTAssertEqual(ISO8601DurationFormatter.format("PT4M13S"), "4:13")
        XCTAssertEqual(ISO8601DurationFormatter.format("PT1H02M05S"), "1:02:05")
        XCTAssertNil(ISO8601DurationFormatter.format("INVALID"))
    }

    func testDecodesSearchResponseAndQuotaError() throws {
        let service = YouTubeService()
        let searchJSON = """
        {
          "nextPageToken": "CAoQAA",
          "items": [
            {
              "id": { "videoId": "dQw4w9WgXcQ" },
              "snippet": {
                "title": "Sample &amp; Test",
                "channelTitle": "FaizDev",
                "channelId": "UC123",
                "description": "Automotive cockpit test",
                "publishedAt": "2026-01-01T00:00:00Z",
                "thumbnails": {
                  "high": { "url": "https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg" }
                }
              }
            }
          ]
        }
        """.data(using: .utf8)!

        let decoded = try service.decodeSearchResponse(searchJSON)
        XCTAssertEqual(decoded.nextPageToken, "CAoQAA")
        XCTAssertEqual(decoded.items.first?.id.videoId, "dQw4w9WgXcQ")

        let quotaJSON = """
        {
          "error": {
            "message": "The request cannot be completed because you have exceeded your quota.",
            "errors": [{ "reason": "quotaExceeded" }]
          }
        }
        """.data(using: .utf8)!

        let parsedError = service.parseError(statusCode: 403, data: quotaJSON)
        XCTAssertEqual(parsedError, .quotaExceeded)
    }
}
