//
//  UntrackedProcedureFeature.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Public entry point for the UntrackedProcedure feature.
///
/// Assembles the domain use case around the host-supplied repository.
/// The host (currently `ServiceViewModel`) calls `isUntracked(for:)`
/// and handles the thrown error itself: a failed check must never
/// block the page, so the host keeps its default "not untracked"
/// state (no banner) and logs the error.
nonisolated struct UntrackedProcedureFeature: Sendable {
    private let useCase: CheckUntrackedProcedureUseCase

    /// Builds the feature around the host's repository.
    init(repository: any Sendable & UntrackedProcedureRepository) {
        useCase = CheckUntrackedProcedureUseCase(repository: repository)
    }

    /// Checks whether `url` belongs to the untracked-procedures catalog.
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        try await useCase.isUntracked(for: url)
    }
}
