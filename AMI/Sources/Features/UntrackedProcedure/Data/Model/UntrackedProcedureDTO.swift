//
//  UntrackedProcedureDTO.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Web DTO for the service-URLs-without-followup catalog endpoint.
///
/// Decoded from `{"service_urls_without_followup": ["https://..."]}`.
struct UntrackedProcedureDTO: Decodable, Sendable {
    let serviceUrlsWithoutFollowup: [URL]

    private enum CodingKeys: String, CodingKey {
        case serviceUrlsWithoutFollowup = "service_urls_without_followup"
    }
}
