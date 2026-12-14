//
//  UntrackedProcedureRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Read port for the untracked-procedures catalog.
nonisolated protocol UntrackedProcedureRepository {
    /// Returns `true` if `url` belongs to the untracked-procedures catalog.
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool
}
