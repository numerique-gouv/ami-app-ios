//
//  UntrackedProcedureError.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

enum UntrackedProcedureError: Error & Sendable {
    case unableToFetch(Error?)
    case badResponse(Int?)
    case invalidPayload(Error)
    case catalogNotLoaded
}
