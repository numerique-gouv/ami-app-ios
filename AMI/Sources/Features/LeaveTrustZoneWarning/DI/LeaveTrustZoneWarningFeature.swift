//
//  LeaveTrustZoneWarningFeature.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

@MainActor
final class LeaveTrustZoneWarningFeature {
    let leaveTrustZoneUseCase: HandleLeaveTrustZoneUseCase

    /// Builds the feature around the host's catalog-reading closure.
    /// The closure is invoked by `viewModel.prepare()`, so it must only
    /// do real work once the page is fully loaded.
    init(repository: any Sendable & TrustZonesRepository) {
        leaveTrustZoneUseCase = HandleLeaveTrustZoneUseCase(repository: repository)
    }

    func isTrustZone(for url: URL) async -> Bool {
        await leaveTrustZoneUseCase.isTrusted(url: url)
    }
}
