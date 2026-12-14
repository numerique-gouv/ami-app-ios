//
//  UntrackedProcedureDataSource.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Access point to the service-URLs-without-followup catalog as
/// published by the web service.
nonisolated protocol UntrackedProcedureDataSource: Sendable {
    /// Fetch the untracked-procedures catalog.
    /// - Throws `UntrackedProcedureError.unableToFetch` if the catalog
    ///   cannot be fetched (transport failure or non-2xx status).
    /// - Throws `UntrackedProcedureError.invalidPayload` if the payload
    ///   is malformed.
    func fetchUntrackedProcedures() async throws(UntrackedProcedureError) -> UntrackedProcedureDTO
}
