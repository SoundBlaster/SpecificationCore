# Changelog

All notable changes to SpecificationCore will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.3.0] - 2026-12-29

### Added
- With `Tracing` enabled, pass a shared invocation to `SpecificationTraceRecorder` and use `evaluateWithReference` or `evaluateAsyncWithReference` to identify the exact rule evaluation that supplied a Boolean result. The result survives a lost reference (#27).
- Updated the Codex skills to cover shared rule references and verification at the point of use.

### Changed
- The `Tracing` trait uses SpecificationTrace 0.1.0 for timelines and recorder storage. The existing timeline and position names remain available through SpecificationCore (#27).
- Clients compiling with Swift 6.4 or later can share SwiftSyntax 604 with other macro dependencies. Earlier compilers retain the SwiftSyntax 601 range (#27).

## [2.2.0] - 2026-12-29

### Added
- `StaticFirstMatch` evaluates a fixed set of one to ten typed decision rules in order and returns the first non-`nil` result (#17).
- Clients can now use `@specs` and `@AutoContext` with `import SpecificationCore` to compose synchronous rules and evaluate them with the shared context provider (#25).

### Changed
- The `AggressiveInlining` SwiftPM trait is enabled by default for synchronous evaluation. Use `traits: []` to opt out. Enabling `Tracing` disables forced inlining (#20).
- Updated the Codex plugin with guidance on recognizing decision rules and testing refactorings (#14, #15).

### Fixed
- Corrected repository links in DocC (#24).
- `PredicateSpec.and(_:)`, `or(_:)` and `not()` no longer cause `ambiguous use` compile errors when composed inside a `FirstMatchSpec` array literal. The protocol-extension `and`/`or`/`not` overloads are now `@_disfavoredOverload`, so `PredicateSpec` keeps returning `PredicateSpec` for unannotated calls.
- `FirstMatchSpec.init(_:includeMetadata:)` no longer reports `ambiguous use` for `AnySpecification` pairs; the generic initializer is now `@_disfavoredOverload` (#22).

## [2.1.0] - 2026-09-24

### Added
- Shared monotonic trace timelines for correlating specification spans with lifecycle events in one operation.
- Start and completion positions on traced evaluations when a recorder is given an explicit timeline.

## [2.0.0] - 2026-09-23

### Added
- Opt-in `Tracing` SwiftPM trait with structured specification evaluation events, a thread-safe recorder, default recording, custom tracing macros, and named sync/async wrappers.
- Async named modifiers `tracedAsync(_:)` and `withoutTracingAsync()` for specifications and decisions.

### Changed
- Raise the minimum Swift tools version from 5.10 to 6.1 to support SwiftPM traits. The package remains in Swift 5 language mode.
- Preserve typed errors in macro-instrumented async Boolean and decision evaluations, and preserve short-circuit behavior for lazy collections when tracing is enabled.

## [1.1.0] - 2026-09-21

### Added
- Asynchronous typed decision specifications, first-match evaluation, and short-circuit composition through `andAsync`, `orAsync`, `notAsync`, and `returningAsync`.

## [1.0.1] - 2026-09-19

### Changed
- `FirstMatchSpec.Builder.build()` now explicitly constructs `SpecificationPair` values without changing the public API.
- CI validates changed Swift files and tests against maintained macOS and Linux toolchains.

### Fixed
- Resolve an ambiguous initializer call in `FirstMatchSpec.Builder.build()` on Swift 6.4 and newer.
- Correct macOS CI Xcode selection for current GitHub-hosted runners.

## [1.0.0] - 2025-11-19

### Added
- Initial extraction of platform-independent core from SpecificationKit
- Core protocols: Specification, DecisionSpec, AsyncSpecification, ContextProviding
- Type erasure: AnySpecification, AnyAsyncSpecification, AnyDecisionSpec, AnyContextProvider
- Context infrastructure: EvaluationContext, DefaultContextProvider, MockContextProvider
- Basic specifications: PredicateSpec, FirstMatchSpec, MaxCountSpec, CooldownIntervalSpec, TimeSinceEventSpec, DateRangeSpec, DateComparisonSpec
- Property wrappers: @Satisfies, @Decides, @Maybe, @AsyncSatisfies (platform-independent)
- Macros: @specs, @AutoContext
- Definitions: AutoContextSpecification, CompositeSpec
- Comprehensive test suite with >90% coverage
- Complete API documentation
- CI/CD pipeline for macOS and Linux

### Changed
- N/A (initial release)

### Deprecated
- N/A (initial release)

### Removed
- N/A (initial release)

### Fixed
- N/A (initial release)

### Security
- N/A (initial release)
