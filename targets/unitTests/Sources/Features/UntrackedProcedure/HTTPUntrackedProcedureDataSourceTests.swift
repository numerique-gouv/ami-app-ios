//
//  HTTPUntrackedProcedureDataSourceTests.swift
//
//  Tests the HTTP data source's response/error mapping through a
//  `URLProtocol` stub. The stub derives its behavior from the request
//  path, so no state is shared between tests.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation
import Testing

@testable import AMI_Staging

/// Serves canned responses based on the request path:
/// - `/ok`            -> 200 + valid catalog JSON
/// - `/malformed`     -> 200 + invalid JSON
/// - `/status/404`    -> 404 + empty body
/// - `/transport-error` -> `URLError` (no HTTP response at all)
private final class StubURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        switch request.url?.path ?? "" {
        case "/ok":
            let payload = #"{"service_urls_without_followup":["https://untracked.example.fr/forme-00"]}"#
            respond(statusCode: 200, body: Data(payload.utf8))
        case "/malformed":
            respond(statusCode: 200, body: Data("{not valid json".utf8))
        case "/status/404":
            respond(statusCode: 404, body: Data())
        case "/transport-error":
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        default:
            respond(statusCode: 500, body: Data())
        }
    }

    override func stopLoading() {}

    private func respond(statusCode: Int, body: Data) {
        guard
            let response = HTTPURLResponse(
                url: request.url!, statusCode: statusCode,
                httpVersion: nil, headerFields: nil
            )
        else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }
}

@Suite("HTTPUntrackedProcedureDataSource")
struct HTTPUntrackedProcedureDataSourceTests {
    private func dataSource(path: String) -> HTTPUntrackedProcedureDataSource {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return HTTPUntrackedProcedureDataSource(
            url: URL(string: "https://stub.local\(path)")!,
            session: URLSession(configuration: configuration)
        )
    }

    @Test func validPayloadDecodesToDTO() async throws {
        let dto = try await dataSource(path: "/ok").fetchUntrackedProcedures()

        #expect(dto.serviceUrlsWithoutFollowup == [URL(string: "https://untracked.example.fr/forme-00")!])
    }

    @Test func malformedPayloadThrowsInvalidPayload() async {
        do {
            _ = try await dataSource(path: "/malformed").fetchUntrackedProcedures()
            Issue.record("Expected an error")
        } catch {
            guard case .invalidPayload(let underlying) = error
            else {
                Issue.record("Expected .invalidPayload, got \(error)")
                return
            }
            #expect(underlying is DecodingError)
        }
    }

    @Test func badStatusCodeThrowsUnableToFetchWithoutUnderlyingError() async {
        do {
            _ = try await dataSource(path: "/status/404").fetchUntrackedProcedures()
            Issue.record("Expected an error")
        } catch {
            guard case .unableToFetch(let underlying) = error
            else {
                Issue.record("Expected .unableToFetch, got \(error)")
                return
            }
            #expect(underlying == nil)
        }
    }

    @Test func transportFailureThrowsUnableToFetchWithUnderlyingError() async {
        do {
            _ = try await dataSource(path: "/transport-error").fetchUntrackedProcedures()
            Issue.record("Expected an error")
        } catch {
            guard case .unableToFetch(let underlying) = error
            else {
                Issue.record("Expected .unableToFetch, got \(error)")
                return
            }
            #expect(underlying is URLError)
        }
    }
}

// swiftformat:enable all
// swiftlint:enable all
