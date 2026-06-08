//
//  Publisher+.swift
//  Pods
//
//  Created by Zero_D_Saber on 2026/6/8.
//

import Combine

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
public extension Publisher {
    /// Real anti-repeat clicks: after triggering once, freeze the Button for the specified number of seconds, and
    /// ignore all clicks during the period.
    func preventDuplicateClicks(for seconds: TimeInterval) -> AnyPublisher<Output, Failure> {
        self.scan((lastFired: Date.distantPast, shouldEmit: false, element: nil)) { state, nextElement in
            let now = Date()
            // Allow triggering if the time since the last trigger is greater than the specified interval.
            if now.timeIntervalSince(state.lastFired) >= seconds {
                return (lastFired: now, shouldEmit: true, element: nextElement)
            } else {
                // Otherwise, refuse to trigger and keep the last trigger time unchanged.
                return (lastFired: state.lastFired, shouldEmit: false, element: nil)
            }
        }
        .filter { $0.shouldEmit }
        .compactMap { $0.element }
        .eraseToAnyPublisher()
    }
}
