//
//  TrustZoneGate.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 04/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Gate over the app's trust zone: decides whether a destination URL
/// belongs to a trusted zone.
///
/// Core must not depend on features, so the protocol lives here and the
/// TrustZone feature conforms to it.
nonisolated protocol TrustZoneGate: Sendable {
    /// Returns `true` if the URL host belongs to a trusted zone.
    func isTrusted(for url: URL) async -> Bool
}
