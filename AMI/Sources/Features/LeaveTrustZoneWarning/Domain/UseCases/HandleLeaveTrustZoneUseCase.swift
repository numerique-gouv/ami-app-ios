//
//  HandleLeaveTrustZoneUseCase.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

struct HandleLeaveTrustZoneUseCase: Sendable {
    private let repository: any Sendable & TrustZonesRepository

    init(repository: any Sendable & TrustZonesRepository) {
        self.repository = repository
    }

    func isTrusted(url: URL) async -> Bool {
        await repository.isTrusted(for: url)
    }
}
