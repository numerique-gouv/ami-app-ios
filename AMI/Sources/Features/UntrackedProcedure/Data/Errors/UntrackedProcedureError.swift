//
//  UntrackedProcedureError.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Failure to check the untracked-procedures catalog.
enum UntrackedProcedureError: Error & Sendable {
    /// The catalog could not be fetched. The `Error?`
    /// payload carries the underlying transport error when the request
    /// itself failed (network, timeout); it is `nil` when the server
    /// answered with a non-2xx HTTP status.
    case unableToFetch(Error?)
    /// The server answered 2xx but the body is not a
    /// valid catalog payload; the `Error` payload is the underlying
    /// `DecodingError`.
    case invalidPayload(Error)
}

/// Value-based equality, enabling exact thrown-value assertions in
/// unit tests.
extension UntrackedProcedureError: Equatable {}
