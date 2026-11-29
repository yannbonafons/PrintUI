//
//  LogProvider.swift
//  PrintUI
//
//  Created by Yann Bonafons on 01/04/2026.
//

/// A destination for log events (console, crash reporter, remote service, …).
///
/// `LoggerManager` sends every event to every ready provider: a provider that only
/// cares about some levels must filter on `LogEvent.level` inside `log(_:)`.
nonisolated public protocol LogProvider: Sendable {
    /// When `false`, the provider is skipped. Defaults to `true`.
    var isProviderReady: Bool { get }

    /// Called synchronously on the calling thread, outside of the manager lock, so it may be invoked concurrently: keep it fast and thread-safe.
    func log(_ event: LogEvent)
}

nonisolated public extension LogProvider {
    var isProviderReady: Bool {
        true
    }
}
