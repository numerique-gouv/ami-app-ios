//
//  CheckTrustZoneUseCase.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

struct CheckTrustZoneUseCase: Sendable {
    private let repository: any Sendable & TrustZoneRepository

    init(repository: any Sendable & TrustZoneRepository) {
        self.repository = repository
    }

    func isTrusted(url: URL) async -> Bool {
        await repository.isTrusted(for: url)
    }
}
