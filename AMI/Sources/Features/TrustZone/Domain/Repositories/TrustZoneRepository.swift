//
//  TrustZoneRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Grants access to the trust zone catalog.
nonisolated protocol TrustZoneRepository {
    /// Returns `true` if the URL host belongs to a trust zone.
    ///
    /// Implementations are self-loading and never throw: a load failure
    /// degrades rather than propagates.
    func isTrusted(for url: URL) async -> Bool
}
