//
//  CheckUntrackedProcedureUseCase.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Checks whether a service URL belongs to the untracked-procedures
/// catalog.
///
/// Passthrough of the repository: any `UntrackedProcedureError` is
/// propagated unchanged.
struct CheckUntrackedProcedureUseCase: Sendable {
    private let repository: any Sendable & UntrackedProcedureRepository

    init(repository: any Sendable & UntrackedProcedureRepository) {
        self.repository = repository
    }

    /// Checks whether `url` belongs to the untracked-procedures catalog.
    /// - Throws the repository's `UntrackedProcedureError` unchanged.
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        try await repository.isUntracked(for: url)
    }
}
