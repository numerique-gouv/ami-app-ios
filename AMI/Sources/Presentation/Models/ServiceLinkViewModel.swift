//
//  ServiceLinkViewModel.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 01/09/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import WebKit

@MainActor
struct ServiceLinkViewModel {
    typealias DismissedAction = () -> Void

    private let destinationUrl: URL
    private let dataStore: WKWebsiteDataStore
    private let sourceUrl: URL?
    /// The handler to detect and activate special links.
    private let specialLinkHandler: any SpecialLinkProtocol

    let model: ServiceViewModel

    init(destinationUrl: URL,
         dataStore: WKWebsiteDataStore,
         sourceUrl: URL? = nil,
         specialLinkHandler: any SpecialLinkProtocol,
         trustZoneGate: any TrustZoneGate,
         analyticsTracker: any AnalyticsTracker,
         destinationViewDismissedAction: DismissedAction?) {
        self.destinationUrl = destinationUrl
        self.dataStore = dataStore
        self.sourceUrl = sourceUrl
        self.specialLinkHandler = specialLinkHandler

        model = ServiceViewModel(rootUrl: destinationUrl,
                                 websiteDataStore: dataStore,
                                 refererUrl: sourceUrl,
                                 specialLinkHandler: specialLinkHandler,
                                 trustZoneGate: trustZoneGate,
                                 analyticsTracker: analyticsTracker,
                                 backToAmiViewAction: destinationViewDismissedAction)
    }
}

extension ServiceLinkViewModel: @MainActor Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.destinationUrl == rhs.destinationUrl && lhs.dataStore == rhs.dataStore && lhs.sourceUrl == rhs.sourceUrl
    }
}

extension ServiceLinkViewModel: @MainActor Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(destinationUrl)
        hasher.combine(sourceUrl)
        hasher.combine(dataStore)
    }
}
