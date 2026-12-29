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
