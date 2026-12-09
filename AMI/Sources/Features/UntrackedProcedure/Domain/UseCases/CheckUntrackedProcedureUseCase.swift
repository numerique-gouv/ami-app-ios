//
//  CheckUntrackedProcedureUseCase.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

struct CheckUntrackedProcedureUseCase: Sendable {
    private let repository: any Sendable & UntrackedProcedureRepository

    init(repository: any Sendable & UntrackedProcedureRepository) {
        self.repository = repository
    }

    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        try await repository.isUntracked(for: url)
    }
}
