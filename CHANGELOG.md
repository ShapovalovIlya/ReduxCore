# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

### Changed

- **Breaking:** ``ReducerDomain.reduce(_ state:inout action:)`` now returns `Void` — reducers mutate state only; the `Action?` return value is removed
- **Breaking:** the recursive ``run(_:action:)`` method (which chained `reduce` follow-up actions) is removed — follow-up actions stay in the effect layer (``ReduxEffect`` + ``Store`` middleware)
- **Breaking:** ``Prism`` (``extract``/``embed``) is removed and ``ChildReducer`` no longer embeds child actions back into the parent — ``ChildReducer`` now takes `extract: @Sendable (Action) -> Child.Action?` directly
- ``ChildReducer`` now builds the child via a ``@ReducerCombine`` closure passed directly to its initializer
- ``@ReducerCombine`` result-builder composition is unchanged; a parent reacts directly to child actions

## [2.6]

### Added

- ``EffectPolicy`` enum — scheduling policy for effects with three cases:
  - ``merge`` (default): run new invocations concurrently with any in-flight task
  - ``concat``: queue invocations sequentially, waiting for the previous task to finish
  - ``switchToLatest``: cancel the previous task and start immediately
- ``ReduxEffect<S,A>`` struct — replaces the old ``Effect<T>`` typealias; carries a stable `UUID` id, optional `TaskPriority`, an ``EffectPolicy``, and a `run(state:action:send:)` method

### Changed

- **Breaking:** ``Store.Effect<T>`` typealias removed — effects are now registered via ``ReduxEffect`` structs or the closure shorthand ``addEffect(policy:_:)``
- **Breaking:** ``addEffect(_:)`` signature changed — closure now receives three arguments `(state, action, send)` instead of two; use the `send` callback to dispatch follow-up actions
- **Breaking:** ``removeEffect(withId:)``, ``removePermission(withId:)``, ``removeMiddleware(withId:)`` now return `Void` instead of the removed value
- **Breaking:** ``OSUnfairLock<Registry>`` wrapper removed — ``Registry`` is now a plain `struct`; the lock was unnecessary since all mutations go through the scheduler
- **Breaking:** effect closures no longer `throw` — errors are silently caught; dispatch a failure action explicitly to observe them
- ``addPermission``, ``addMiddleware``, ``addEffect`` now schedule registry mutations through the store's scheduler instead of mutating directly under lock
- ``Store`` now has a ``deinit`` that finishes all snapshot continuations and subscribers, and cancels all running effect tasks

### Fixed

- Long-running effects no longer retain the store — effect tasks capture `self` weakly, so the store can be deallocated while an effect is in flight
- ``concat`` policy now checks ``Task.isCancelled`` before starting a queued invocation, preventing execution after ``removeEffect(withId:)``



## [2.5]

### Added

- `ActionBuilder` for `addMiddleware(_:)` — a middleware body can now mix scalar actions, arrays of actions, Void-valued statements (e.g. logging) and `if`/`else` or `switch` branches; an empty body is allowed and contributes no actions
- Async action effects: `addEffect(_:)` with an `Effect<Action>` runs after each reduction and re-dispatches a follow-up action through the full pipeline — permissions, middleware, and the reducer — producing its own state update and notification; the void-effect flavor `Effect<Void>` remains for side work (logging, analytics, I/O)
- `Effect` closures may `throw`; errors are ignored by the runtime, so dispatch the failure as an action to observe it

### Changed

- **Breaking:** `Effect` typealias is now generic (`Effect<T>`) and may throw — previously a non-generic `(S, A) async -> Void`
- **Breaking:** `removeEffect(withId:)` now returns `Bool` — previously returned the removed `Effect` closure or `nil`
- **Breaking:** `addMiddleware(_:)` now uses a result builder: an explicit `return` statement inside the closure body no longer compiles; write the actions as the implicit result instead
- **Breaking:** `addEffect(_:)` now has two overloads — `Effect<Void>` and `Effect<Action>`
- **Breaking:** the `Store.Hook<T>` typealias was removed (the hooks API was already removed before 2.4.1; the orphaned typealias is gone)
- Doc fixes for effects and middleware

## [2.4.1]

### Changed

- `Store` now constrains its action generic parameter to `Sendable` instead of the stricter `Action` protocol, allowing `Store` to be used with custom `Sendable` action types that do not conform to `Action`
- Untracked Swift Package Manager build artifacts (`.swiftpm`) to keep the repository git index clean

## [2.4]

### Added

- `addPermission(_:)` / `removePermission(withId:)` — permission gate registration: predicates evaluated before each action reaches the reducer; all gates must pass (AND logic)
- `addMiddleware(_:)` / `removeMiddleware(withId:)` — middleware registration: intercepts dispatched actions and returns additional actions to flatten into the pipeline before reduction
- `addEffect(_:)` / `removeEffect(withId:)` — async effect registration: triggered after each reduction, running concurrently in a `TaskGroup` without blocking the reducer
- `ReduxScheduler` protocol and `AsyncSerialScheduler` — generic scheduler abstraction for Store, with async serial execution
- `flush()` on `ReduxScheduler` and `AsyncSerialScheduler` — synchronously drain pending scheduled actions

### Changed

- Store now uses `ReduxScheduler` instead of a strict GCD dependency, enabling pluggable scheduling strategies
- Migrated StoreTests from `ImmediateScheduler` to `AsyncSerialScheduler` for deterministic async testing

## [2.3]

### Added

- `AsyncSequence.last` — returns the last element of an async sequence`
- ``CLAUDE.md` — AI-assisted development guidelines for the repository

### Changed

- `README.md` — expanded documentation with detailed API usage examples, installation instructions, and quick-start guide

## [2.2]

### Added

- (previous changes)
