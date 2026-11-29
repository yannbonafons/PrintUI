# PrintUI

Lightweight, provider-based logging library for Swift.

## Project structure

```
Sources/PrintUI/
  Events/                   # LogEvent, LogLevel, LogMetadata
  Providers/                # LogProvider protocol + built-in ConsoleLogger
  LoggerManager.swift       # Singleton dispatcher + public free functions
Tests/PrintUITests/         # Unit tests (Swift Testing)
Example/PrintUIApp/         # Demo app (Xcode project via project.yml)
```

## Stack

- Swift 6, strict concurrency (`actor`, `Sendable`)
- SPM (swift-tools-version: 6.2)
- Minimum deployment: iOS 18
- Testing framework: Swift Testing (`import Testing`)
- Approachable concurrency: YES
- Default actor isolation: MainActor
- Strict concurrency checking: Complete
- SwiftLint via SPM build tool plugin

## Architecture

- **LoggerManager** – `public` singleton (`LoggerManager.instance`) that holds an array of `LogProvider`s and dispatches `LogEvent`s to every ready provider (skipping disabled categories/subsystems). It does **not** filter by level.
- **LogEvent** – `public` value type carrying `level`, `message`, `subsystem`, `category`, `file`, `line`, `function`, user `metadata` and an optional `error` (set via `logError(_:error:)`, never copied into `metadata`). `file`/`line`/`function` are first-class properties (not stored in `metadata`); `mergedMetadata` merges them with `metadata` (user keys win). Metadata keys (`.file`, `.line`, `.function`) are `public` static members of `String` in `LogMetadata.swift`.
- **LogProvider** – `public` protocol. Receives every event via `log(_:)` and filters on `event.level` itself if needed. `isProviderReady` (default `true`) lets the manager skip it. `log(_:)` is called outside the manager lock (the manager snapshots its state first), so it can run concurrently and may safely log itself: keep providers thread-safe.
- **ConsoleLogger** – Default built-in provider wrapping `os.Logger` with a per-subsystem/category cache.
- **Public API** – Free functions `logDebug`, `logInfo`, `logError` delegating to `LoggerManager.instance`. Providers and filters are configured through `LoggerManager.instance` (`setProviders(providers:)`, `disableCategories`, `disableSubsystems`, `disableDefaultCategory`, `disableDefaultSubsystem`).

### Access Control Convention

- `public` only on types/members that the consumer module needs

## Code Style

- **4-space indentation**
- **PascalCase** for types, **camelCase** for properties/methods
- **@Observable** classes (only use Combine when @Observable is not enough)
- **Swift concurrency** (async/await) over Combine
- **Swift Testing** for unit tests (not XCTest)
- No force unwrapping
- Prefer `let` over `var`
- `public` only where necessary for cross-module access
- ViewModifiers exposed via View extensions (ViewModifier is private)
- MARK: comments to organize file sections
- Doc comments (`///`) on public API
