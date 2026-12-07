//
//  HTTPTrustZonesDataSourceTests.swift
//
//  Real data source against a stubbed URLSession (URLProtocol):
//  status-code mapping and JSON decoding.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation
import Testing

@testable import AMI_Staging

/// Minimal URLProtocol stub. The outcome is static because URLProtocol
/// instances are created by the session; the suite is `.serialized` so
/// tests never interleave.
private final class StubURLProtocol: URLProtocol {
    enum Outcome {
        case response(Data, HTTPURLResponse)
        case nonHTTPResponse(URLResponse)
    }

    static var outcome: Outcome = .response(Data("{}".utf8),
                                            HTTPURLResponse(url: URL(string: "https://stub.example")!,
                                                            statusCode: 200,
                                                            httpVersion: nil,
                                                            headerFields: nil)!)

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        switch Self.outcome {
        case let .response(data, httpResponse):
            client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        case let .nonHTTPResponse(response):
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data())
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}
}

@Suite("HTTPTrustZonesDataSource", .serialized)
struct HTTPTrustZonesDataSourceTests {
    private let url = URL(string: "https://stub.example/api-utils/trusted_urls")!

    private var dataSource: HTTPTrustZonesDataSource {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return HTTPTrustZonesDataSource(url: url,
                                        session: URLSession(configuration: configuration))
    }

    @Test func decodesCatalogOnSuccess() async {
        StubURLProtocol.outcome = .response(
            Data(#"{"trusted_urls": ["a\\.example", "b\\.gouv\\.fr"]}"#.utf8),
            HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
        )

        do {
            let dto = try await dataSource.fetchTrustZones()
            #expect(dto.trustedUrls == ["a\\.example", "b\\.gouv\\.fr"])
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test func non2xxStatusThrowsBadResponseWithCode() async {
        StubURLProtocol.outcome = .response(
            Data(#"{"trusted_urls": []}"#.utf8),
            HTTPURLResponse(url: url, statusCode: 503, httpVersion: nil, headerFields: nil)!
        )

        do {
            _ = try await dataSource.fetchTrustZones()
            Issue.record("Expected an error")
        } catch {
            switch error {
            case let .badResponse(code):
                #expect(code == 503)
            case let .unableToFetch(underlying):
                Issue.record("Wrong error case, underlying: \(String(describing: underlying))")
            }
        }
    }

    @Test func nonHttpResponseThrowsBadResponseWithoutCode() async {
        StubURLProtocol.outcome = .nonHTTPResponse(
            URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
        )

        do {
            _ = try await dataSource.fetchTrustZones()
            Issue.record("Expected an error")
        } catch {
            guard case .badResponse(nil) = error else {
                Issue.record("Wrong error: \(error)")
                return
            }
        }
    }

    @Test func malformedJSONThrowsUnableToFetch() async {
        StubURLProtocol.outcome = .response(
            Data(#"{"wrong_key": []}"#.utf8),
            HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
        )

        do {
            _ = try await dataSource.fetchTrustZones()
            Issue.record("Expected an error")
        } catch {
            guard case .unableToFetch = error else {
                Issue.record("Wrong error: \(error)")
                return
            }
        }
    }
}

// swiftformat:enable all
// swiftlint:enable all
