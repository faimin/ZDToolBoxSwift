//
//  ZDDayBoundaryTests.swift
//  ZDToolBoxSwiftDemo
//

import Foundation
import Testing
import UIKit
@testable import ZDToolBoxSwift

struct ZDDayBoundaryTests {
    private func gmtCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func date(
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 0,
        minute: Int = 0,
        calendar: Calendar
    ) -> Date {
        calendar.date(
            from: DateComponents(
                year: year,
                month: month,
                day: day,
                hour: hour,
                minute: minute
            )
        )!
    }

    @Test
    func hasCrossedReturnsTrueWhenDatesFallOnDifferentDays() {
        let calendar = gmtCalendar()
        let previous = date(year: 2026, month: 12, day: 18, hour: 22, calendar: calendar)
        let current = date(year: 2026, month: 12, day: 19, hour: 1, calendar: calendar)

        #expect(ZDDayBoundary.hasCrossed(from: previous, to: current, calendar: calendar))
    }

    @Test
    func hasCrossedReturnsFalseWhenDatesFallOnSameDay() {
        let calendar = gmtCalendar()
        let previous = date(year: 2026, month: 12, day: 18, hour: 9, calendar: calendar)
        let current = date(year: 2026, month: 12, day: 18, hour: 23, minute: 59, calendar: calendar)

        #expect(!ZDDayBoundary.hasCrossed(from: previous, to: current, calendar: calendar))
    }

    @Test
    func startOfDayStripsTimeComponents() {
        let calendar = gmtCalendar()
        let moment = date(year: 2026, month: 12, day: 18, hour: 15, minute: 30, calendar: calendar)
        let start = ZDDayBoundary.startOfDay(for: moment, calendar: calendar)

        #expect(calendar.component(.hour, from: start) == 0)
        #expect(calendar.component(.minute, from: start) == 0)
        #expect(calendar.component(.day, from: start) == 18)
    }

    @Test
    func dateWrapperHasCrossedDayMatchesStaticAPI() {
        let calendar = gmtCalendar()
        let previous = date(year: 2026, month: 12, day: 18, hour: 10, calendar: calendar)
        let current = date(year: 2026, month: 12, day: 19, hour: 10, calendar: calendar)

        #expect(current.zd.hasCrossedDay(since: previous, calendar: calendar))
        #expect(!previous.zd.hasCrossedDay(since: previous, calendar: calendar))
    }

    @Test
    func crossingsYieldsWhenSignificantTimeChangeCrossesDay() async {
        let calendar = gmtCalendar()
        let center = NotificationCenter()
        let clock = MutableDate(date(year: 2026, month: 12, day: 18, hour: 22, calendar: calendar))

        let stream = ZDDayBoundary.crossings(
            calendar: calendar,
            notificationCenter: center,
            now: { clock.value }
        )
        var iterator = stream.makeAsyncIterator()

        clock.value = date(year: 2026, month: 12, day: 19, hour: 8, calendar: calendar)
        center.post(name: UIApplication.significantTimeChangeNotification, object: nil)

        let emitted = await iterator.next()
        #expect(emitted == ZDDayBoundary.startOfDay(for: clock.value, calendar: calendar))
    }

    @Test
    func crossingsDoesNotYieldWhenStillSameDay() async {
        let calendar = gmtCalendar()
        let center = NotificationCenter()
        let clock = MutableDate(date(year: 2026, month: 12, day: 18, hour: 10, calendar: calendar))
        let box = NextDateBox()

        let stream = ZDDayBoundary.crossings(
            calendar: calendar,
            notificationCenter: center,
            now: { clock.value }
        )

        let reader = Task {
            var iterator = stream.makeAsyncIterator()
            box.value = await iterator.next()
        }

        clock.value = date(year: 2026, month: 12, day: 18, hour: 18, calendar: calendar)
        center.post(name: UIScene.willEnterForegroundNotification, object: nil)

        try? await Task.sleep(nanoseconds: 200_000_000)
        reader.cancel()

        #expect(box.value == nil)
    }

    @Test
    func crossingsYieldsOnWillEnterForegroundAfterDayChange() async {
        let calendar = gmtCalendar()
        let center = NotificationCenter()
        let clock = MutableDate(date(year: 2026, month: 12, day: 18, hour: 23, calendar: calendar))

        let stream = ZDDayBoundary.crossings(
            calendar: calendar,
            notificationCenter: center,
            now: { clock.value }
        )
        var iterator = stream.makeAsyncIterator()

        clock.value = date(year: 2026, month: 12, day: 19, hour: 7, calendar: calendar)
        center.post(name: UIScene.willEnterForegroundNotification, object: nil)

        let emitted = await iterator.next()
        #expect(emitted == ZDDayBoundary.startOfDay(for: clock.value, calendar: calendar))
    }
}

// MARK: - Helpers

private final class MutableDate: @unchecked Sendable {
    private let lock = NSLock()
    private var _value: Date

    var value: Date {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _value
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            _value = newValue
        }
    }

    init(_ value: Date) {
        _value = value
    }
}

private final class NextDateBox: @unchecked Sendable {
    private let lock = NSLock()
    private var _value: Date?

    var value: Date? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _value
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            _value = newValue
        }
    }
}
