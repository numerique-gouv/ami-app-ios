//
//  TrustZoneDataModule.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

enum TrustZoneDataModule {
    static func makeRepository(url: URL, session: URLSession) -> any TrustZonesRepository & Sendable {
        CachingExpiringTrustZonesRepository(dataSource: HTTPTrustZonesDataSource(url: url, session: session),
                                            catalogTTL: 3600.0)
    }
}
