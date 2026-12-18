# ZDDayBoundary Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 提供跨天查询 API 与基于通知的 `AsyncStream` 监听。

**Architecture:** `ZDDayBoundary` 静态工具承载查询与监听；`Date+.swift` 提供 `zd` 便捷查询。监听采用 Weekly Gym 策略（`significantTimeChange` + `willEnterForeground`），仅跨天时 yield。

**Tech Stack:** Swift 6, Foundation, UIKit, AsyncStream, Swift Testing

**Spec:** `docs/superpowers/specs/2026-12-18-day-boundary-design.md`

## Global Constraints

- 最低平台 iOS 15
- 公开 API 无需再标 `@available(iOS 15, *)`
- 可注入 `calendar` / `NotificationCenter` / `now` 以便测试
- 不提交 commit，除非用户明确要求

## Review Focus

- 同一天内多次前台通知不得 yield
- 跨天后 significantTimeChange 与 willEnterForeground 都能触发 yield
- 取消 stream 后不再 yield、observer 已拆除
- 时区固定的 Calendar 下 startOfDay 比较正确

---

### Task 1: Query API

**Files:**
- Create: `Source/Classes/Tool/ZDDayBoundary.swift`
- Create: `Source/Classes/Extension/Foundation/Date+.swift`
- Test: `ZDToolBoxSwiftDemo/ZDToolBoxSwiftDemoTests/ZDDayBoundaryTests.swift`

**Interfaces:**
- Produces: `ZDDayBoundary.hasCrossed(from:to:calendar:) -> Bool`
- Produces: `ZDDayBoundary.startOfDay(for:calendar:) -> Date`
- Produces: `Date.zd.hasCrossedDay(since:calendar:) -> Bool`

- [x] **Step 1:** 写查询相关失败测试
- [x] **Step 2:** 跑测试确认失败
- [x] **Step 3:** 实现查询 API + Date 扩展
- [x] **Step 4:** 跑测试确认通过

---

### Task 2: crossings AsyncStream

**Files:**
- Modify: `Source/Classes/Tool/ZDDayBoundary.swift`
- Modify: `ZDToolBoxSwiftDemo/ZDToolBoxSwiftDemoTests/ZDDayBoundaryTests.swift`

**Interfaces:**
- Produces: `ZDDayBoundary.crossings(calendar:notificationCenter:now:) -> AsyncStream<Date>`

- [x] **Step 1:** 写监听相关失败测试（跨天 emit、同天不 emit、取消后停止）
- [x] **Step 2:** 跑测试确认失败
- [x] **Step 3:** 实现 `crossings`
- [x] **Step 4:** 跑测试确认通过
