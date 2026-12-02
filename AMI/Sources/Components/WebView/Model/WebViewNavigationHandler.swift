//
//  WebViewNavigationHandler.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 21/10/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import WebKit

/// Decides whether a pending web view navigation should be allowed.
///
/// Use this to centralize navigation rules for a web view  (internal vs. external links,
/// promoted URLs, takeovers).
@MainActor
protocol WebViewNavigationHandler: AnyObject {
    /// The root url of the webview.
    var rootUrl: URL { get }
    /// The feature to handle navigation to URL destinations implemented as a native SwiftUI view.
    var promotedUrls: PromotedUrlsFeature? { get }
    /// The handler to detect and activate special links.
    var specialLinkHandler: any SpecialLinkProtocol { get }
    /// The gate that decides whether a destination URL belongs to a trusted zone.
    var trustZoneGate: any TrustZoneGate { get }

    /// Returns the navigation type decided from the navigation action.
    ///
    /// - Parameters: `navigationAction` the navigation action to analyze
    /// - Returns: the associated `WebViewNavigationType`
    func navigationType(for navigationAction: WKNavigationAction) async -> WebViewNavigationType

    /// The `WebViewNavigationPolicy` (.allow, .cancel, .download) associated to each navigation type.
    func policy(for navigationType: WebViewNavigationType) async -> WebViewNavigationPolicy

    /// Called before starting the navigation to destination.
    func prepareNavigation(to destination: WebViewNavigationType)

    /// Asks the user's permission to navigate outside the trust zone.
    ///
    /// Called by the web view for navigations to untrusted domains that
    /// `policy(for:)` cancelled. Return `.authorized` to let the host
    /// perform its alternative action (e.g. opening the destination in the
    /// external browser); return `.denied` to leave the navigation cancelled.
    func authorizeLeavingTrustZone() async -> RequestedPermissionState
}
