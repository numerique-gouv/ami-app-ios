//
//  TrustZonesDTO.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

struct TrustZonesDTO: Decodable, Sendable {
    let trustedUrls: [String]

    private enum CodingKeys: String, CodingKey {
        case trustedUrls = "trusted_urls"
    }
}
