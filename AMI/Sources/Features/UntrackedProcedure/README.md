# UntrackedProcedure Feature

Determines whether a service URL belongs to the "services without follow-up" catalog ("untracked procedures"), so the Service page can show its banner. Headless: the banner state lives in `ServiceViewModel`, not in the feature.

## How it works

1. `ServiceViewModel.init` fires `isUntracked(for: rootUrl)` in an unstructured `Task` — the page never waits for the answer, and the banner stays hidden while the catalog is fetched; it appears only once the check reports `true`.
2. `CheckUntrackedProcedureUseCase` forwards to `CachingUntrackedProcedureRepository`, which fetches the catalog at most once (concurrent callers share the in-flight load; empty catalog is a valid value; a failed load is not cached — the next call retries), then answers membership by **exact `URL` equality**.
3. `HTTPUntrackedProcedureDataSource` GETs `api-utils/service-urls-without-followup` and maps every failure to `UntrackedProcedureError` (`.unableToFetch` / `.invalidPayload`).
4. On error the feature throws; the host degrades — see Contract.

## Layers

- `Domain/` — `UntrackedProcedure` (typealias `URL`), the `UntrackedProcedureRepository` read port, and `CheckUntrackedProcedureUseCase` (the check).
- `Data/` — `UntrackedProcedureDTO` (endpoint payload), `UntrackedProcedureDataSource` protocol + `HTTPUntrackedProcedureDataSource` (session injected), `CachingUntrackedProcedureRepository` (fetch-once, dedup, lookup), `DelayedValueUntrackedProcedureRepository` (stub for previews and tests), `UntrackedProcedureError`.
- `DI/` — `UntrackedProcedureFeature`, the single entry point: assembles the use case around the host-supplied repository.
- `Presentation/` — none: the feature is headless; the banner display is owned by the host (`ServiceViewModel` + `UntrackedProcedureBannerView`).

## Usage

```swift
// DependencyContainer — built once, shared:
private static let untrackedProcedureFeature = UntrackedProcedureFeature(
    repository: CachingUntrackedProcedureRepository(dataSource: HTTPUntrackedProcedureDataSource(url: Config.shared.BASE_URL.appendingPathComponent("api-utils/service-urls-without-followup"),
                                                                                                 session: URLSession.shared)))

// ServiceViewModel.asyncCheckUntrackedProcedureStatus — the only call site:
do {
    let isUntracked = try await untrackedProcedureFeature.isUntracked(for: url)
    isUntrackedProcedure = isUntracked
} catch {
    // Unable to check untracked procedure status.
    // Return without touching default status (`false`).
    // No banner will be displayed.
    AppLog.viewModel.error("\(AppLog.logHeader(self)) Untracked check failed for \(url): \(error)")
}
```

## Contract

- Built once in `DependencyContainer` and injected into the view models that host Service pages; the host retains it.
- Banner state is the **host's**: `ServiceViewModel.isUntrackedBannerVisible` = check was `true` and the user has not called `closeUntrackedBanner()`; once closed, it stays closed.
- Any `UntrackedProcedureError` is caught by the host, which keeps the default "not untracked" state (no banner) and logs — a failed check never blocks or marks the page.
- Matching is exact `URL` equality — no suffix, query, or prefix variants match (accepted limitation).
- The catalog is fetched at most once per feature instance — no refresh during the app session (accepted limitation).
- Previews and tests substitute the repository (`DelayedValueUntrackedProcedureRepository`, closure data source).
