//
//  Date+.swift
//  ZDToolBoxSwift
//

import Foundation

// MARK: - Date + ZDSAny

extension Date: ZDSAny {}

public extension ZDSWrapper where T == Date {
    /// Returns whether the wrapped date falls on a different calendar day than `other`.
    ///
    /// This is a convenience wrapper around `ZDDayBoundary.hasCrossed(from:to:calendar:)`.
    ///
    /// - Parameters:
    ///   - other: A date from the previously observed day.
    ///   - calendar: The calendar that defines day boundaries. Defaults to `.current`.
    /// - Returns: `true` when `base` and `other` belong to different calendar days; otherwise `false`.
    ///
    /// ## Example
    /// ```swift
    /// let lastObservedDay = ZDDayBoundary.startOfDay()
    /// if Date.now.zd.hasCrossedDay(since: lastObservedDay) {
    ///     reloadTodayContent()
    /// }
    /// ```
    func hasCrossedDay(
        since other: Date,
        calendar: Calendar = .current
    ) -> Bool {
        ZDDayBoundary.hasCrossed(from: other, to: base, calendar: calendar)
    }
}
