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
