//
//  ZDDayBoundary.swift
//  ZDToolBoxSwift
//
//  Detect calendar-day rollover: query helpers + process-level AsyncStream.
//

import Foundation

#if canImport(UIKit)
import UIKit
#endif

// MARK: - ZDDayBoundary

/// Helpers for detecting calendar-day rollover and observing day changes for the process lifetime.
public enum ZDDayBoundary {
    /// Returns whether `previous` and `current` fall on different calendar days.
    ///
    /// Comparison uses each date's `startOfDay` in the given calendar, so time-of-day is ignored.
    ///
    /// - Parameters:
    ///   - previous: A date from the previously observed day.
    ///   - current: The date to compare against `previous`. Defaults to `.now`.
    ///   - calendar: The calendar that defines day boundaries. Defaults to `.current`.
    /// - Returns: `true` when the two dates belong to different calendar days; otherwise `false`.
    ///
    /// ## Discussion
    /// Prefer this over comparing raw `Date` values when refreshing “today” UI after returning
    /// from the background, so same-day foregrounds do not trigger unnecessary updates.
    ///
    /// ## Example
    /// ```swift
    /// let lastDay = ZDDayBoundary.startOfDay()
    /// // ... later
    /// if ZDDayBoundary.hasCrossed(from: lastDay) {
    ///     reloadTodayContent()
    /// }
    /// ```
    public static func hasCrossed(
        from previous: Date,
        to current: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        startOfDay(for: previous, calendar: calendar) != startOfDay(for: current, calendar: calendar)
    }

    /// Returns the start of the calendar day that contains `date`.
    ///
    /// - Parameters:
    ///   - date: The date whose day boundary should be resolved. Defaults to `.now`.
    ///   - calendar: The calendar that defines day boundaries. Defaults to `.current`.
    /// - Returns: A `Date` at the beginning of the day containing `date`.
    ///
    /// ## Example
    /// ```swift
    /// let today = ZDDayBoundary.startOfDay()
    /// let stored = ZDDayBoundary.startOfDay(for: somePastDate)
    /// ```
    public static func startOfDay(
        for date: Date = .now,
        calendar: Calendar = .current
    ) -> Date {
        calendar.startOfDay(for: date)
    }

    /// Returns an asynchronous stream that yields whenever the process observes a new calendar day.
    ///
    /// The stream listens for `UIApplication.significantTimeChangeNotification` and
    /// `UIScene.willEnterForegroundNotification`. Each event is delivered on the main queue.
    /// A value is yielded only when the calendar day differs from the last recorded day; the
    /// yielded value is the new day's `startOfDay`.
    ///
    /// Cancel the consuming task (or end the `for await` loop) to remove the notification observers.
    ///
    /// - Parameters:
    ///   - calendar: The calendar that defines day boundaries. Defaults to `.current`.
    ///   - notificationCenter: The center that posts time-change and foreground events.
    ///     Pass a private center in unit tests.
    ///   - now: A clock source used when evaluating the current day. Inject in tests.
    /// - Returns: An `AsyncStream` of day-boundary dates (`startOfDay` for each newly observed day).
    ///
    /// ## Discussion
    /// Use this at process scope (for example an app clock), not only on a visible view, so day
    /// changes are still detected after a background launch or a suspension that spanned midnight.
    ///
    /// ## Example
    /// ```swift
    /// Task {
    ///     for await day in ZDDayBoundary.crossings() {
    ///         refreshToday(for: day)
    ///     }
    /// }
    /// ```
    @preconcurrency
    public static func crossings(
        calendar: Calendar = .current,
        notificationCenter: NotificationCenter = .default,
        now: @escaping @Sendable () -> Date = { .now }
    ) -> AsyncStream<Date> {
        #if canImport(UIKit)
        AsyncStream { continuation in
            let state = CrossingState(lastDay: startOfDay(for: now(), calendar: calendar))

            let check: @Sendable () -> Void = {
                let nextDay = startOfDay(for: now(), calendar: calendar)
                guard state.markIfCrossed(to: nextDay) else { return }
                continuation.yield(nextDay)
            }

            let names: [Notification.Name] = [
                UIApplication.significantTimeChangeNotification,
                UIScene.willEnterForegroundNotification,
            ]

            for name in names {
                let token = notificationCenter.addObserver(
                    forName: name,
                    object: nil,
                    queue: .main
                ) { _ in
                    check()
                }
                state.append(token)
            }

            continuation.onTermination = { _ in
                for token in state.takeTokens() {
                    notificationCenter.removeObserver(token)
                }
            }
        }
        #else
        AsyncStream { continuation in
            continuation.finish()
        }
        #endif
    }
}

// MARK: - CrossingState

#if canImport(UIKit)
private final class CrossingState: @unchecked Sendable {
    // MARK: Properties

    private let lock = NSLock()
    private var lastDay: Date
    private var tokens: [NSObjectProtocol] = []

    // MARK: Lifecycle

    init(lastDay: Date) {
        self.lastDay = lastDay
    }

    // MARK: Functions

    func append(_ token: NSObjectProtocol) {
        lock.lock()
        defer { lock.unlock() }
        tokens.append(token)
    }

    func takeTokens() -> [NSObjectProtocol] {
        lock.lock()
        defer { lock.unlock() }
        let copied = tokens
        tokens.removeAll()
        return copied
    }

    /// Returns `true` when `nextDay` is a new calendar day and records it.
    func markIfCrossed(to nextDay: Date) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard nextDay != lastDay else { return false }
        lastDay = nextDay
        return true
    }
}
#endif
