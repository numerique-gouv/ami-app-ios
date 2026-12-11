//
//  ServiceViewModelTests.swift
//
//  Tests the untracked-procedure banner state machine on
//  `ServiceViewModel`: initial state, check results, failure
//  degradation, and the close action.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation
import Testing
import WebKit

@testable import AMI_Staging

/// Deterministic error for the failing-check case.
private struct TestError: Error {
    let message: String
}

@Suite("ServiceViewModel — untracked banner")
@MainActor
struct ServiceViewModelUntrackedBannerTests {
    private let rootUrl = URL(string: "https://service.example.fr/page")!

    private func makeViewModel(
        repository: any Sendable & UntrackedProcedureRepository
    ) -> ServiceViewModel {
        ServiceViewModel(
            rootUrl: rootUrl,
            websiteDataStore: .nonPersistent(),
            specialLinkHandler: SpecialLinkHandler(),
            untrackedProcedureFeature: UntrackedProcedureFeature(repository: repository),
            backToAmiViewAction: nil
        )
    }

    /// The init fires the check as an unstructured `Task` with no handle,
    /// so "wait until the banner appears" is a bounded poll.
    private func eventually(
        _ timeout: Duration = .seconds(2),
        _ condition: @MainActor () -> Bool
    ) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while clock.now < deadline {
            if condition() { return true }
            await Task.yield()
        }
        return condition()
    }

    @Test func bannerIsHiddenBeforeCheckCompletes() {
        // The init's check `Task` is queued on the MainActor and cannot
        // run before this test suspends, so the initial state is
        // deterministic.
        let viewModel = makeViewModel(
            repository: DelayedValueUntrackedProcedureRepository(
                delay: .milliseconds(200), value: true
            )
        )

        #expect(viewModel.isUntrackedBannerVisible == false)
    }

    @Test func untrackedResultShowsBanner() async {
        let viewModel = makeViewModel(
            repository: DelayedValueUntrackedProcedureRepository(
                delay: .milliseconds(100), value: true
            )
        )

        #expect(await eventually { viewModel.isUntrackedBannerVisible })
    }

    @Test func cleanResultKeepsBannerHidden() async throws {
        let viewModel = makeViewModel(
            repository: DelayedValueUntrackedProcedureRepository(
                delay: .milliseconds(50), value: false
            )
        )

        // Sleep well past the check delay: a `false` result must leave
        // the banner hidden (and prove the check actually completed).
        try await Task.sleep(for: .milliseconds(300))

        #expect(viewModel.isUntrackedBannerVisible == false)
    }

    @Test func failedCheckKeepsBannerHidden() async throws {
        // Silent degradation: a failed check must not show the banner.
        let viewModel = makeViewModel(
            repository: CachingUntrackedProcedureRepository(
                dataSource: ClosureUntrackedProcedureDataSource(
                    catalogProvider: { () async throws(UntrackedProcedureError) -> UntrackedProcedureDTO in
                        throw .unableToFetch(TestError(message: "network down"))
                    }
                )
            )
        )

        try await Task.sleep(for: .milliseconds(300))

        #expect(viewModel.isUntrackedBannerVisible == false)
    }

    @Test func closingBannerHidesIt() async throws {
        let viewModel = makeViewModel(
            repository: DelayedValueUntrackedProcedureRepository(
                delay: .milliseconds(100), value: true
            )
        )

        #expect(await eventually { viewModel.isUntrackedBannerVisible })

        viewModel.closeUntrackedBanner()

        #expect(viewModel.isUntrackedBannerVisible == false)
    }

    @Test func closingBeforeCheckCompletesKeepsItHidden() async throws {
        let viewModel = makeViewModel(
            repository: DelayedValueUntrackedProcedureRepository(
                delay: .milliseconds(150), value: true
            )
        )

        viewModel.closeUntrackedBanner()

        // Even once the check reports `true`, a user-closed banner
        // stays hidden.
        try await Task.sleep(for: .milliseconds(400))

        #expect(viewModel.isUntrackedBannerVisible == false)
    }
}

// swiftformat:enable all
// swiftlint:enable all
