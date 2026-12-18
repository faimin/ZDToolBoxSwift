# ZDDayBoundary Design

**Status:** Approved  
**Platform:** iOS 15+

## Goal

封装「是否已跨自然日」的查询，以及进程级跨天监听（`AsyncStream`），覆盖 App 挂起过午夜、后台启动后再进前台等场景。

## API

### Query

- `ZDDayBoundary.hasCrossed(from:to:calendar:)` — 比较两边的 `startOfDay`
- `ZDDayBoundary.startOfDay(for:calendar:)`
- `Date.zd.hasCrossedDay(since:calendar:)`

### Listen

- `ZDDayBoundary.crossings(calendar:notificationCenter:now:)` → `AsyncStream<Date>`
- 合并监听：`UIApplication.significantTimeChangeNotification` + `UIScene.willEnterForegroundNotification`
- 仅当 `startOfDay` 相对上次记录发生变化时 yield（值为新一天的 `startOfDay`）
- 取消订阅时移除 observer；回调经主队列交付

## Non-goals

- SwiftUI `ViewModifier` / `scenePhase` 封装
- 未跨天但「过了 N 分钟也刷新」的时钟语义
