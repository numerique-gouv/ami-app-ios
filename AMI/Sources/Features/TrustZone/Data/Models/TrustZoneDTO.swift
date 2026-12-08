//
//  TrustZoneDTO.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//


/// Wire format of the trust zone catalog.
///
/// Each item is a **regular expression**: a URL host is trusted when it
/// whole-matches one of these patterns.
struct TrustZoneDTO: Decodable, Sendable {
    /// The trusted URL patterns (JSON key: `trusted_urls`).
    let trustedUrls: [String]

    private enum CodingKeys: String, CodingKey {
        case trustedUrls = "trusted_urls"
    }
}
