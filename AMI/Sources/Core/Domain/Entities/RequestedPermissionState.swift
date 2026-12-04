//
//  RequestedPermissionState.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

enum RequestedPermissionState: Sendable {
    case authorized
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
