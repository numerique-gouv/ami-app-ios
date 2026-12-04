//
//  TrustZonesRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

nonisolated protocol TrustZonesRepository {
    /// Return `true` if URL host matches any item in trust zones.
    func isTrusted(for url: URL) async -> Bool
}
