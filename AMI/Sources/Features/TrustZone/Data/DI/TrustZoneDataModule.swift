//
//  TrustZoneDataModule.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

enum TrustZoneDataModule {
    static func makeRepository(rootUrl: URL) -> any TrustZonesRepository & Sendable {
        CachingExpiringTrustZonesRepository(dataSource: URLRequestTrustZonesDataSource(rootUrl: rootUrl))
    }
}
