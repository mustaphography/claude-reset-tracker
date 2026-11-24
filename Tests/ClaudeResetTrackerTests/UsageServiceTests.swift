import XCTest
@testable import ClaudeResetTracker

final class UsageServiceTests: XCTestCase {
    private final class TestDelegate: NSObject, URLSessionTaskDelegate {}

    func testUsageSessionUsesEphemeralStorageAndBypassesCaches() throws {
        let delegate = TestDelegate()
        let session = UsageService.makeSession(delegate: delegate)
        defer { session.invalidateAndCancel() }

        XCTAssertTrue(session.delegate === delegate)
        let configuration = session.configuration
        XCTAssertNil(configuration.urlCache)
        XCTAssertEqual(configuration.requestCachePolicy, .reloadIgnoringLocalAndRemoteCacheData)
        let cookieStorage = try XCTUnwrap(configuration.httpCookieStorage)
        XCTAssertFalse(cookieStorage === HTTPCookieStorage.shared)
    }

    func testUsageSessionRefusesSameOriginAndCrossOriginRedirects() throws {
        let session = UsageService.makeSession()
        defer { session.invalidateAndCancel() }
        let delegate = try XCTUnwrap(session.delegate as? URLSessionTaskDelegate)
        let usageURL = try XCTUnwrap(URL(string: "https://usage.example.invalid/usage"))
        let task = session.dataTask(with: usageURL) // Leave the task suspended.

        for destination in ["https://usage.example.invalid/other", "https://other.example.invalid/"] {
            let redirectURL = try XCTUnwrap(URL(string: destination))
            let response = try XCTUnwrap(HTTPURLResponse(
                url: usageURL, statusCode: 302, httpVersion: nil,
                headerFields: ["Location": destination]
            ))
            let refused = expectation(description: "Refused redirect to \(destination)")
            delegate.urlSession?(
                session, task: task, willPerformHTTPRedirection: response,
                newRequest: URLRequest(url: redirectURL)
            ) { request in
                XCTAssertNil(request)
                refused.fulfill()
            }
            wait(for: [refused], timeout: 1)
        }
    }
}
