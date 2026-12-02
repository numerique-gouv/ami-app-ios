//
//  RequestPermissionViewModifier.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 04/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import SwiftUI

/// Binds `customDialog` to a `RequestPermissionPresenter`.
///
/// The `isPresented` binding is derived from `presenter.current`: setting it
/// to `false` — i.e. tapping the dimmed backdrop — counts as a `.denied`
/// answer, since the dialog content has no explicit decline path of its own
/// for that gesture.
struct RequestPermissionViewModifier: ViewModifier {
    let presenter: RequestPermissionPresenter

    func body(content: Content) -> some View {
        content.customDialog(isPresented: Binding(
            get: { presenter.current != nil },
            set: { value in
                if !value { // Custom dialog dismissed by backdrop tap.
                    presenter.current?.answer(.denied)
                }
            }
        )) {
            if let currentPresenter = presenter.current {
                RequestPermissionDialog(viewModel: currentPresenter)
            }
        }
    }
}

extension View {
    /// Install once, at the root of the view tree.
    func requestPermissionDialog(presenter: RequestPermissionPresenter) -> some View {
        modifier(RequestPermissionViewModifier(presenter: presenter))
    }
}
