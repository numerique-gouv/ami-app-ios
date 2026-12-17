//
//  HomeView.swift
//  AMI
//
//  Created by Aline Bonnet on 19/10/2025.
//

import AmiDesignSystem
import SwiftUI
import WebKit

struct HomeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) var dismiss
    @Bindable var viewModel: HomeViewModel

    init(viewModel: HomeViewModel) {
        self.viewModel = viewModel
    }

    @ToolbarContentBuilder
    private var toolbarBackButton: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                handleBackAction()
            } label: {
                Label(AMIL10n.commonBack, systemImage: "chevron.left")
                    .labelStyle(.titleAndIcon) // needed for title to be displayed when located in toolbar.
                    .fixedSize() // needed for title to be fully displayed.
            }
            .buttonStyle(.borderless)
            .padding(8.0)
        }
    }

    @ViewBuilder
    private var webView: AMIWebView {
        AMIWebView(viewModel: viewModel.webViewModel)
    }

    // Temporarily display back button when on OIDC page.
    @ViewBuilder
    private var backButton: some View {
        Button {
            viewModel.webViewModel.goBackToRootUrl()
        } label: {
            Label(AMIL10n.amiTitle, systemImage: "arrowtriangle.left.fill")
                .bold()
        }
    }

    @ViewBuilder
    var body: some View {
        // Temporarily display back button when on OIDC page.
        if viewModel.showBackButton {
            backButton
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8.0)
        }
        webView
            .toolbar {
                toolbarBackButton
            }
            .sheet(isPresented: $viewModel.isPresentingSettings) {
                SettingsView(viewModel: viewModel.makeSettingsViewModel())
            }
            .customDialog(isPresented: $viewModel.isPresentingNotificationsActivationDialog) {
                HomeActivateNotificationsDialog(
                    confirmAction: { viewModel.confirmActivateNotificationsDialog() },
                    cancelAction: { viewModel.cancelActivateNotificationsDialog() }
                )
            }
            // Install the permission dialog so it can be displayed above this subtree.
            .requestPermissionDialog(presenter: viewModel.requestPermissionPresenter)
            .navigationTitle(AMIL10n.amiTitle)
            .navigationBarHidden(true)
            .navigationDestination(item: $viewModel.selectedDestination) { destination in
                ServiceView(viewModel: destination.model)
            }
            .onAppear {
                viewModel.trackAnalyticsScreenAccess()
            }
            .onChange(of: scenePhase) { _, newPhase in
                switch newPhase {
                case .active:
                    Task {
                        // Application did become active again.
                        // 1. Live update NativeAppState variable `pushNotificationEnabled` when coming back from iOS settings.
                        await viewModel.updateNativeAppStatePushNotificationEnabled()
                        // 2. Relaunch websocket if necessary.
                        await viewModel.emitRegenerateWebSocketEvent()
                    }
                case .inactive, .background:
                    break
                @unknown default:
                    break
                }
            }
    }

    private func handleBackAction() {
        if webView.canGoBack {
            webView.goBack()
        } else {
            dismiss()
        }
    }
}

#Preview {
    HomeView(viewModel: DependencyContainer.makePreviewHomeViewModel())
}
