# PrintUI

A lightweight, extensible logging library for Swift. Route logs to multiple destinations (console, remote services, analytics …) through a simple provider-based architecture.

## Requirements

- iOS 18+
- Swift 6.0
- Xcode 26+

## Installation

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/yannbonafons/PrintUI", from: "1.0.0")
]
```

## Quick Start

```swift
import PrintUI

// Log at different levels
logDebug("User tapped refresh")
logInfo("Sync completed", metadata: ["count": "42"])
logError("Network request failed", metadata: ["statusCode": "500"])
```

### Logging an Error

`logError` accepts the underlying `Error`. It is forwarded to providers through `LogEvent.error` (it is **not** added to `metadata`).

```swift
do {
    try await sync()
} catch {
    logError("Sync failed", error: error)
}
```

### Custom Subsystem & Category

```swift
logInfo("Payment processed",
        subsystem: "Checkout",
        category: "Payments")
```

### Metadata & Source Location

Each `LogEvent` exposes `file`, `line` and `function` as dedicated properties, separate from the user-provided `metadata`. Use `mergedMetadata` to get everything in a single dictionary (user keys override `file`, `line` and `function`).

```swift
func log(_ event: LogEvent) {
    print(event.file, event.line, event.function)
    print(event.mergedMetadata[.file] ?? "")   // also .line, .function
}
```

### Disable Noisy Sources

```swift
LoggerManager.instance.disableCategories(["Analytics"])
LoggerManager.instance.disableSubsystems(["Networking"])
```

### Custom Log Provider

Conform to `LogProvider` to send logs anywhere. `ConsoleLogger` is always kept in the list.

```swift
struct CrashlyticsLogger: LogProvider {
    func log(_ event: LogEvent) {
        // Providers receive every level: filter here if needed.
        guard event.level == .error else { return }
        // forward event.message / event.error to Crashlytics
    }
}

LoggerManager.instance.setProviders(providers: [CrashlyticsLogger()])
```

`LogProvider` also has an optional `isProviderReady` (default `true`); a provider returning `false` is skipped.

> `log(_:)` is called synchronously on the logging thread, outside of the manager's lock. It can be invoked concurrently, so keep it fast and thread-safe.

### Migrating from 2.x

- `LogProvider.enabledLevels` and `ConsoleLogger(enabledLevels:)` were removed. The manager no longer filters by level: do it inside your provider's `log(_:)`.
- `logError` and `LogEvent.init` gained an optional `error` parameter.
- The `String.error` metadata key was removed: use `LogEvent.error` instead.

## Architecture

```
LoggerManager          ← singleton that dispatches events (no level filtering)
 ├─ LogProvider        ← protocol (console, remote, …)
 ├─ LogEvent          ← value type carrying level, message, file/line/function, metadata, error
 └─ LogLevel          ← .debug / .info / .error
```

## Example App

Launch the Example app located in `Example/` for a live demo of all log levels and custom providers.

## License

MIT — see [LICENSE](LICENSE).
