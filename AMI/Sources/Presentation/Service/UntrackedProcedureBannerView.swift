//
//  UntrackedProcedureBannerView.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 10/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import AmiDesignSystem
import SwiftUI

struct UntrackedProcedureBannerView: View {
    typealias CloseAction = () -> Void
    let title: String
    let message: String
    let closeAction: CloseAction

    var body: some View {
        VStack(spacing: 0.0) {
            HStack(spacing: 0.0) {
                AmiDesignSystem.Icons.System.informationFill.swiftUIImage
                    .foregroundStyle(AmiDesignSystem.Colors.Text.Default.info.swiftUIColor)
                    .padding(.trailing, 8.0)
                Text(title)
                    .dsfrFont(.h6)
                    .foregroundStyle(AmiDesignSystem.Colors.Text.Title.grey.swiftUIColor)
                Spacer()
                Button {
                    closeAction()
                } label: {
                    AmiDesignSystem.Icons.System.closeLine.swiftUIImage
                        .foregroundStyle(AmiDesignSystem.Colors.Artwork.Major.blueFrance.swiftUIColor)
                }
            }
            .padding(.horizontal, 16.0)
            .padding(.top, 16.0)
            .padding(.bottom, 4.0)
            Text(LocalizedStringKey(message))
                .padding(EdgeInsets(top: 0.0, leading: 16.0, bottom: 16.0, trailing: 36.0))
        }
        .background(AmiDesignSystem.Colors.Background.Contrast.info.swiftUIColor)
    }
}

#if DEBUG
    #Preview {
        UntrackedProcedureBannerView(title: "À noter",
                                     // swiftlint:disable:next line_length
                                     message: "Vous pouvez **faire cette démarche** depuis l’application. Le service en charge vous informera de son avancée directement par e-mail. Le **suivi** sur l'appli arrive **très bientôt** !",
                                     // swiftlint:disable:next applog_over_print
                                     closeAction: { print("Close action") })
    }
#endif
