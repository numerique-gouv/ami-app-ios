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
    private static let notificationManager = NotificationManager(eventPublisher: notificationEventObserverFeature.publisher)
    /// This common website DataStore will be injected in root views to be shared with all child webviews.
    private static let commonWebsiteDataStore: WKWebsiteDataStore = .default()
    private static let untrackedProcedureFeature = UntrackedProcedureFeature(
        repository: CachingUntrackedProcedureRepository(dataSource: HTTPUntrackedProcedureDataSource(url: Config.shared.BASE_URL.appendingPathComponent("api-utils/service-urls-without-followup"),
                                                                                                     session: URLSession.shared)))

    static func makeNotificationManager() -> NotificationManager {
        notificationManager
    }

    #if IS_AMI_PRODUCTION || IS_AMI_PREPRODUCTION

        static func makeRootViewModel() -> RootViewModel<HomeViewModel> {
            let homeViewModel = HomeViewModel(rootUrl: Config.shared.BASE_URL,
                                              websiteDataStore: commonWebsiteDataStore,
                                              specialLinkHandler: specialLinkHandler,
                                              untrackedProcedureFeature: untrackedProcedureFeature,
                                              notificationManager: notificationManager)
            return RootViewModel(viewModel: homeViewModel,
                                 eventsSource: notificationEventObserverFeature.makeEventsSource())
        }

    #elseif IS_AMI_STAGING

        static func makeRootViewModel() -> RootViewModel<ReviewAppsListViewModel> {
            let reviewAppsListViewModel = ReviewAppsListViewModel(websiteDataStore: commonWebsiteDataStore,
                                                                  specialLinkHandler: specialLinkHandler,
                                                                  untrackedProcedureFeature: untrackedProcedureFeature,
                                                                  notificationManager: notificationManager)
            return RootViewModel(viewModel: reviewAppsListViewModel,
                                 eventsSource: notificationEventObserverFeature.makeEventsSource())
        }

        static func makePreviewReviewAppsListViewModel() -> ReviewAppsListViewModel {
            ReviewAppsListViewModel(websiteDataStore: .nonPersistent(),
                                    specialLinkHandler: specialLinkHandler,
                                    untrackedProcedureFeature: untrackedProcedureFeature,
                                    notificationManager: notificationManager)
        }

    #endif
}

extension DependencyContainer {
    #if DEBUG
        /// ViewModel used by `SwiftUIWebView` preview in Xcode.
        static func makeSimulatorPreviewSwiftUIWebViewModel() -> SwiftUIWebView.ViewModel {
            let rootUrl = URL(string: "https://numerique.gouv.fr")!
            let model = SwiftUIWebView.ViewModel(rootUrl: rootUrl,
                                                 websiteDataStore: .nonPersistent(),
                                                 navigationHandler: DefaultWebViewNavigationHandler(rootUrl: rootUrl, specialLinkHandler: specialLinkHandler),
                                                 navigationState: DefaultWebViewNavigationState(),
                                                 initialUserScripts: HomeUserScripts())

            model.acceptSelfSignedCertificate = true

            return model
        }

        static func makePreviewHomeViewModel() -> HomeViewModel {
            HomeViewModel(rootUrl: URL(string: "https://www.numerique.gouv.fr")!,
                          websiteDataStore: .nonPersistent(),
                          specialLinkHandler: specialLinkHandler,
                          untrackedProcedureFeature: untrackedProcedureFeature,
                          notificationManager: notificationManager)
        }

        static func makePreviewServiceViewModel() -> ServiceViewModel {
            ServiceViewModel(rootUrl: URL(string: "https://numerique.gouv.fr")!,
                             websiteDataStore: .nonPersistent(),
                             specialLinkHandler: specialLinkHandler,
                             // Use a fake repository that awaits 2 seconds before always returning `true`.
                             untrackedProcedureFeature: UntrackedProcedureFeature(repository: DelayedValueUntrackedProcedureRepository(delay: .seconds(2.0), value: true))) {
                AppLog.viewModel.log("\(AppLog.logHeader()) Back to home called")
            }
        }

        static func makePreviewSettingsViewModel() -> SettingsViewModel {
            SettingsViewModel(notificationManager: notificationManager)
        }

        static func makePreviewOnboardingViewModel() -> OnboardingViewModel {
            OnboardingViewModel(notificationManager: notificationManager)
        }
    #endif
}
