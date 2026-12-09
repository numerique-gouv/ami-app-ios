//
//  HTTPUntrackedProcedureDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

struct HTTPUntrackedProcedureDataSource: UntrackedProcedureDataSource, Sendable {
    private let request: URLRequest
    private let session: URLSession

    /// - Parameters:
    ///   - url: The catalog endpoint, host-decided (e.g. `BASE_URL/api-utils/service-urls-without-followup`).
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

    func fetchUntrackedProcedures() async throws(UntrackedProcedureError) -> UntrackedProcedureDTO {
        do {
            let (data, response) = try await session.data(for: request)

            guard response.isHTTPResponse else {
                throw UntrackedProcedureError.badResponse(nil)
            }

            guard response.isHTTPStatusCodeOk else {
                throw UntrackedProcedureError.badResponse(response.httpStatusCode)
            }

            do {
                return try JSONDecoder().decode(UntrackedProcedureDTO.self, from: data)
            } catch {
                throw UntrackedProcedureError.invalidPayload(error)
            }
        } catch let error as UntrackedProcedureError {
            throw error
        } catch {
            throw UntrackedProcedureError.unableToFetch(error)
        }
    }
}
