//
//  ServiceView.swift
//  AMI
//
//  Created by Aline Bonnet on 19/10/2025.
//

import SwiftUI
import WebKit

struct ServiceView: View {
    @Bindable var viewModel: ServiceViewModel

    init(viewModel: ServiceViewModel) {
        self.viewModel = viewModel
    }

    @ViewBuilder
    private var webView: AMIWebView {
        AMIWebView(viewModel: viewModel.webViewModel)
    }

    @ViewBuilder
    private var backButton: some View {
        Button {
            viewModel.backToAmiViewAction?()
        } label: {
            Label(AMIL10n.amiTitle, systemImage: "arrowtriangle.left.fill")
                .bold()
        }
    }

    @ViewBuilder
    var body: some View {
        backButton
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8.0)
        webView
            // Hide Back button on Partner's view.
            .navigationBarBackButtonHidden(true)
            .task(id: viewModel.webViewModel.rootUrl) {
                // Load page now that all is ready.
                viewModel.webViewModel.loadInitialPage()
            }
            .onAppear {
                viewModel.trackAnalyticsScreenAccess()
            }
            // Install the permission dialog so it can be displayed above this subtree
            .requestPermissionDialog(presenter: viewModel.requestPermissionPresenter)
    }
}

#Preview {
    ServiceView(viewModel: DependencyContainer.makePreviewServiceViewModel())
}
