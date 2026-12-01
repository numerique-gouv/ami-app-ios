//
//  WebViewNavigationPolicy.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 01/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// The policy to pass back to the webview navigation decision handler
/// when a new destination URL is evaluated.
enum WebViewNavigationPolicy {
    /// Allow the navigation to continue.
    case allow
    /// Cancel the navigation.
    case cancel
    /// Turn the navigation into a download.
    case download
}
