//
//  MatomoAnalyticsTracker.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 16/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import MatomoTracker

struct MatomoAnalyticsTracker {
    private let matomoTracker: MatomoTracker

    init(siteID: String, baseURL: URL) {
        #if IS_AMI_PRODUCTION
            // Hide `environment` value in Production environment.
            let environment = ""
        #elseif IS_AMI_PREPRODUCTION
            let environment = "preproduction"
        #elseif IS_AMI_STAGING
            let environment = "staging"
        #else
            let environment = "unknown"
        #endif

        let environmentPrefix = if environment.count > 0 { " " } else { "" }
        let userAgent = "ios\(environmentPrefix)\(environment)"

        matomoTracker = MatomoTracker(siteID: siteID,
                                      baseURL: baseURL,
                                      userAgent: userAgent)
        matomoTracker.isOptedOut = false
    }
}

extension MatomoAnalyticsTracker: AnalyticsTracker {
    func track(_ event: AnalyticsEvent) {

    }
}
