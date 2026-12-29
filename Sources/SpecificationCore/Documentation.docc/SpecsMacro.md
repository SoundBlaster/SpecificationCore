# @specs Macro

Combine synchronous specifications into a named rule that passes when all its conditions hold.

## Quick Example

Import `SpecificationCore` in a Swift executable. The following rule allows a banner while the view count is below three. The limit is exclusive.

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

The first context satisfies both conditions. The second reaches the limit. In the third, the flag defaults to `false`, so evaluation stops before the count check. The rule reads the counter. The caller records each view.

## How @specs Works

Attach `@specs` to a struct that declares conformance to ``Specification`` and defines `typealias T` for the candidate. Pass one or more synchronous specification instances that accept that candidate. For example, ``PredicateSpec`` turns the flag check into a specification. If you use a domain type such as `FeatureFlagSpec`, define it in your app.

The generated `init()` builds the chain in argument order with `.and(_:)` and stores it in a private ``AnySpecification``. Each call to `isSatisfiedBy(_:)` evaluates the stored chain against the supplied candidate. Evaluation stops at the first failure. The generated `isSatisfiedByAsync(_:)` calls the same synchronous rule.

### One condition

A single specification is enough. This example checks the boundary with explicit inputs.

```swift
import SpecificationCore

@specs(MaxCountSpec(counterKey: "views", limit: 3))
struct ViewLimit: Specification {
    typealias T = EvaluationContext
}

let rule = ViewLimit()
print(rule.isSatisfiedBy(EvaluationContext(counters: ["views": 2]))) // true
print(rule.isSatisfiedBy(EvaluationContext(counters: ["views": 3]))) // false
```

### Manual composition

Use `.and(_:)` directly when the limit or the set of rules depends on runtime configuration. This expression constructs the same two checks as the first example.

```swift
import SpecificationCore

let enabled = PredicateSpec<EvaluationContext> { $0.flag(for: "enabled") }
let limit = MaxCountSpec(counterKey: "views", limit: 3)
let rule = enabled.and(limit)
let context = EvaluationContext(counters: ["views": 2], flags: ["enabled": true])
print(rule.isSatisfiedBy(context)) // true
```

## Combining with @AutoContext

For a rule whose `T` is ``EvaluationContext``, add `@AutoContext` to read the shared provider on each access to `try await rule.isSatisfied`. See <doc:AutoContextMacro> for a complete example. You can still pass a fixed context to `isSatisfiedBy(_:)` in tests.

## Validation and Diagnostics

- Pass an instance such as `MaxCountSpec(counterKey: "views", limit: 3)`. A type name alone does not create a specification.
- Match the candidate type of every argument to `T`. For example, `PredicateSpec<Int>` expects an integer and cannot evaluate an `EvaluationContext`.
- Reserve `composite`, `init()`, `isSatisfiedBy(_:)`, and `isSatisfiedByAsync(_:)` for the macro. Initialize any additional stored properties at their declarations.
- Use ``AsyncSpecification`` separately for checks that require suspension.

## See Also

- ``specs(_:_:)``
- <doc:AutoContextMacro>
- ``Specification``
- ``AnySpecification``
- ``EvaluationContext``
