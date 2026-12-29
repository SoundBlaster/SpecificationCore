import SpecificationCore
import XCTest

@specs(PredicateSpec<Int> { $0 > 0 })
public struct Positive: Specification {
    public typealias T = Int
}

private final class VisitLog {
    var visits: [Int] = []
    let rejectAt: Int?

    init(rejectAt: Int? = nil) {
        self.rejectAt = rejectAt
    }

    func check(_ index: Int) -> Bool {
        visits.append(index)
        return rejectAt != index
    }
}

private struct Check: Specification {
    let index: Int

    func isSatisfiedBy(_ candidate: VisitLog) -> Bool {
        candidate.check(index)
    }
}

@specs(Check(index: 1), PredicateSpec<VisitLog> { $0.check(2) }, Check(index: 3))
private struct OrderedChecks: Specification {
    typealias T = VisitLog
}

@AutoContext
public struct ManualGate: Specification {
    public typealias T = EvaluationContext

    public func isSatisfiedBy(_ candidate: T) -> Bool {
        candidate.event(for: "composition.enabled") != nil
    }
}

@AutoContext
@specs(MaxCountSpec(counterKey: "composition.views", limit: 3), ManualGate())
public struct AutoGate: Specification {
    public typealias T = EvaluationContext
}

@specs(ManualGate())
@AutoContext
private struct ReversedGate: SpecificationCore.Specification {
    typealias T = EvaluationContext
}

@AutoContext
private struct ExplicitGate: AutoContextSpecification {
    typealias T = EvaluationContext
    let required: Bool

    init() {
        required = true
    }

    func isSatisfiedBy(_ candidate: T) -> Bool {
        required
    }
}

final class SpecsMacroTests: XCTestCase {
    func testSingleSpecification() async throws {
        let positive = Positive()
        XCTAssertTrue(positive.isSatisfiedBy(1))
        XCTAssertFalse(positive.isSatisfiedBy(0))
        let result = try await positive.isSatisfiedByAsync(-1)
        XCTAssertFalse(result)
    }

    func testOrderedShortCircuit() {
        let checks = OrderedChecks()
        let success = VisitLog()
        XCTAssertTrue(checks.isSatisfiedBy(success))
        XCTAssertEqual(success.visits, [1, 2, 3])

        for index in 1 ... 3 {
            let failure = VisitLog(rejectAt: index)
            XCTAssertFalse(checks.isSatisfiedBy(failure))
            XCTAssertEqual(failure.visits, Array(1 ... index))
        }
    }

    func testManualSpecificationWithDefaultProvider() {
        func instantiate<S: AutoContextSpecification>(_ type: S.Type) -> S {
            S()
        }
        let gate = instantiate(ManualGate.self)
        let provider: ManualGate.Provider = ManualGate.contextProvider
        XCTAssertTrue(provider === DefaultContextProvider.shared)
        XCTAssertFalse(gate.isSatisfiedBy(EvaluationContext()))
        XCTAssertTrue(gate.isSatisfiedBy(EvaluationContext(events: ["composition.enabled": Date()])))
        XCTAssertTrue(ExplicitGate().required)
    }

    func testCombinedMacrosReadCurrentProviderInEitherOrder() async throws {
        let gate = AutoGate()
        let reversed = ReversedGate()
        @Satisfies(using: gate) var allowed: Bool

        let provider = AutoGate.contextProvider
        let key = "composition.enabled"
        let previous = provider.getEvent(key)
        defer {
            if let previous {
                provider.recordEvent(key, at: previous)
            } else {
                provider.removeEvent(key)
            }
        }

        provider.removeEvent(key)
        for enabled in [false, true] {
            if enabled { provider.recordEvent(key) }
            let result = try await gate.isSatisfied
            let reversedResult = try await reversed.isSatisfied
            XCTAssertEqual(result, enabled)
            XCTAssertEqual(reversedResult, enabled)
            XCTAssertEqual(allowed, enabled)
        }

        let atLimit = EvaluationContext(counters: ["composition.views": 3], events: [key: Date()])
        XCTAssertFalse(gate.isSatisfiedBy(atLimit))
    }
}
