//
//  TrustZoneNavigationAction.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

enum TrustZoneNavigationAction: Sendable {
    case stayInside
    case allowToLeave
    case refuseToLeave
    case unknownState(URL)
}
