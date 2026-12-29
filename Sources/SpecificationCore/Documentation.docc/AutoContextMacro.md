# @AutoContext Macro

Read the shared evaluation context from a specification type.

## Quick Example

Run this example in a Swift executable. The rule supplies its own flag check. `@AutoContext` supplies the provider.

```swift
import SpecificationCore

@AutoContext
struct Enabled: Specification {
    typealias T = EvaluationContext

    func isSatisfiedBy(_ context: EvaluationContext) -> Bool {
        context.flag(for: "enabled")
    }
}

DefaultContextProvider.shared.setFlag("enabled", to: true)
let context = Enabled.contextProvider.currentContext()
print(Enabled().isSatisfiedBy(context)) // true
```

The program prints `true`. The context passed to `isSatisfiedBy(_:)` captures the flag at the time of the read. To evaluate later changes, request a fresh context.

## How @AutoContext Works

Attach `@AutoContext` to a specification struct whose candidate type is ``EvaluationContext``. The macro adds conformance to ``AutoContextSpecification``, sets `Provider` to ``DefaultContextProvider``, and exposes its shared instance through the static `contextProvider` property. A standalone specification implements `isSatisfiedBy(_:)` and can supply its own `init()`. If it declares no initializer, the macro supplies an empty one, so stored properties need defaults.

## Combining with @specs

Add `@specs` to generate the evaluation method and a parameterless initializer. With both attributes, the specification also gains the asynchronous throwing property `isSatisfied`. Each read obtains a context with `currentContextAsync()` and runs the composite against it.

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

The same rule returns `true` at two views and `false` at three. The second read observes the updated counter. Use `try await` so that a provider error can propagate to the caller.

## Evaluating on the main actor

In a Swift 6 executable, a top-level stored rule belongs to the main actor. Reading its asynchronous property can require sending the rule across an isolation boundary. The generated rule stores an ``AnySpecification`` and has no `Sendable` conformance. The example creates and reads the rule inside the same nonisolated async function so the caller only awaits that function.

When the main actor already has a context, evaluate it synchronously. Add this function to the combined example.

```swift
@MainActor
func canShowBanner(_ context: EvaluationContext) -> Bool {
    BannerEligibility().isSatisfiedBy(context)
}

let snapshot = EvaluationContext(counters: ["views": 2], flags: ["enabled": true])
print(canShowBanner(snapshot)) // true
```

## Testing with a fixed context

The examples above set values on the process-wide shared provider. To test the rule independently of that state, pass an explicit context. Append these checks to the combined example.

```swift
let rule = BannerEligibility()
let visible = EvaluationContext(counters: ["views": 1], flags: ["enabled": true])
let hidden = EvaluationContext(counters: ["views": 1], flags: ["enabled": false])
precondition(rule.isSatisfiedBy(visible))
precondition(!rule.isSatisfiedBy(hidden))
```

## Choosing a provider

`@AutoContext` takes no arguments. To use a separate provider, pass its context directly to the rule.

```swift
import SpecificationCore

let provider = DefaultContextProvider()
provider.setFlag("enabled", to: true)
let rule = PredicateSpec<EvaluationContext> { $0.flag(for: "enabled") }
print(rule.isSatisfiedBy(provider.currentContext())) // true
```

## See Also

- ``AutoContext()``
- <doc:SpecsMacro>
- ``AutoContextSpecification``
- ``DefaultContextProvider``
- ``EvaluationContext``
