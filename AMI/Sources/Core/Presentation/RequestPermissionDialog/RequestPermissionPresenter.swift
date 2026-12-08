//
//  RequestPermissionPresenter.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 04/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import SwiftUI

/// Asks the user for a permission and suspends until the user answers.
///
/// Install the dialog once with `requestPermissionDialog(presenter:)`,
/// high enough in the view tree to cover the screens that may ask.
///
/// ```swift
/// let state = await presenter.requestPermission(icon: ..., title: ..., message: ...,
///                                                allowButtonLabel: ..., declineButtonLabel: ...)
/// if state == .authorized { /* proceed */ }
/// ```
@MainActor
@Observable
final class RequestPermissionPresenter {
    /// The pending permission request's view model, or `nil` if none.
    /// Observed by the view to present the dialog.
    var current: RequestPermissionViewModel?

    /// Presents the permission dialog and suspends until the user answers.
    ///
    /// Only one request can be pending at a time: a call made while another
    /// request is pending returns `.denied` immediately.
    func requestPermission(icon: Image,
                           title: String,
                           message: String,
                           allowButtonLabel: String,
                           declineButtonLabel: String) async -> RequestedPermissionState {
        guard current == nil else {
            return .denied // a permission request is already pending
        }

        return await withCheckedContinuation { continuation in
            current = RequestPermissionViewModel(icon: icon,
                                                 title: title,
                                                 message: message,
                                                 allowButtonLabel: allowButtonLabel,
                                                 declineButtonLabel: declineButtonLabel) { [weak self] granted in
                defer {
                    self?.current = nil
                }
                continuation.resume(returning: granted)
            }
        }
    }
}
