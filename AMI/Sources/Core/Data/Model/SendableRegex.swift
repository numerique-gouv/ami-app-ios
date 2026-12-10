//
//  SendableRegex.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Only use with regexes that contain no custom components or transform closures
/// (plain literals or Regex(String)).
///
/// `Regex` is not `Sendable`; a plain literal or string-built regex holds
/// no state beyond its pattern, so the wrapper is transfer-safe under
/// that restriction.
struct SendableRegex: @unchecked Sendable {
    typealias RegexType = Regex<Substring>
    let regex: RegexType

    init(_ regex: RegexType) {
        self.regex = regex
    }
}
