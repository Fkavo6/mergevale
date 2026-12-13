import Foundation

/// Reads the time from the Date line of a web answer (phase 4 spec section 5.1), behind a protocol so tests use a fake.
protocol WebTimeReader: Sendable {
    /// The time in the Date line of the answer from `url`, nil on any failure. The status does not matter: a missing page
    /// has the line too.
    func readTime(from url: URL) async -> Date?
}

/// A HEAD request over HTTPS with no cookies and no cache, given up after 5 seconds. It sends nothing about the player and
/// reads nothing but the Date line. The app's name stands in for the usual app, version and system line, and the phone's
/// languages are not sent.
struct HTTPDateReader: WebTimeReader {
    static let timeout: TimeInterval = 5

    func readTime(from url: URL) async -> Date? {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.timeoutIntervalForRequest = Self.timeout
        config.timeoutIntervalForResource = Self.timeout
        config.httpAdditionalHeaders = ["User-Agent": "Mergevale", "Accept-Language": "en"]
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: Self.timeout)
        request.httpMethod = "HEAD"
        request.httpShouldHandleCookies = false
        guard let answer = try? await session.data(for: request),
              let http = answer.1 as? HTTPURLResponse,
              let line = http.value(forHTTPHeaderField: "Date") else { return nil }
        return Self.parse(line)
    }

    /// The time in a Date line such as "Sun, 13 Dec 2026 15:44:34 GMT", nil when the line is not one.
    static func parse(_ line: String) -> Date? {
        formatter.date(from: line)
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "GMT")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return f
    }()
}
