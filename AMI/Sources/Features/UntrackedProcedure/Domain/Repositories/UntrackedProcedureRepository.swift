//
//  UntrackedProcedureRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

nonisolated protocol UntrackedProcedureRepository {
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool
}
