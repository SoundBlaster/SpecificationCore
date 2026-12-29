/// Combines synchronous specifications in order, stopping at the first failure.
/// Attach to a `Specification` struct with an explicit `typealias T`.
@attached(member, names: named(composite), named(init), named(isSatisfiedBy), named(isSatisfiedByAsync))
public macro specs(_ first: any Specification, _ others: any Specification...) =
    #externalMacro(module: "SpecificationCoreMacros", type: "SpecsMacro")

/// Supplies the shared default provider to an `EvaluationContext` specification.
/// Combine with `@specs` to evaluate the composite with `try await spec.isSatisfied`.
@attached(member, names: named(Provider), named(contextProvider), named(init), named(isSatisfied))
@attached(extension, conformances: AutoContextSpecification)
public macro AutoContext() =
    #externalMacro(module: "SpecificationCoreMacros", type: "AutoContextMacro")
