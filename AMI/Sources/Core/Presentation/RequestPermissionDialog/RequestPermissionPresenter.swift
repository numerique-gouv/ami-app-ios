//
//  RequestPermissionPresenter.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 04/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import SwiftUI

@MainActor
@Observable
final class RequestPermissionPresenter {
    var current: RequestPermissionViewModel?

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
