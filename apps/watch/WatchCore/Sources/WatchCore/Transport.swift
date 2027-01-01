import Foundation

/// `URLSession`, without cookies or a cache on disk. It follows no redirect: that could take a
/// phone number or a token to another server.
public final class URLSessionTransport: NSObject, HTTPTransport, URLSessionTaskDelegate {
    private let session: URLSession = {
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 15
        return URLSession(configuration: settings)
    }()

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request, delegate: self)
        guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, response)
    }

    public func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? { nil }
}

/// Asks the system to let the app finish something after the wrist went down.
struct StayAwake {
    private let done = DispatchSemaphore(value: 0)

    init(_ reason: String) {
        #if os(watchOS)
        ProcessInfo.processInfo.performExpiringActivity(withReason: reason) { [done] isExpiring in
            if !isExpiring { done.wait() }
        }
        #endif
    }

    func end() { done.signal() }
}
