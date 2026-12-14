//
//  HTTPUntrackedProcedureDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// HTTP data source for the untracked-procedures catalog.
struct HTTPUntrackedProcedureDataSource: UntrackedProcedureDataSource, Sendable {
    private let request: URLRequest
    private let session: URLSession

    /// - Parameters:
    ///   - url: The catalog endpoint, host-decided (e.g. `BASE_URL/api-utils/service-urls-without-followup`).
    ///   - session: The `URLSession` to use for the request (currently `URLSession.shared`; a certificate-pinning-configured session once the CertificatePinning feature is merged).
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

    /// Performs the GET request, mapping every failure to the feature's
    /// typed error:
    /// - transport failure → `.unableToFetch(error)`,
    /// - non-2xx (or non-HTTP) response → `.unableToFetch(nil)`,
    /// - decode failure → `.invalidPayload(error)`.
    func fetchUntrackedProcedures() async throws(UntrackedProcedureError) -> UntrackedProcedureDTO {
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw .unableToFetch(error)
        }

        guard response.isHTTPResponse,
              response.isHTTPStatusCodeOk else {
            throw .unableToFetch(nil)
        }

        do {
            return try JSONDecoder().decode(UntrackedProcedureDTO.self, from: data)
        } catch {
            throw .invalidPayload(error)
        }
    }
}
