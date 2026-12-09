//
//  UntrackedProcedureDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

nonisolated protocol UntrackedProcedureDataSource: Sendable {
    func fetchUntrackedProcedures() async throws(UntrackedProcedureError) -> UntrackedProcedureDTO
}
