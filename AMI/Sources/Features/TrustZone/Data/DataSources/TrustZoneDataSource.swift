//
//  TrustZoneDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Fetches the trust zone catalog from its origin.
nonisolated protocol TrustZoneDataSource: Sendable {
    /// Fetches and decodes the catalog.
    ///
    /// - Returns: The decoded catalog.
    /// - Throws: `TrustZoneError` when the fetch or the decoding fails.
    func fetchTrustZone() async throws(TrustZoneError) -> TrustZoneDTO
}
