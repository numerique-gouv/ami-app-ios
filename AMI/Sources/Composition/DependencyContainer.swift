//
//  DependencyContainer.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 30/09/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import CryptoKit
import Foundation
import WebKit

@MainActor
enum DependencyContainer {
    ///  The object to handle web links like `mailto:` or `tel:`…
    private static let specialLinkHandler = SpecialLinkHandler()

    static let appState = AMIAppState()
    /// A concrete Notification Event Publisher based on an AsyncStream.
    /// It publishes notification events to the unique RootViewModel that handles them.
    private static let notificationEventObserverFeature = NotificationEventObserverFeature(publisher: NotificationEventPublisherDataModule.makePublisher())
    /// The App-wide notification manager that forwards received notifications to a Notification Events Publisher.
    private static let notificationManager = {
        // The session pins in preproduction (handler set), system default elsewhere.
        let trustedUrlSession = ServerTrustURLSession(handler: certificatePinningFeature, configuration: .default)
        let registerDevice = RegisterDevice(trustedUrlSession: trustedUrlSession)
        return NotificationManager(registerDevice: registerDevice, eventPublisher: notificationEventObserverFeature.publisher)
    }()

    /// This common website DataStore will be injected in root views to be shared with all child webviews.
    private static let commonWebsiteDataStore: WKWebsiteDataStore = .default()

    /// ViewModel used by `SwiftUIWebView` preview in Xcode.
    static func makeSimulatorPreviewSwiftUIWebViewModel() -> SwiftUIWebView.ViewModel {
        let rootUrl = URL(string: "https://numerique.gouv.fr")!
        let model = SwiftUIWebView.ViewModel(rootUrl: rootUrl,
                                             websiteDataStore: .nonPersistent(),
                                             navigationHandler: DefaultWebViewNavigationHandler(rootUrl: rootUrl,
                                                                                                certificatePinning: nil,
                                                                                                promotedUrls: nil,
                                                                                                specialLinkHandler: specialLinkHandler),
                                             navigationState: DefaultWebViewNavigationState(),
                                             initialUserScripts: HomeUserScripts())
        return model
    }

    static func makeNotificationManager() -> NotificationManager {
        notificationManager
    }

    static func makePreviewHomeViewModel() -> HomeViewModel {
        HomeViewModel(rootUrl: URL(string: "https://numerique.gouv.fr")!,
                      websiteDataStore: .nonPersistent(),
                      certificatePinning: nil,
                      specialLinkHandler: specialLinkHandler,
                      notificationManager: notificationManager)
    }

    static func makePreviewServiceViewModel() -> ServiceViewModel {
        ServiceViewModel(rootUrl: URL(string: "https://numerique.gouv.fr")!,
                         websiteDataStore: .nonPersistent(),
                         certificatePinning: nil,
                         specialLinkHandler: specialLinkHandler) {
            AppLog.viewModel.log("\(AppLog.logHeader()) Back to home called")
        }
    }

    static func makePreviewSettingsViewModel() -> SettingsViewModel {
        SettingsViewModel(notificationManager: notificationManager)
    }

    static func makePreviewOnboardingViewModel() -> OnboardingViewModel {
        OnboardingViewModel(notificationManager: notificationManager)
    }

    #if IS_AMI_PRODUCTION
        private static let certificatePinningFeature: CertificatePinningFeature? = nil
    #elseif IS_AMI_PREPRODUCTION
        private static let certificatePinningFeature: CertificatePinningFeature? =
            CertificatePinningFeature(pinRules: [
                PinRule(pattern: Secrets.appPinnedDomainRegex,
                        pins: Secrets.appPinnedDomainSpkiSha256Base64.map {
                            PinFactory.spki.makePin(algorithm: .sha256, base64Representation: $0)
                        }),
            ])
    #elseif IS_AMI_STAGING
        // No certificate pinning for the moment.
        private static let certificatePinningFeature: CertificatePinningFeature? = nil
    #else
        // No certificate pinning for the moment.
        private static let certificatePinningFeature: CertificatePinningFeature? = nil
    #endif

    #if IS_AMI_PRODUCTION || IS_AMI_PREPRODUCTION

        static func makeRootViewModel() -> RootViewModel<HomeViewModel> {
            let homeViewModel = HomeViewModel(rootUrl: Config.shared.BASE_URL,
                                              websiteDataStore: commonWebsiteDataStore,
                                              certificatePinning: certificatePinningFeature,
                                              specialLinkHandler: specialLinkHandler,
                                              notificationManager: notificationManager)
            return RootViewModel(viewModel: homeViewModel,
                                 eventsSource: notificationEventObserverFeature.makeEventsSource())
        }

    #elseif IS_AMI_STAGING

        static func makeRootViewModel() -> RootViewModel<ReviewAppsListViewModel> {
            let reviewAppsListViewModel = ReviewAppsListViewModel(websiteDataStore: commonWebsiteDataStore,
                                                                  certificatePinning: certificatePinningFeature,
                                                                  specialLinkHandler: specialLinkHandler,
                                                                  notificationManager: notificationManager)
            return RootViewModel(viewModel: reviewAppsListViewModel,
                                 eventsSource: notificationEventObserverFeature.makeEventsSource())
        }

        static func makePreviewReviewAppsListViewModel() -> ReviewAppsListViewModel {
            ReviewAppsListViewModel(websiteDataStore: .nonPersistent(),
                                    certificatePinning: nil,
                                    specialLinkHandler: specialLinkHandler,
                                    notificationManager: notificationManager)
        }

    #endif
}
