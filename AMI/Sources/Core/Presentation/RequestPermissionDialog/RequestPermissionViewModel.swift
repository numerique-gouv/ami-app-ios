//
//  RequestPermissionViewModel.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 04/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import SwiftUI

/// View model of a single pending permission request.
///
/// Holds the dialog content and routes the user's decision back to the
/// presenter. The `answered` guard makes `answer(_:)` idempotent, so the
/// presenter's continuation can never be resumed twice.
@MainActor
@Observable
final class RequestPermissionViewModel: Identifiable {
    typealias PermissionGrantedHandler = (RequestedPermissionState) -> Void

    let id = UUID()
    let icon: Image
    let title: String
    let message: String
    let allowButtonLabel: String
    let declineButtonLabel: String
    let permissionGrantedHandler: PermissionGrantedHandler

    /// Whether the request was already answered; ignores any further answer.
    var answered = false

    init(icon: Image,
         title: String,
         message: String,
         allowButtonLabel: String,
         declineButtonLabel: String,
         permissionGrantedHandler: @escaping PermissionGrantedHandler) {
        self.icon = icon
        self.title = title
        self.message = message
        self.allowButtonLabel = allowButtonLabel
        self.declineButtonLabel = declineButtonLabel
        self.permissionGrantedHandler = permissionGrantedHandler
    }

    /// Forwards the user's decision to the presenter.
    /// Safe to call multiple times: only the first call is forwarded.
    func answer(_ value: RequestedPermissionState) {
        guard !answered else {
            return
        }
        answered = true
        permissionGrantedHandler(value)
    }
}
