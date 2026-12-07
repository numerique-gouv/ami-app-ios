//
//  HTTPTrustZonesDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

struct HTTPTrustZonesDataSource: TrustZonesDataSource, Sendable {
    private let request: URLRequest
    private let session: URLSession

    init(url: URL, session: URLSession) {
        self.session = session
        request = Self.makeRequest(url: url)
    }

    private static func makeRequest(url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    func fetchTrustZones() async throws(TrustZoneError) -> TrustZonesDTO {
        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw TrustZoneError.badResponse(nil)
            }

            guard httpResponse.statusCode >= 200 || httpResponse.statusCode < 300 else {
                throw TrustZoneError.badResponse(httpResponse.statusCode)
            }

            return try JSONDecoder().decode(TrustZonesDTO.self, from: data)
        } catch let error as TrustZoneError {
            throw error
        } catch {
            throw TrustZoneError.unableToFetch(error)
        }
    }
}
