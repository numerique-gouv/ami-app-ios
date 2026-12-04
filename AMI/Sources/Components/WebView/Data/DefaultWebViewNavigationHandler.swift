//
//  DefaultWebViewNavigationHandler.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 20/10/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import WebKit

final class DefaultWebViewNavigationHandler: WebViewNavigationHandler {
    /// The root url of the webview.
    let rootUrl: URL
    /// The promoted urls feature of the webview.
    var promotedUrls: PromotedUrlsFeature?
    /// The
    let specialLinkHandler: any SpecialLinkProtocol
    let trustZoneGate: any TrustZoneGate

    init(rootUrl: URL,
         promotedUrls: PromotedUrlsFeature? = nil,
         specialLinkHandler: any SpecialLinkProtocol,
         trustZoneGate: any TrustZoneGate) {
        self.rootUrl = rootUrl
        self.promotedUrls = promotedUrls
        self.specialLinkHandler = specialLinkHandler
        self.trustZoneGate = trustZoneGate
    }

    /// Always authorize navigation to any destination.
    func navigationType(for navigationAction: WKNavigationAction) async -> WebViewNavigationType {
        .sameWebview
    }

    /// Always allow navigation for any destination.
    func policy(for navigationType: WebViewNavigationType) async -> WebViewNavigationPolicy {
        .allow
    }

    /// Called before starting the navigation to destination.
    func prepareNavigation(to destination: WebViewNavigationType) {}

    /// By default, refuse navigation outside trust zone.
    func authorizeLeavingTrustZone() async -> RequestedPermissionState {
        .denied
    }
}
