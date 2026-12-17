//
//  RequestPermissionDialog.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 04/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import AmiDesignSystem
import SwiftUI

/// The permission dialog content: icon, title, message and allow/decline buttons.
///
/// The buttons route the user's decision through `viewModel.answer(_:)`.
/// Dismissal by backdrop tap is handled by `RequestPermissionViewModifier`,
/// which counts it as a `.denied` answer.
struct RequestPermissionDialog: View {
    private let viewModel: RequestPermissionViewModel

    init(viewModel: RequestPermissionViewModel) {
        self.viewModel = viewModel
    }

    @ViewBuilder
    private var mainIcon: some View {
        viewModel.icon
    }

    @ViewBuilder
    private var title: some View {
        Text(viewModel.title)
            .multilineTextAlignment(.center)
            .dsfrFont(.h5, lineSpacing: 0.0)
            .lineSpacing(0.0)
            .foregroundStyle(AmiDesignSystem.Colors.Text.Label.grey.swiftUIColor)
    }

    @ViewBuilder
    private var message: some View {
        Text(viewModel.message)
            .multilineTextAlignment(.center)
            .dsfrFont(.textMD, lineSpacing: 0.0)
            .lineSpacing(0.0)
            .foregroundStyle(AmiDesignSystem.Colors.Text.Label.grey.swiftUIColor)
    }

    @ViewBuilder
    private var allowButton: some View {
        Button {
            viewModel.answer(.authorized)
        } label: {
            Text(AMIL10n.commonContinue)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(ButtonStyleDsfr(type: .primary))
    }

    @ViewBuilder
    private var declineButton: some View {
        Button {
            viewModel.answer(.denied)
        } label: {
            Text(AMIL10n.commonCancel)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(ButtonStyleDsfr(type: .secondary))
    }

    var body: some View {
        VStack(spacing: 0.0) {
            mainIcon
                .padding(.bottom, 12.0)
            title
                .padding(.bottom, 16.0)
            message
                .padding(.bottom, 16.0)
            allowButton
                .padding(.bottom, 16.0)
            declineButton
        }
    }
}

#Preview {
    // swiftlint:disable applog_over_print
    let viewModel = RequestPermissionViewModel(icon: Asset.Images.exitTrustZoneIcon.swiftUIImage,
                                               title: "Title",
                                               message: "The dialog messge",
                                               allowButtonLabel: "Allow",
                                               declineButtonLabel: "Decline") { granted in
        print("Permission granted: \(granted)")
    }

    RequestPermissionDialog(viewModel: viewModel)
    // swiftlint:enable applog_over_print
}
