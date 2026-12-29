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
