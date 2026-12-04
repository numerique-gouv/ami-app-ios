//
//  TrustZoneFeature.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// DI façade of the TrustZone feature.
///
/// Holds no isolated state (just a `Sendable` use case), so the whole
/// type is `nonisolated` — trust checks are callable from any isolation
/// domain with no actor hop.
nonisolated struct TrustZoneFeature {
    private let checkTrustZoneUseCase: CheckTrustZoneUseCase

    init(repository: any Sendable & TrustZonesRepository) {
        checkTrustZoneUseCase = CheckTrustZoneUseCase(repository: repository)
    }
}

/// Plays the Core `TrustZoneGate` role.
extension TrustZoneFeature: TrustZoneGate {
    func isTrusted(for url: URL) async -> Bool {
        await checkTrustZoneUseCase.isTrusted(url: url)
    }
}
