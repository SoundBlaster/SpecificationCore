#if Tracing
    import SpecificationCore
    import SpecificationTrace
    import XCTest

    final class SharedTraceTests: XCTestCase {
        func testMixedImportsShareOneTimeline() throws {
            let timeline: SpecificationTrace.SpecificationTraceTimeline = SpecificationCore.SpecificationTraceTimeline()
            let recorder = SpecificationTraceRecorder(timeline: timeline)
            let before: SpecificationCore.SpecificationTracePosition = timeline.mark()
            let evaluation = SpecificationTraceRuntime.evaluateWithReference(
                AlwaysTrueSpec<Int>(), 0, recordingTo: recorder
            )
            XCTAssertTrue(evaluation.result)
            XCTAssertEqual(evaluation.reference, .lost(.disabled))
            let start: SpecificationTrace
                .SpecificationTracePosition = try XCTUnwrap(recorder.events.first?.startPosition)
            XCTAssertEqual(start.sequence, before.sequence + 1)
        }

        func testReferenceNamesExecutedRootDespiteAnotherEqualResult() throws {
            let invocation = TraceSession().invocation()
            let recorder = SpecificationTraceRecorder(invocation: invocation)
            let policy = AlwaysFalseSpec<Int>().and(AlwaysTrueSpec<Int>())
            let first = SpecificationTraceRuntime.evaluateWithReference(policy, 1, recordingTo: recorder, site: 42)
            let second = SpecificationTraceRuntime.evaluateWithReference(policy, 1, recordingTo: recorder, site: 43)
            XCTAssertFalse(first.result)
            XCTAssertFalse(second.result)
            guard case let .recorded(origin) = first.reference else {
                return XCTFail("Expected a root completion")
            }
            let rootID = origin.identity
            XCTAssertNotEqual(first.reference, second.reference)
            let records = invocation.snapshot().records
            let root = try XCTUnwrap(records.first { $0.identity == rootID })
            XCTAssertEqual(root.site, 42)
            XCTAssertEqual(root.kind, .completed)
            XCTAssertEqual(root.category, SpecificationRuleCategory.unsatisfied.rawValue)
            XCTAssertNil(root.parent)
            let skipped = try XCTUnwrap(records.first { $0.identity.is(SpecificationSkippedRuleStage.self) })
            XCTAssertEqual(skipped.kind, .point)
            XCTAssertEqual(skipped.category, SpecificationRuleCategory.skipped.rawValue)
            XCTAssertNotNil(skipped.parent)
            XCTAssertNotEqual(root.identity, skipped.identity)

            let events = recorder.events
            XCTAssertEqual(records.count, events.count)
            for (record, event) in zip(records, events) {
                XCTAssertEqual(record.start, event.startPosition)
                XCTAssertEqual(record.end, event.completionPosition)
                XCTAssertEqual(
                    record.parent,
                    events.firstIndex { $0.id == event.parentID }.map { records[$0].identity }
                )
            }
        }

        func testConcurrentEqualResultsKeepDistinctRuleSites() async throws {
            let invocation = TraceSession().invocation()
            let recorder = SpecificationTraceRecorder(invocation: invocation)
            let expectedSites = Set<UInt64>(1 ... 16)
            let references = try await withThrowingTaskGroup(of: (UInt64, TraceIdentity).self) { group in
                for site in expectedSites {
                    group.addTask {
                        let rule = AnyAsyncSpecification<Int> { _ in
                            await Task.yield()
                            return false
                        }
                        let evaluation = try await SpecificationTraceRuntime.evaluateAsyncWithReference(
                            rule, 1, recordingTo: recorder, site: site
                        )
                        guard !evaluation.result, case let .recorded(completion) = evaluation.reference else {
                            throw TraceTestFailure.missingExecution
                        }
                        return (site, completion.identity)
                    }
                }

                var bySite: [UInt64: TraceIdentity] = [:]
                for try await (site, identity) in group {
                    bySite[site] = identity
                }
                return bySite
            }
            let roots = invocation.snapshot().records.filter { $0.parent == nil }
            XCTAssertEqual(Set(roots.map(\.site)), expectedSites)
            XCTAssertEqual(roots.count, references.count)
            for root in roots {
                XCTAssertEqual(root.identity, references[root.site])
                XCTAssertEqual(root.category, SpecificationRuleCategory.unsatisfied.rawValue)
            }
        }

        private enum TraceTestFailure: Error { case missingExecution }

        func testSuppressionAndLossPreserveBusinessCalls() {
            let session = TraceSession(capacity: 0)
            let recorder = SpecificationTraceRecorder(invocation: session.invocation())
            var calls = 0
            let rule = AnySpecification<Int> { value in
                calls += 1
                return value == 1
            }
            let suppressed = SpecificationTraceRuntime.withoutRecording {
                SpecificationTraceRuntime.evaluateWithReference(rule, 1, recordingTo: recorder)
            }
            let excluded = SpecificationTraceRuntime.evaluateWithReference(
                rule.withoutTracing(),
                1,
                recordingTo: recorder
            )
            XCTAssertTrue(suppressed.result)
            XCTAssertTrue(excluded.result)
            XCTAssertEqual(excluded.reference, .lost(.disabled))
            XCTAssertEqual(suppressed.reference, .lost(.disabled))
            XCTAssertTrue(recorder.events.isEmpty)
            XCTAssertEqual(session.snapshot().lossCount, 0)

            let full = SpecificationTraceRuntime.evaluateWithReference(rule, 1, recordingTo: recorder)
            XCTAssertTrue(full.result)
            XCTAssertEqual(full.reference, .lost(.capacity))
            XCTAssertGreaterThan(session.snapshot().lossCount, 0)
            XCTAssertFalse(recorder.events.isEmpty)
            let frozen = session.close()
            let late = SpecificationTraceRuntime.evaluateWithReference(rule, 1, recordingTo: recorder)
            XCTAssertTrue(late.result)
            XCTAssertEqual(late.reference, .lost(.closed))
            XCTAssertEqual(session.snapshot(), frozen)
            XCTAssertEqual(calls, 4)
        }

        func testAsyncRuleReturnsItsOwnCompletionOrReportsLossAfterClose() async throws {
            let session = TraceSession()
            let invocation = session.invocation()
            let recorder = SpecificationTraceRecorder(invocation: invocation)
            let allowed = AnyAsyncSpecification<Int> { _ in
                await Task.yield()
                return true
            }
            let evaluation = try await SpecificationTraceRuntime.evaluateAsyncWithReference(
                allowed, 1, recordingTo: recorder, site: 15
            )
            XCTAssertTrue(evaluation.result)
            guard case let .recorded(origin) = evaluation.reference else {
                return XCTFail("Expected a root completion")
            }
            let root = try XCTUnwrap(invocation.snapshot().records.first { $0.identity == origin.identity })
            XCTAssertEqual(root.site, 15)
            XCTAssertEqual(root.category, SpecificationRuleCategory.satisfied.rawValue)

            let closeDuringEvaluation = AnyAsyncSpecification<Int> { _ in
                session.close()
                return true
            }
            let interrupted = try await SpecificationTraceRuntime.evaluateAsyncWithReference(
                closeDuringEvaluation, 1, recordingTo: recorder, site: 16
            )
            XCTAssertTrue(interrupted.result)
            XCTAssertEqual(interrupted.reference, .lost(.closed))
            let pending = try XCTUnwrap(invocation.snapshot().records.first { $0.site == 16 })
            XCTAssertEqual(pending.kind, .open)
            XCTAssertNil(pending.end)
        }

        func testAsyncFailureHasOnlyCategoricalDetailsInSharedView() async throws {
            enum PrivateFailure: Error { case rejected }
            let invocation = TraceSession().invocation()
            let recorder = SpecificationTraceRecorder(invocation: invocation)
            let rule = AnyAsyncSpecification<Int> { _ in throw PrivateFailure.rejected }.tracedAsync("private.label")
            do {
                _ = try await SpecificationTraceRuntime.evaluateAsyncWithReference(rule, 0, recordingTo: recorder)
                XCTFail("Expected rejection")
            } catch PrivateFailure.rejected {
                let snapshot = invocation.snapshot()
                XCTAssertFalse(snapshot.records.isEmpty)
                XCTAssertTrue(snapshot.records.allSatisfy { $0.category == SpecificationRuleCategory.failed.rawValue })
                XCTAssertTrue(recorder.events.contains { $0.name == "private.label" })
                XCTAssertFalse(String(reflecting: snapshot).contains("private.label"))
                XCTAssertFalse(String(reflecting: snapshot).contains("PrivateFailure"))
            }
        }
    }
#endif
