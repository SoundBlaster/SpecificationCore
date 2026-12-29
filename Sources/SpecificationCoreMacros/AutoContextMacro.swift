import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// Supplies the default provider and the conformance that binds its context to T.
public struct AutoContextMacro: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        // Validate the target before generating provider members.
        guard let structure = declaration.as(StructDeclSyntax.self) else {
            throw MacroExpansionErrorMessage("@AutoContext requires a specification struct.")
        }

        let access = structure.witnessAccess
        var members: [DeclSyntax] = [
            "\(raw: access)typealias Provider = SpecificationCore.DefaultContextProvider",
            """
            \(raw: access)static var contextProvider: Provider {
                SpecificationCore.DefaultContextProvider.shared
            }
            """
        ]

        let hasSpecs = structure.attributes.contains { element in
            guard case let .attribute(attribute) = element else { return false }
            let name = attribute.attributeName.trimmedDescription
            return name == "specs" || name == "SpecificationCore.specs"
        }
        if hasSpecs {
            members.append("""
            \(raw: access)var isSatisfied: Bool {
                get async throws {
                    let candidate = try await Self.contextProvider.currentContextAsync()
                    return isSatisfiedBy(candidate)
                }
            }
            """)
        } else if !structure.memberBlock.members.contains(where: { $0.decl.is(InitializerDeclSyntax.self) }) {
            members.append("\(raw: access)init() {}")
        }
        return members
    }
}

extension AutoContextMacro: ExtensionMacro {
    public static func expansion(
        of node: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [ExtensionDeclSyntax] {
        guard declaration.is(StructDeclSyntax.self), !protocols.isEmpty else { return [] }
        return try [ExtensionDeclSyntax("extension \(type): SpecificationCore.AutoContextSpecification {}")]
    }
}
