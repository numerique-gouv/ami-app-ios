//
//  DependencyContainer.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 30/09/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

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
    /// The notification manager that forwards received notifications to a Notification Events Publisher.
    private static let notificationManager = NotificationManager(eventPublisher: notificationEventObserverFeature.publisher, session: sessionManager.session)
    /// This common website DataStore will be injected in root views to be shared with all child webviews.
    private static let commonWebsiteDataStore: WKWebsiteDataStore = .default()
    /// The session manager: single source of the `URLSession` used by all network calls.
    private static let sessionManager = SessionManager()
    /// The TrustZone feature, consumed through the Core `TrustZoneGate` protocol
    private static let trustZoneGate = TrustZoneFeature(repository: TrustZoneDataModule.makeRepository(url: Config.shared.BASE_URL.appendingPathComponent("api-utils/trusted_urls"),
                                                                                                       session: sessionManager.session))

    private static let analyticsTracker = MatomoAnalyticsTracker(siteID: Secrets.publicMatomoSiteId, baseURL: URL(string: Secrets.publicMatomoUrl)!)

    /// ViewModel used by `SwiftUIWebView` preview in Xcode.
    static func makeSimulatorPreviewSwiftUIWebViewModel() -> SwiftUIWebView.ViewModel {
        let rootUrl = URL(string: "https://numerique.gouv.fr")!
        let model = SwiftUIWebView.ViewModel(rootUrl: rootUrl,
                                             websiteDataStore: .nonPersistent(),
                                             navigationHandler: DefaultWebViewNavigationHandler(rootUrl: rootUrl,
                                                                                                specialLinkHandler: specialLinkHandler,
                                                                                                trustZoneGate: trustZoneGate),
                                             navigationState: DefaultWebViewNavigationState(),
                                             initialUserScripts: HomeUserScripts())

        #if DEBUG
            model.acceptSelfSignedCertificate = true
        #endif

        return model
    }

    static func makeNotificationManager() -> NotificationManager {
        notificationManager
    }

    static func makePreviewHomeViewModel() -> HomeViewModel {
        HomeViewModel(rootUrl: URL(string: "https://numerique.gouv.fr")!,
                      websiteDataStore: .nonPersistent(),
                      specialLinkHandler: specialLinkHandler,
                      trustZoneGate: trustZoneGate,
                      notificationManager: notificationManager,
                      analyticsTracker: analyticsTracker)
    }

    static func makePreviewServiceViewModel() -> ServiceViewModel {
        ServiceViewModel(rootUrl: URL(string: "https://numerique.gouv.fr")!,
                         websiteDataStore: .nonPersistent(),
                         specialLinkHandler: specialLinkHandler,
                         trustZoneGate: trustZoneGate,
                         analyticsTracker: analyticsTracker) {
            AppLog.viewModel.log("\(AppLog.logHeader()) Back to home called")
        }
    }

    static func makePreviewSettingsViewModel() -> SettingsViewModel {
        SettingsViewModel(notificationManager: notificationManager,
                          analyticsTracker: analyticsTracker)
    }

    #if IS_AMI_PRODUCTION || IS_AMI_PREPRODUCTION

        static func makeRootViewModel() -> RootViewModel<HomeViewModel> {
            let homeViewModel = HomeViewModel(rootUrl: Config.shared.BASE_URL,
                                              websiteDataStore: commonWebsiteDataStore,
                                              specialLinkHandler: specialLinkHandler,
                                              trustZoneGate: trustZoneGate,
                                              notificationManager: notificationManager,
                                              analyticsTracker: analyticsTracker)
            return RootViewModel(viewModel: homeViewModel,
                                 eventsSource: notificationEventObserverFeature.makeEventsSource())
        }

    #elseif IS_AMI_STAGING

        static func makeRootViewModel() -> RootViewModel<ReviewAppsListViewModel> {
            let reviewAppsListViewModel = ReviewAppsListViewModel(websiteDataStore: commonWebsiteDataStore,
                                                                  specialLinkHandler: specialLinkHandler,
                                                                  trustZoneGate: trustZoneGate,
                                                                  notificationManager: notificationManager,
                                                                  analyticsTracker: analyticsTracker)
            return RootViewModel(viewModel: reviewAppsListViewModel,
                                 eventsSource: notificationEventObserverFeature.makeEventsSource())
        }

        static func makePreviewReviewAppsListViewModel() -> ReviewAppsListViewModel {
            ReviewAppsListViewModel(websiteDataStore: .nonPersistent(),
                                    specialLinkHandler: specialLinkHandler,
                                    trustZoneGate: trustZoneGate,
                                    notificationManager: notificationManager,
                                    analyticsTracker: analyticsTracker)
        }

    #endif
}
