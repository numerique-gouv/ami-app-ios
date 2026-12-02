//
//  RequestPermissionDialogTests.swift
//
//  Unit tests of the async permission-request state machine:
//  continuation lifecycle, re-entrancy and double-answer guards,
//  plus view model content passthrough.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation
import SwiftUI
import Testing

@testable import AMI_Staging

@Suite("RequestPermissionPresenter — async state machine")
@MainActor
struct RequestPermissionPresenterTests {
    private let icon = Image(systemName: "exclamationmark.circle")
    private let title = "Title"
    private let message = "Message"
    private let allowButtonLabel = "Continue"
    private let declineButtonLabel = "Cancel"

    /// Launches a pending permission request, suspended until answered.
    private func request(_ presenter: RequestPermissionPresenter) -> Task<RequestedPermissionState, Never> {
        Task {
            await presenter.requestPermission(icon: icon,
                                               title: title,
                                               message: message,
                                               allowButtonLabel: allowButtonLabel,
                                               declineButtonLabel: declineButtonLabel)
        }
    }

    /// `withCheckedContinuation` sets `current` synchronously once the task
    /// starts running, so this poll ends as soon as the task is scheduled.
    private func waitUntilCurrent(_ presenter: RequestPermissionPresenter) async {
        while presenter.current == nil {
            await Task.yield()
        }
    }

    @Test func authorizedAnswerResumesWithAuthorized() async {
        let presenter = RequestPermissionPresenter()
        let resultTask = request(presenter)

        await waitUntilCurrent(presenter)
        presenter.current?.answer(.authorized)

        #expect(await resultTask.value == .authorized)
        #expect(presenter.current == nil) // `defer` cleanup ran
    }

    @Test func declinedAnswerResumesWithDenied() async {
        let presenter = RequestPermissionPresenter()
        let resultTask = request(presenter)

        await waitUntilCurrent(presenter)
        presenter.current?.answer(.denied)

        #expect(await resultTask.value == .denied)
        #expect(presenter.current == nil)
    }

    /// Contract shared with `RequestPermissionViewModifier`: the backdrop tap
    /// routes through `presenter.current?.answer(.denied)`.
    @Test func backdropTapContractResumesWithDenied() async {
        let presenter = RequestPermissionPresenter()
        let resultTask = request(presenter)

        await waitUntilCurrent(presenter)
        presenter.current?.answer(.denied) // exactly what the binding set(false) does

        #expect(await resultTask.value == .denied)
        #expect(presenter.current == nil)
    }

    @Test func secondRequestWhileOneIsPendingIsDenied() async {
        let presenter = RequestPermissionPresenter()
        let firstTask = request(presenter)

        await waitUntilCurrent(presenter)
        let firstViewModel = presenter.current!

        // Direct call while the first request is still pending.
        let secondResult = await presenter.requestPermission(icon: icon,
                                                             title: title,
                                                             message: message,
                                                             allowButtonLabel: allowButtonLabel,
                                                             declineButtonLabel: declineButtonLabel)

        #expect(secondResult == .denied)
        #expect(presenter.current === firstViewModel) // not overwritten

        presenter.current?.answer(.authorized)
        #expect(await firstTask.value == .authorized) // first request unaffected
        #expect(presenter.current == nil)
    }

    @Test func secondAnswerOnSameViewModelIsIgnored() async {
        let presenter = RequestPermissionPresenter()
        let firstTask = request(presenter)

        await waitUntilCurrent(presenter)
        let viewModel = presenter.current!

        viewModel.answer(.authorized)
        viewModel.answer(.denied) // must be no-op — a double continuation resume
                                  // would crash the test process here

        #expect(await firstTask.value == .authorized)
        #expect(presenter.current == nil)
    }

    @Test func newRequestAfterCompletionGetsFreshViewModel() async {
        let presenter = RequestPermissionPresenter()

        let firstTask = request(presenter)
        await waitUntilCurrent(presenter)
        let firstId = presenter.current!.id
        presenter.current?.answer(.denied)
        #expect(await firstTask.value == .denied)

        let secondTask = request(presenter)
        await waitUntilCurrent(presenter)
        #expect(presenter.current!.id != firstId) // no stale `answered` state carried over

        presenter.current?.answer(.authorized)
        #expect(await secondTask.value == .authorized)
    }
}

@Suite("RequestPermissionViewModel — answer guard & content")
@MainActor
struct RequestPermissionViewModelTests {
    private func makeViewModel(handler: @escaping RequestPermissionViewModel.PermissionGrantedHandler)
        -> RequestPermissionViewModel {
        RequestPermissionViewModel(icon: Image(systemName: "exclamationmark.circle"),
                                   title: "Title",
                                   message: "Message",
                                   allowButtonLabel: "Continue",
                                   declineButtonLabel: "Cancel",
                                   permissionGrantedHandler: handler)
    }

    @Test func answerCallsHandlerExactlyOnce() {
        var callCount = 0
        var received: RequestedPermissionState?
        let viewModel = makeViewModel { state in
            callCount += 1
            received = state
        }

        #expect(viewModel.answered == false)
        viewModel.answer(.authorized)
        #expect(callCount == 1)
        #expect(received == .authorized)
        #expect(viewModel.answered == true)

        viewModel.answer(.denied)
        #expect(callCount == 1) // guard held
        #expect(received == .authorized) // first answer wins
    }

    @Test func initStoresProvidedContent() {
        let viewModel = makeViewModel { _ in }

        #expect(viewModel.title == "Title")
        #expect(viewModel.message == "Message")
        #expect(viewModel.allowButtonLabel == "Continue")
        #expect(viewModel.declineButtonLabel == "Cancel")
    }
}

// swiftformat:enable all
// swiftlint:enable all
