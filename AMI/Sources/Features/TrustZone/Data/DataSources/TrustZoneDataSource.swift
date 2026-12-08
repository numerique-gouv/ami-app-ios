//
//  TrustZoneDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

nonisolated protocol TrustZoneDataSource: Sendable {
    func fetchTrustZone() async throws(TrustZoneError) -> TrustZoneDTO
}
