import Testing
@testable import PrintUI

// MARK: - Spy Provider

/// Captures events. When `acceptedLevels` is set, the spy filters by itself,
/// as a real provider would now that the manager no longer filters on level.
final class SpyLogProvider: LogProvider, @unchecked Sendable {
    let isProviderReady: Bool
    private(set) var capturedEvents: [LogEvent] = []
    private let acceptedLevels: Set<LogLevel>

    init(isProviderReady: Bool = true, acceptedLevels: Set<LogLevel> = Set(LogLevel.allCases)) {
        self.isProviderReady = isProviderReady
        self.acceptedLevels = acceptedLevels
    }

    func log(_ event: LogEvent) {
        guard acceptedLevels.contains(event.level) else { return }
        capturedEvents.append(event)
    }
}

private struct TestError: Error, Equatable {
    let code: Int
}

// MARK: - LogLevel Tests

@Suite("LogLevel")
struct LogLevelTests {
    @Test("Comparable ordering: debug < info < error")
    func ordering() {
        #expect(LogLevel.debug < .info)
        #expect(LogLevel.info < .error)
        #expect(LogLevel.debug < .error)
        #expect(!(LogLevel.error < .debug))
    }

    @Test("Prefix strings")
    func prefixes() {
        #expect(LogLevel.debug.prefix == "[DEBUG]")
        #expect(LogLevel.info.prefix == "[INFO]")
        #expect(LogLevel.error.prefix == "[ERROR]")
    }

    @Test("CaseIterable contains all cases")
    func allCases() {
        #expect(LogLevel.allCases.count == 3)
        #expect(LogLevel.allCases.contains(.debug))
        #expect(LogLevel.allCases.contains(.info))
        #expect(LogLevel.allCases.contains(.error))
    }
}

// MARK: - LogEvent Tests

@Suite("LogEvent")
struct LogEventTests {
    @Test("Stores all properties")
    func properties() {
        let event = LogEvent(
            level: .info,
            message: "hello",
            subsystem: "Sub",
            category: "Cat",
            file: "File.swift",
            line: 42,
            function: "testFunction()",
            metadata: ["key": "value"]
        )

        #expect(event.level == .info)
        #expect(event.message == "hello")
        #expect(event.subsystem.identifier == "Sub")
        #expect(event.category.identifier == "Cat")
        #expect(event.file == "File.swift")
        #expect(event.line == 42)
        #expect(event.function == "testFunction()")
        #expect(event.metadata["key"] == "value")
    }

    @Test("Error is nil by default and stored when provided")
    func errorProperty() {
        let without = LogEvent(level: .error, message: "m", subsystem: "s", category: "c",
                               file: "F.swift", line: 1, function: "f()")
        let with = LogEvent(level: .error, message: "m", subsystem: "s", category: "c",
                            file: "F.swift", line: 1, function: "f()", error: TestError(code: 7))

        #expect(without.error == nil)
        #expect(with.error as? TestError == TestError(code: 7))
        #expect(with.metadata.isEmpty)
        #expect(with.mergedMetadata["error"] == nil)
    }

    @Test("Default metadata is empty")
    func defaultMetadata() {
        let event = LogEvent(level: .debug, message: "msg", subsystem: "s", category: "c",
                             file: "F.swift", line: 1, function: "f()")
        #expect(event.metadata.isEmpty)
    }

    @Test("mergedMetadata includes file, line and function")
    func mergedMetadataDefaults() {
        let event = LogEvent(level: .info, message: "msg", subsystem: "s", category: "c",
                             file: "F.swift", line: 7, function: "f()", metadata: ["userId": "123"])
        let merged = event.mergedMetadata

        #expect(merged[.file] == "F.swift")
        #expect(merged[.line] == "7")
        #expect(merged[.function] == "f()")
        #expect(merged["userId"] == "123")
    }

    @Test("User metadata overrides file, line and function in mergedMetadata")
    func mergedMetadataOverride() {
        let event = LogEvent(level: .info, message: "msg", subsystem: "s", category: "c",
                             file: "F.swift", line: 7, function: "f()", metadata: [.file: "Custom.swift"])

        #expect(event.mergedMetadata[.file] == "Custom.swift")
        #expect(event.metadata[.file] == "Custom.swift")
        #expect(event.file == "F.swift")
    }
}

// MARK: - LoggerManager Tests

@Suite("LoggerManager")
struct LoggerManagerTests {

    // MARK: Basic dispatch

    @Test("Dispatches event to registered provider")
    func basicDispatch() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])

        logInfo("test message")

        #expect(spy.capturedEvents.count == 1)
        #expect(spy.capturedEvents.first?.message == "test message")
        #expect(spy.capturedEvents.first?.level == .info)
    }

    @Test("Dispatches to multiple providers")
    func multipleProviders() {
        let spy1 = SpyLogProvider()
        let spy2 = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy1, spy2])

        logDebug("multi")

        #expect(spy1.capturedEvents.count == 1)
        #expect(spy2.capturedEvents.count == 1)
    }

    // MARK: Level filtering

    @Test("Manager dispatches every level; filtering is up to the provider")
    func managerDoesNotFilterLevels() {
        let all = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [all])

        logDebug("d")
        logInfo("i")
        logError("e")

        #expect(all.capturedEvents.map(\.level) == [.debug, .info, .error])
    }

    @Test("Provider can filter levels itself")
    func levelFiltering() {
        let errorOnly = SpyLogProvider(acceptedLevels: [.error])
        LoggerManager.instance.setProviders(providers: [errorOnly])

        logDebug("ignored")
        logInfo("ignored")
        logError("captured")

        #expect(errorOnly.capturedEvents.count == 1)
        #expect(errorOnly.capturedEvents.first?.level == .error)
    }

    // MARK: Re-entrancy

    @Test("A provider can log from log(_:) without deadlocking")
    func reentrantLogging() {
        final class ReentrantProvider: LogProvider, @unchecked Sendable {
            func log(_ event: LogEvent) {
                if event.message == "outer" { logInfo("inner") }
            }
        }
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [ReentrantProvider(), spy])

        logInfo("outer")

        #expect(spy.capturedEvents.map(\.message).contains("inner"))
        LoggerManager.instance.reset()
    }

    // MARK: Provider readiness

    @Test("Skips provider when isProviderReady is false")
    func providerNotReady() {
        let notReady = SpyLogProvider(isProviderReady: false)
        LoggerManager.instance.setProviders(providers: [notReady])

        logInfo("should be skipped")

        #expect(notReady.capturedEvents.isEmpty)
    }

    // MARK: Metadata

    @Test("Event carries file, line and function outside of metadata")
    func sourceLocation() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])

        logInfo("meta test")

        let event = spy.capturedEvents.first
        #expect(event?.file.isEmpty == false)
        #expect((event?.line ?? 0) > 0)
        #expect(event?.function.isEmpty == false)
        #expect(event?.metadata.isEmpty == true)
    }

    @Test("mergedMetadata combines user metadata with file, line and function")
    func customMetadata() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])

        logInfo("meta", metadata: ["userId": "123"])

        let event = spy.capturedEvents.first
        #expect(event?.metadata["userId"] == "123")
        #expect(event?.mergedMetadata["userId"] == "123")
        #expect(event?.mergedMetadata[.file] != nil)
        #expect(event?.mergedMetadata[.line] != nil)
        #expect(event?.mergedMetadata[.function] != nil)
    }

    // MARK: Subsystem & category

    @Test("Uses default subsystem and category")
    func defaults() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])

        logInfo("defaults")

        let event = spy.capturedEvents.first
        #expect(event?.category.identifier == LoggerManager.instance.getDefaultCategory().identifier)
    }

    @Test("Custom subsystem and category are forwarded")
    func customSubsystemCategory() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])

        logInfo("custom", subsystem: "MySub", category: "MyCat")

        let event = spy.capturedEvents.first
        #expect(event?.subsystem.identifier == "MySub")
        #expect(event?.category.identifier == "MyCat")
    }

    // MARK: Disable categories / subsystems

    @Test("Disabled categories are filtered out")
    func disableCategories() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])
        LoggerManager.instance.disableCategories(["Analytics"])
        
        logInfo("visible", category: "General")
        logInfo("hidden", category: "Analytics")

        #expect(spy.capturedEvents.count == 1)
        #expect(spy.capturedEvents.first?.message == "visible")
    }

    @Test("Disabled subsystems are filtered out")
    func disableSubsystem() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])
        LoggerManager.instance.disableSubsystems(["Networking"])
        
        logInfo("visible", subsystem: "UI")
        logInfo("hidden", subsystem: "Networking")

        #expect(spy.capturedEvents.count == 1)
        #expect(spy.capturedEvents.first?.message == "visible")
    }

    // MARK: setProviders / resetProviders

    @Test("setProviders replaces existing providers")
    func setProviders() {
        let spy1 = SpyLogProvider()
        let spy2 = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy1])
        LoggerManager.instance.setProviders(providers: [spy2])
        
        logInfo("only spy2")

        #expect(spy1.capturedEvents.isEmpty)
        #expect(spy2.capturedEvents.count == 1)
    }

    @Test("resetProviders restores default ConsoleLogger")
    func resetProviders() {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])

        LoggerManager.instance.reset()
        logInfo("after reset")

        // Spy should no longer receive events after reset
        #expect(spy.capturedEvents.isEmpty)
    }
}

// MARK: - Public API (free functions) Tests

@Suite("Public API free functions")
struct PublicAPITests {
    private func configuredManager() -> SpyLogProvider {
        let spy = SpyLogProvider()
        LoggerManager.instance.setProviders(providers: [spy])
        return spy
    }

    @Test("logDebug dispatches .debug event")
    func logDebugFunction() {
        let spy = configuredManager()
        logDebug("debug msg")
        #expect(spy.capturedEvents.last?.level == .debug)
        #expect(spy.capturedEvents.last?.message == "debug msg")
        LoggerManager.instance.reset()
    }

    @Test("logInfo dispatches .info event")
    func logInfoFunction() {
        let spy = configuredManager()
        logInfo("info msg")
        #expect(spy.capturedEvents.last?.level == .info)
        #expect(spy.capturedEvents.last?.message == "info msg")
        LoggerManager.instance.reset()
    }

    @Test("logError dispatches .error event")
    func logErrorFunction() {
        let spy = configuredManager()
        logError("error msg")
        #expect(spy.capturedEvents.last?.level == .error)
        #expect(spy.capturedEvents.last?.message == "error msg")
        LoggerManager.instance.reset()
    }

    @Test("logError forwards the error to providers")
    func logErrorWithError() {
        let spy = configuredManager()
        logError("failed", error: TestError(code: 42))
        #expect(spy.capturedEvents.last?.error as? TestError == TestError(code: 42))
        LoggerManager.instance.reset()
    }

    @Test("logError without error leaves event.error nil")
    func logErrorWithoutError() {
        let spy = configuredManager()
        logError("failed")
        #expect(spy.capturedEvents.last?.error == nil)
        LoggerManager.instance.reset()
    }

    @Test("logDebug and logInfo never carry an error")
    func nonErrorLevelsHaveNoError() {
        let spy = configuredManager()
        logDebug("d")
        logInfo("i")
        #expect(spy.capturedEvents.allSatisfy { $0.error == nil })
        LoggerManager.instance.reset()
    }

    @Test("disableCategories filters via singleton")
    func disableCategoriesFunction() {
        let spy = configuredManager()
        LoggerManager.instance.disableCategories(["Noisy"])
        logInfo("visible", category: "General")
        logInfo("hidden", category: "Noisy")
        #expect(spy.capturedEvents.count == 1)
        LoggerManager.instance.reset()
    }

    @Test("disableSubsystem filters via singleton")
    func disableSubsystemFunction() {
        let spy = configuredManager()
        LoggerManager.instance.disableSubsystems(["Net"])
        logInfo("visible", subsystem: "UI")
        logInfo("hidden", subsystem: "Net")
        #expect(spy.capturedEvents.count == 1)
        LoggerManager.instance.reset()
    }
}

// MARK: - ConsoleLogger Unit Tests

@Suite("ConsoleLogger")
struct ConsoleLoggerTests {
    @Test("isProviderReady is true by default")
    func readyByDefault() {
        let logger = ConsoleLogger()
        #expect(logger.isProviderReady)
    }

    private func event(error: (any Error)? = nil, metadata: LogMetadata = [:]) -> LogEvent {
        LogEvent(level: .error, message: "boom", subsystem: "s", category: "c",
                 file: "F.swift", line: 1, function: "f()", metadata: metadata, error: error)
    }

    @Test("Payload without error has no Error section")
    func payloadWithoutError() {
        let payload = ConsoleLogger().formattedPayload(for: event())
        #expect(payload.hasPrefix("[ERROR] - boom"))
        #expect(!payload.contains("- Error:"))
    }

    @Test("Payload prints the error details before the metadata")
    func payloadWithError() {
        let payload = ConsoleLogger().formattedPayload(for: event(error: TestError(code: 42), metadata: ["k": "v"]))
        #expect(payload.contains("- Error:"))
        #expect(payload.contains("TestError"))
        #expect(payload.contains("42"))
        let errorIndex = payload.range(of: "- Error:")?.lowerBound
        let metadataIndex = payload.range(of: "- Metadata:")?.lowerBound
        #expect(errorIndex != nil && metadataIndex != nil && errorIndex! < metadataIndex!)
    }
}
