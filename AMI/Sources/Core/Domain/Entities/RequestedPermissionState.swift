//
//  RequestedPermissionState.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// The outcome of a permission requested from the user.
enum RequestedPermissionState: Sendable {
    /// The user authorized the action.
    case authorized
    /// The user declined the action, or no answer could be obtained.
    case denied
}

extension RequestedPermissionState: CustomStringConvertible {
    var description: String {
        switch self {
        case .authorized: "authorized"
        case .denied: "denied"
        }
    }
}
