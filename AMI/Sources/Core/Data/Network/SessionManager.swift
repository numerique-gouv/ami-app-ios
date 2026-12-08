//
//  SessionManager.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 07/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Central provider of the app's `URLSession`.
///
/// Every network call must go through this manager's session so that
/// transport-level policies — notably certificate pinning — are configured
/// in exactly one place.
struct SessionManager: Sendable {
    /// The session to use for all network calls.
    /// Currently `URLSession.shared`; will become a dedicated configured
    /// session once certificate pinning is introduced.
    let session = URLSession.shared
}
