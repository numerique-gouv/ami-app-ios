# RequestPermissionDialog

A generic, async "ask the user" mechanism: it presents a confirm/decline dialog
and suspends the caller until the user answers with a `RequestedPermissionState`.
It is domain-agnostic — content (icon, title, message, button labels) is fully
injected by the caller.

## How it works

1. `RequestPermissionPresenter.requestPermission(…)` stores a
   `RequestPermissionViewModel` in `current` and suspends on a continuation.
2. `RequestPermissionViewModifier` binds `customDialog` to `presenter.current`:
   a non-nil `current` presents the `RequestPermissionDialog`.
3. The dialog's buttons — or a backdrop tap — call `viewModel.answer(…)`,
   which resumes the continuation and clears `current`.

## Types

- **`RequestPermissionPresenter`** (`@MainActor @Observable`) — owns the pending
  request; the only async entry point.
- **`RequestPermissionViewModel`** — the dialog's content and the idempotent
  `answer(_:)` that forwards the user's decision.
- **`RequestPermissionViewModifier`** (+ `requestPermissionDialog(presenter:)`)
  — installs the dialog on a view subtree.
- **`RequestPermissionDialog`** — the view itself; only knows its view model.

## Usage
```swift
    // Host view model:
    let requestPermissionPresenter = RequestPermissionPresenter()

    func authorizeLeavingTrustZone() async -> RequestedPermissionState {
        await requestPermissionPresenter.requestPermission(
            icon: Asset.Images.exitTrustZoneIcon.swiftUIImage,
            title: AMIL10n.exitTrustZoneDialogTitle,
            message: AMIL10n.exitTrustZoneDialogMessage,
            allowButtonLabel: AMIL10n.commonContinue,
            declineButtonLabel: AMIL10n.commonCancel
        )
    }

    // Host view — install once per navigation subtree, high enough to cover
    // the screens that may ask:
    content
        .requestPermissionDialog(presenter: viewModel.requestPermissionPresenter)
```

## Contract

- One presenter per screen subtree: **only one request can be pending** — a
  second `requestPermission` call while one is pending returns `.denied`
  immediately (the caller never hangs).
- `answer(_:)` is idempotent: the continuation is resumed at most once, whatever
  the order of button taps and backdrop dismissal.
- Dismissing by backdrop tap counts as `.denied`.
- The presenter is owned by the host view model, never by this folder; the dialog
  is installed where the host decides.
- `RequestedPermissionState` lives in `Core/Domain/Entities`.
