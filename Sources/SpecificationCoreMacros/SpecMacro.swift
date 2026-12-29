import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension StructDeclSyntax {
    var witnessAccess: String {
        if modifiers.contains(where: { $0.name.text == "public" }) { return "public " }
        if modifiers.contains(where: { $0.name.text == "package" }) { return "package " }
        return ""
    }

    func declaresConformance(to name: String) -> Bool {
        inheritanceClause?.inheritedTypes.contains {
            $0.type.trimmedDescription == name || $0.type.trimmedDescription == "SpecificationCore.\(name)"
        } == true
    }
}

/// Generates the stored AND chain and evaluation witnesses of a specification.
public struct SpecsMacro: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // Use the first argument as the base of the AND chain.
        guard let arguments = node.arguments?.as(LabeledExprListSyntax.self), let first = arguments.first else {
            throw MacroExpansionErrorMessage("@specs requires at least one specification.")
        }
        guard let structure = declaration.as(StructDeclSyntax.self),
              structure.declaresConformance(to: "Specification")
              || structure.declaresConformance(to: "AutoContextSpecification")
        else {
            throw MacroExpansionErrorMessage("@specs requires a struct declaring Specification conformance.")
        }
        guard structure.memberBlock.members.contains(where: {
            $0.decl.as(TypeAliasDeclSyntax.self)?.name.text == "T"
        }) else {
            throw MacroExpansionErrorMessage("@specs requires an explicit typealias T for the candidate type.")
        }

        let access = structure.witnessAccess
        let chain = arguments.dropFirst().reduce(first.expression.trimmed) { left, right in
            ExprSyntax("(\(left)).and(\(right.expression.trimmed))")
        }

        return [
            "private let composite: SpecificationCore.AnySpecification<T>",
            """
            \(raw: access)init() {
                self.composite = SpecificationCore.AnySpecification<T>(\(chain))
            }
            """,
            """
            \(raw: access)func isSatisfiedBy(_ candidate: T) -> Bool {
                composite.isSatisfiedBy(candidate)
            }
            """,
            """
            \(raw: access)func isSatisfiedByAsync(_ candidate: T) async throws -> Bool {
                isSatisfiedBy(candidate)
            }
            """
        ]
    }
}
