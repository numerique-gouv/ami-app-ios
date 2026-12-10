# TrustZone

Classifies a URL as belonging to the app's trust zone: the URL host is whole-matched
against a catalog of regular expressions fetched from the backend. The feature only
answers "is it trusted?" — every navigation policy and the "leaving the trust zone"
dialog are host responsibilities.

## How it works

1. The host (a navigation handler) calls `isTrusted(for:)` on `any TrustZoneGate`,
   the single entry point held by `TrustZoneFeature`.
2. `CheckTrustZoneUseCase` forwards the check to the `TrustZoneRepository`.
3. `CachingExpiringTrustZoneRepository` (actor) is self-loading: when its cache is
   empty or expired it fetches the catalog through `HTTPTrustZoneDataSource` (a JSON
   `GET` on the injected `URLSession`) and caches it for the TTL; concurrent checks
   coalesce into the single in-flight fetch.
4. The check whole-matches the host against the compiled patterns (`SendableRegex`
   wrapping `Regex<Substring>`).
5. On fetch failure, or when no valid pattern remains, the check degrades to the
   fallback catalog (`Secrets.trustZoneFallback`, `*.gouv.fr`) without caching it —
   the next check retries the fetch.

## Layers

- **Domain** — `TrustZoneRepository` (protocol), `CheckTrustZoneUseCase`.
- **Data** — `CachingExpiringTrustZoneRepository` (cache, TTL, coalescing, fallback),
  `TrustZoneDataSource` + `HTTPTrustZoneDataSource`, `TrustZoneDTO`, `TrustZoneError`,
  `TrustZoneDataModule`.
- **DI** — `TrustZoneFeature`: `nonisolated` façade conforming to the Core
  `TrustZoneGate` protocol; the only file that knows the whole object graph.
- **Core (shared, outside the feature)** — `TrustZoneGate` protocol, `SendableRegex`,
  `SessionManager` (session provider), `RequestPermissionPresenter` (permission UX).

## Usage
```swift
    // Composition root (DependencyContainer) — the only place naming the concrete feature:
    let trustZoneGate = TrustZoneFeature(
        repository: TrustZoneDataModule.makeRepository(
            url: Config.shared.BASE_URL.appendingPathComponent("api-utils/trusted_urls"),
            session: sessionManager.session
        )
    )

    // Host (navigation handler): the check never throws and is self-loading —
    // it may be called at any moment, even before the web app is ready.
    if await trustZoneGate.isTrusted(for: targetUrl) {
        return .externalTrustedDomain(targetUrl)   // policy decided by the host
    } else {
        return .externalUntrustedDomain(targetUrl)
    }
```

## Contract

- The feature only classifies. What trusted/untrusted *does* (open as a Service,
  external browser, ask permission) is owned by the hosts — the
  `WebViewNavigationHandler` implementations.
- The permission dialog is not part of the feature: each screen owns a
  `RequestPermissionPresenter` (Core) and installs it on its own view.
- The catalog is at most an hour old; the TTL is a feature-level policy decided in
  `TrustZoneDataModule`.
- Failure = degrade, never break: a fetch failure never propagates — the check
  returns the `*.gouv.fr`-only fallback and retries on the next call.
- The endpoint URL and the `URLSession` are host-decided (injected; the session
  comes from Core `SessionManager`).
- Patterns match the host only (no path); the apex `gouv.fr` itself is **not**
  trusted by the fallback.
