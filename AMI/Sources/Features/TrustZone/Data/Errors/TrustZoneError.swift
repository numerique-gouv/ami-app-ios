//
//  TrustZoneError.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Errors thrown by the TrustZone data layer.
enum TrustZoneError: Error & Sendable {
    /// The catalog could not be fetched or decoded; the associated value is
    /// the underlying failure, if any.
    case unableToFetch(Error?)
    /// The response was not usable; the associated value is the HTTP status
    /// code, or `nil` when the response was not an HTTP response at all.
    case badResponse(Int?)
}
