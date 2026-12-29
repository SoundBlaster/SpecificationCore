import SpecificationCore

@specs(MaxCountSpec(counterKey: "views", limit: 3))
struct ViewLimit: Specification {
    typealias T = EvaluationContext
}

let rule = ViewLimit()
print(rule.isSatisfiedBy(EvaluationContext(counters: ["views": 2]))) // true
print(rule.isSatisfiedBy(EvaluationContext(counters: ["views": 3]))) // false
