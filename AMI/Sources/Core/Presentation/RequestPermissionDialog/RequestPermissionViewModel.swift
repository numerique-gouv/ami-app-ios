//
//  RequestPermissionViewModel.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 04/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import SwiftUI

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

    func answer(_ value: RequestedPermissionState) {
        guard !answered else {
            return
        }
        answered = true
        permissionGrantedHandler(value)
    }
}
