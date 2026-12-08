//
//  HTTPTrustZoneDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Trust zone data source backed by an HTTP `GET` with a JSON response.
struct HTTPTrustZoneDataSource: TrustZoneDataSource, Sendable {
    private let request: URLRequest
    private let session: URLSession

    /// - Parameters:
    ///   - url: The catalog endpoint, host-decided (e.g. `BASE_URL/api-utils/trusted_urls`).
    ///   - session: The `URLSession` to use, provided by `SessionManager`.
    init(url: URL, session: URLSession) {
        self.session = session
        request = Self.makeRequest(url: url)
    }

    /// Builds the GET request (JSON content type).
    private static func makeRequest(url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    /// Fetches and decodes the catalog.
    ///
    /// - Throws: `TrustZoneError.badResponse(nil)` for a non-HTTP response,
    ///   `.badResponse(code)` for a non-2xx status, `.unableToFetch(_:)` for
    ///   a network or decoding failure.
    func fetchTrustZone() async throws(TrustZoneError) -> TrustZoneDTO {
        do {
            let (data, response) = try await session.data(for: request)

            guard response.isHTTPResponse else {
                throw TrustZoneError.badResponse(nil)
            }

            guard response.isHTTPStatusCodeOk else {
                throw TrustZoneError.badResponse(response.httpStatusCode)
            }

            return try JSONDecoder().decode(TrustZoneDTO.self, from: data)
        } catch let error as TrustZoneError {
            throw error
        } catch {
            throw TrustZoneError.unableToFetch(error)
        }
    }
}
