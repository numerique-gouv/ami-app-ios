//
//  CheckTrustZoneUseCase.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Checks whether a URL belongs to a trust zone.
struct CheckTrustZoneUseCase: Sendable {
    private let repository: any Sendable & TrustZoneRepository

    init(repository: any Sendable & TrustZoneRepository) {
        self.repository = repository
    }

    /// Returns `true` if the URL host belongs to a trust zone.
    /// See `TrustZoneRepository.isTrusted(for:)` for the contract.
    func isTrusted(url: URL) async -> Bool {
        await repository.isTrusted(for: url)
    }
}
