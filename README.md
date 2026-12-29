# SpecificationCore

Platform-independent foundation for the Specification Pattern in Swift.

[![Swift Version](https://img.shields.io/badge/Swift-6.1+-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%20%7C%20macOS%20%7C%20tvOS%20%7C%20watchOS%20%7C%20Linux-blue.svg)](https://swift.org)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## Overview

**SpecificationCore** is a lightweight, platform-independent Swift package that provides the foundational components for building specification-based systems. It contains core protocols, type erasure wrappers, context providers, basic specifications, property wrappers, and macros necessary for implementing the Specification Pattern across all Swift platforms.

Extracted from [SpecificationKit](https://github.com/SoundBlaster/SpecificationKit), SpecificationCore can be used independently or as a foundation for platform-specific extensions.

## Features

### Core Protocols
- **Specification** - Base protocol for boolean specifications with composition operators
- **DecisionSpec** - Protocol for specifications that return typed results
- **AsyncSpecification** - Async/await support for asynchronous specifications
- **ContextProviding** - Protocol for providing evaluation context

### Type Erasure
- **AnySpecification** - Type-erased specification wrapper
- **AnyAsyncSpecification** - Type-erased async specification wrapper
- **AnyDecisionSpec** - Type-erased decision specification wrapper
- **AnyContextProvider** - Type-erased context provider wrapper

### Context Infrastructure
- **EvaluationContext** - Immutable context struct containing counters, events, flags, and user data
- **DefaultContextProvider** - Thread-safe singleton provider with mutable state
- **MockContextProvider** - Testing utility for controlled context scenarios

### Basic Specifications
- **PredicateSpec** - Closure-based specification
- **FirstMatchSpec** - Priority-based decision specification
- **MaxCountSpec** - Counter limit checking
- **CooldownIntervalSpec** - Time-based cooldown
- **TimeSinceEventSpec** - Event timing validation
- **DateRangeSpec** - Date range checking
- **DateComparisonSpec** - Date comparison operators

### Property Wrappers
- **@Satisfies** - Boolean specification evaluation
- **@Decides** - Non-optional decision with fallback
- **@Maybe** - Optional decision without fallback
- **@AsyncSatisfies** - Async specification evaluation

### Macros
- **@specs** - Composite specification synthesis
- **@AutoContext** - Automatic context provider injection
- **Tracing trait** - Opt-in evaluation spans, custom specification macros, named wrappers, and operation-scoped timeline positions

## Requirements

- Swift 6.1+ since SpecificationCore 2.0.0; use 1.1.0 with Swift 5.10–6.0
- iOS 13.0+ / macOS 10.15+ / tvOS 13.0+ / watchOS 6.0+
- Linux (Ubuntu 20.04+)

## Installation

### Swift Package Manager

Add SpecificationCore to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/SoundBlaster/SpecificationCore.git", from: "2.3.0")
]
```

Then add it to your target dependencies:

```swift
targets: [
    .target(
        name: "YourTarget",
        dependencies: ["SpecificationCore"]
    )
]
```

With a Swift 6.4 or later compiler, SpecificationCore 2.3.0 accepts SwiftSyntax `601.0.0 ..< 605.0.0`. Clients already using SwiftSyntax 604 can share that version with Core's macros. Earlier supported compilers keep the 601.x range.

## Codex plugin

This repository includes an optional Codex plugin with skills for using SpecificationCore and deciding where specification-oriented refactoring fits. Find them in [`plugins/specificationcore`](plugins/specificationcore); they cover synchronous and asynchronous specifications, typed decisions, composition, tracing, tests, and keeping policy separate from mechanical control flow.

Install the plugin from this repository's Codex marketplace:

```sh
codex plugin marketplace add SoundBlaster/SpecificationCore
codex plugin add specificationcore@specificationcore-repository
```

The plugin is independent of the Swift package and does not change SwiftPM dependencies or runtime behavior.

The plugin's major and minor version numbers track the SpecificationCore package version. Its patch version may advance independently for plugin-only guidance updates.

## Quick Start

### Basic Specification

```swift
import SpecificationCore

// Create a simple predicate specification
let isAdult = PredicateSpec<Int> { age in age >= 18 }

// Evaluate
let age = 25
print(isAdult.isSatisfiedBy(age)) // true
```

### Composition

```swift
let isTeenager = PredicateSpec<Int> { age in age >= 13 && age < 20 }
let isMinor = PredicateSpec<Int> { age in age < 18 }

// Compose specifications
let isYoungAdult = isAdult.and(!isMinor)
let canVote = isAdult.or(isTeenager)
```

### Property Wrappers

```swift
struct User {
    let age: Int

    @Satisfies(using: PredicateSpec<Int> { $0 >= 18 })
    var isAdult: Bool
}

// Usage
let user = User(age: 25)
print(user.isAdult) // Evaluates specification automatically
```

### Context-Based Specifications

```swift
// Setup context
DefaultContextProvider.shared.setCounter("loginAttempts", to: 3)

// Create specification using context
let loginAllowed = MaxCountSpec(counterKey: "loginAttempts", maximumCount: 5)

// Evaluate with context
let context = DefaultContextProvider.shared.currentContext()
print(loginAllowed.isSatisfiedBy(context)) // true (3 <= 5)
```

### Decision Specifications

```swift
enum DiscountTier { case none, basic, premium }

let discountDecision = FirstMatchSpec<EvaluationContext, DiscountTier>(
    decisions: [
        (MaxCountSpec(counterKey: "purchases", maximumCount: 10).not(), .premium),
        (MaxCountSpec(counterKey: "purchases", maximumCount: 5).not(), .basic)
    ]
)

DefaultContextProvider.shared.setCounter("purchases", to: 7)
let context = DefaultContextProvider.shared.currentContext()
print(discountDecision.decide(context)) // Optional(.basic)
```

### Macros

Use `@specs` to combine synchronous rules in order. The first failed check ends the evaluation. Import `SpecificationCore` with the default traits and run this example in a Swift executable.

```swift
import SpecificationCore

@specs(
    PredicateSpec<EvaluationContext> { $0.flag(for: "enabled") },
    MaxCountSpec(counterKey: "views", limit: 3)
)
struct BannerEligibility: Specification {
    typealias T = EvaluationContext
}

let rule = BannerEligibility()
let available = EvaluationContext(counters: ["views": 2], flags: ["enabled": true])
let exhausted = EvaluationContext(counters: ["views": 3], flags: ["enabled": true])
print(rule.isSatisfiedBy(available)) // true
print(rule.isSatisfiedBy(exhausted)) // false
print(rule.isSatisfiedBy(EvaluationContext())) // false
```

Add `@AutoContext` when the rule should read `DefaultContextProvider.shared`. Each access to `isSatisfied` fetches a fresh context. Run this example separately.

```swift
import SpecificationCore

@AutoContext
@specs(
    PredicateSpec<EvaluationContext> { $0.flag(for: "enabled") },
    MaxCountSpec(counterKey: "views", limit: 3)
)
struct BannerEligibility: Specification {
    typealias T = EvaluationContext
}

func checkBanner() async throws {
    let provider = DefaultContextProvider.shared
    provider.setFlag("enabled", to: true)
    provider.setCounter("views", to: 2)
    let rule = BannerEligibility()
    let beforeLimit = try await rule.isSatisfied
    print(beforeLimit) // true
    provider.setCounter("views", to: 3)
    let atLimit = try await rule.isSatisfied
    print(atLimit) // false
}

try await checkBanner()
```

Used alone, `@AutoContext` supplies the provider for a hand-written `isSatisfiedBy(_:)` method. See the [standalone example](Sources/SpecificationCore/Documentation.docc/AutoContextMacro.md) and [composition guide](Sources/SpecificationCore/Documentation.docc/SpecsMacro.md).

## Architecture

### Optional tracing

The `Tracing` SwiftPM trait records the path through synchronous and asynchronous rules. It is disabled by default. SpecificationCore 2.1.0 adds an explicit monotonic timeline for correlating evaluation spans with events from other components. Enable the trait in your dependency declaration:

```swift
.package(
    url: "https://github.com/SoundBlaster/SpecificationCore.git",
    from: "2.3.0",
    traits: ["Tracing"]
)
```

Configure `SpecificationTraceRuntime.defaultRecorder = SpecificationTraceRecorder()` once at application startup to capture instrumented evaluations without changing their call sites. `@TracedSpecification("stable.rule.name")` instruments a custom specification's evaluation method; `.traced("stable.rule.name")` wraps a synchronous value built at runtime, and `.tracedAsync("stable.rule.name")` wraps an asynchronous one. See the [DocC tracing guide](Sources/SpecificationCore/Documentation.docc/Tracing.md) for explicit scopes, async calls, outcomes, and coverage limits.

Use `SpecificationTraceTimeline` when multiple event producers need a shared order for one operation:

```swift
let timeline = SpecificationTraceTimeline()
let recorder = SpecificationTraceRecorder(timeline: timeline)
let operationStarted = timeline.mark()
let allowed = SpecificationTraceRuntime.evaluate(rule, candidate, recordingTo: recorder)
let operationCompleted = timeline.mark()

for event in recorder.events {
    print(event.name, event.startPosition as Any, event.completionPosition as Any)
}
```

The timeline's sequence orders Core spans and caller-owned lifecycle events. A plain `SpecificationTraceRecorder()` and the process-wide `defaultRecorder` do not create a timeline implicitly; callers may assign a recorder initialized with an explicit timeline to `defaultRecorder`. Supply the same explicit timeline to every producer participating in one operation.

Starting in 2.3.0, `SpecificationTraceRuntime.evaluateWithReference` and `evaluateAsyncWithReference` return a Boolean and a reference to the evaluation that produced it. To link a later action to that evaluation, initialize the recorder with a shared invocation from [SpecificationTrace](https://github.com/SoundBlaster/SpecificationTrace) 0.1.0. The Boolean remains usable if the reference is lost. See the [shared invocation example](Sources/SpecificationCore/Documentation.docc/Tracing.md#keep-the-completion-of-the-rule-you-used) for package setup and usage.

Use `.withoutTracing()` for synchronous specifications and decisions, or `.withoutTracingAsync()` for asynchronous ones, to exclude one evaluation and its nested calls. Use `SpecificationTraceRuntime.withoutRecording { ... }` to suppress an entire operation.

SpecificationCore follows a layered architecture:

1. **Foundation Layer** - Core protocols and type erasure
2. **Context Layer** - Evaluation context and providers
3. **Specifications Layer** - Basic specification implementations
4. **Wrappers Layer** - Property wrappers for declarative syntax
5. **Macros Layer** - Compile-time code generation

All components are platform-independent and have zero dependencies on UI frameworks (SwiftUI, UIKit, AppKit).

## Platform Independence

SpecificationCore is designed to work on **all Swift platforms**:

- **Apple Platforms**: iOS, macOS, tvOS, watchOS
- **Linux**: Ubuntu 20.04+
- **Windows**: Windows 10+ (Swift 5.9+)

The package uses `#if canImport(Combine)` for optional Combine support, ensuring it compiles even on platforms without Combine.

## Relationship to SpecificationKit

**SpecificationCore** provides the platform-independent foundation.

**SpecificationKit** builds on SpecificationCore with:
- SwiftUI integrations (@ObservedSatisfies, @ObservedDecides, @ObservedMaybe)
- Platform-specific context providers (iOS, macOS, watchOS, tvOS)
- Advanced domain specifications (FeatureFlagSpec, SubscriptionStatusSpec)
- Performance profiling tools (PerformanceProfiler, SpecificationTracer)
- Example code and tutorials

If you only need core functionality without platform-specific features, use **SpecificationCore** alone for faster builds and minimal dependencies.

## Documentation

- [API Documentation](https://soundblaster.github.io/SpecificationCore/documentation/specificationcore/)

## Performance

The `AggressiveInlining` SwiftPM trait favors evaluation speed and is enabled by
default. Consumers can disable default traits to favor build time. See
[the configuration guide](Sources/SpecificationCore/Documentation.docc/EvaluationPerformance.md)
and [the measurement and acceptance record](DOCS/performance-inlining.md).

Repeated separate-module Release benchmarks measured about **57–65x faster**
nested growing-leaf chains and **3x faster** balanced chains. Dynamic
`FirstMatchSpec` did not materially improve. These are workload-specific results,
not an overall application speedup. Compilation-time medians varied from +1.6%
to +18.8%; choose the default for hot evaluation paths and consider opting out
when build turnaround matters more. Tracing disables forced inlining.

SpecificationCore is designed for high performance:

- **Specification Evaluation**: <1μs for simple predicates
- **Context Creation**: <1μs
- **Type Erasure Overhead**: <50ns
- **Thread-Safe**: All public APIs are concurrency-safe

## Testing

SpecificationCore maintains >90% test coverage with comprehensive unit tests, integration tests, and performance benchmarks.

Run tests:

```bash
swift test
```

Run tests with thread sanitizer:

```bash
swift test --sanitize=thread
```

## Contributing

Contributions are welcome! Please read our [Contributing Guidelines](CONTRIBUTING.md) first.

## License

SpecificationCore is released under the MIT License. See [LICENSE](LICENSE) for details.

## Acknowledgments

SpecificationCore is extracted from [SpecificationKit](https://github.com/SoundBlaster/SpecificationKit) to provide a platform-independent foundation for specification-based systems in Swift.
