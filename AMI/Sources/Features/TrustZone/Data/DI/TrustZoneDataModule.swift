//
//  TrustZoneDataModule.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Data-layer dependency injection module of the TrustZone feature.
enum TrustZoneDataModule {
    /// Builds the concrete (caching, self-loading) trust zone repository.
    ///
    /// The 1-hour catalog TTL is a feature-level policy: it is decided here,
    /// at the only place that knows the concrete implementation.
    static func makeRepository(url: URL, session: URLSession) -> any TrustZoneRepository & Sendable {
        CachingExpiringTrustZoneRepository(dataSource: HTTPTrustZoneDataSource(url: url, session: session),
                                           catalogTTL: 3600.0)
    }
}
