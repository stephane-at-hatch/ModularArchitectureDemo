//
//  DependencyBuilder.swift
//  ModularDependencyContainer
//
//  Created by Stephane Magne on 2026-01-05.
//

import Foundation

public enum RootDependencyBuilder {
    public static func buildChild<T: DependencyRequirements>(_ type: T.Type) -> T {
        var dependencyBuilder = DependencyBuilder<AppRoot>()
        let dependencyContainer = dependencyBuilder.freeze()
        return dependencyContainer.buildChild(T.self)
    }
}

// MARK: - Dependency Builder (Mutable, Non-Sendable)

/// Mutable builder for constructing dependency graphs.
/// NOT Sendable—cannot cross concurrency boundaries. This is the safety mechanism.
public struct DependencyBuilder<Marker> {
    
    private var factories: [RegistrationKey: Factory] = [:]
    private var scopedFactories: [RegistrationKey: Factory] = [:]
    private var metadata: [RegistrationKey: RegistrationMetadata] = [:]
    private var inputs: [ObjectIdentifier: any Sendable]
    private let parent: AnyFrozenContainer?
    
    // MARK: - Initialization
    
    /// Creates a root builder (no parent).
    public init() where Marker == AppRoot {
        self.parent = nil
        self.inputs = [:]
    }
    
    /// Creates a child builder with a frozen parent.
    public init(parent: AnyFrozenContainer, inputs: [ObjectIdentifier: any Sendable] = [:]) {
        self.parent = parent
        self.inputs = inputs
    }
    
    // MARK: - Input Management
    
    public mutating func provideInput<T: Sendable>(_ type: T.Type, _ value: T) {
        inputs[ObjectIdentifier(type)] = value
    }
    
    // MARK: - Registration (Type-Only)
    
    public mutating func registerInstance<T: Sendable>(
        _ type: T.Type,
        override: Bool = false,
        file: String = #file,
        line: Int = #line,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        let key = RegistrationKey(type: type)
        try register(
            key: key,
            type: type,
            scope: .transient,
            keyDescription: nil,
            override: override,
            file: file,
            line: line,
            factory: factory
        )
    }
    
    public mutating func registerSingleton<T: Sendable>(
        _ type: T.Type,
        override: Bool = false,
        file: String = #file,
        line: Int = #line,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        let key = RegistrationKey(type: type)
        try register(
            key: key,
            type: type,
            scope: .singleton,
            keyDescription: nil,
            override: override,
            file: file,
            line: line,
            factory: factory
        )
    }
    
    public mutating func registerScoped<T: Sendable>(
        _ type: T.Type,
        override: Bool = false,
        file: String = #file,
        line: Int = #line,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        let key = RegistrationKey(type: type)
        try registerScoped(
            key: key,
            type: type,
            keyDescription: nil,
            override: override,
            file: file,
            line: line,
            factory: factory
        )
    }
    
    // MARK: - Registration (Keyed)
    
    public mutating func registerInstance<T: Sendable, Key: Hashable>(
        _ type: T.Type,
        key: Key,
        override: Bool = false,
        file: String = #file,
        line: Int = #line,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        let registrationKey = RegistrationKey(type: type, key: key)
        let keyDescription = "\(String(describing: Key.self)).\(key)"
        try register(
            key: registrationKey,
            type: type,
            scope: .transient,
            keyDescription: keyDescription,
            override: override,
            file: file,
            line: line,
            factory: factory
        )
    }
    
    public mutating func registerSingleton<T: Sendable, Key: Hashable>(
        _ type: T.Type,
        key: Key,
        override: Bool = false,
        file: String = #file,
        line: Int = #line,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        let registrationKey = RegistrationKey(type: type, key: key)
        let keyDescription = "\(String(describing: Key.self)).\(key)"
        try register(
            key: registrationKey,
            type: type,
            scope: .singleton,
            keyDescription: keyDescription,
            override: override,
            file: file,
            line: line,
            factory: factory
        )
    }
    
    public mutating func registerScoped<T: Sendable, Key: Hashable>(
        _ type: T.Type,
        key: Key,
        override: Bool = false,
        file: String = #file,
        line: Int = #line,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        let registrationKey = RegistrationKey(type: type, key: key)
        let keyDescription = "\(String(describing: Key.self)).\(key)"
        try registerScoped(
            key: registrationKey,
            type: type,
            keyDescription: keyDescription,
            override: override,
            file: file,
            line: line,
            factory: factory
        )
    }
    
    // MARK: - Registration (Internal)
    
    private mutating func register<T: Sendable>(
        key: RegistrationKey,
        type: T.Type,
        scope: RegistrationScope,
        keyDescription: String?,
        override: Bool,
        file: String,
        line: Int,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        // Check for existing registration
        if factories[key] != nil, !override {
            let keyDesc = keyDescription ?? "type-only"
            throw DependencyError.registrationExists(
                "Dependency \(type) with key \(keyDesc) already registered. Use override: true to replace."
            )
        }
        
        // Check for shadowing parent
        if factories[key] == nil, parent?.canResolve(key: key) ?? false, !override {
#if DEBUG
            let keyDesc = keyDescription ?? "type-only"
            assertionFailure("""
            ⚠️ Dependency Shadowing Detected ⚠️
            Type: \(type) (key: \(keyDesc))
            Parent already provides this dependency.
            To use the parent's version, remove this registration.
            To replace it, set override: true.
            """)
#endif
        }
        
        // Type-erase the factory
        let erasedFactory: @Sendable (AnyFrozenContainer) throws -> any Sendable = { container in
            try factory(container)
        }
        
        factories[key] = Factory(scope: scope, factory: erasedFactory)
        metadata[key] = RegistrationMetadata(
            typeDescription: String(describing: T.self),
            scope: scope,
            file: file,
            line: line,
            keyDescription: keyDescription
        )
    }
    
    private mutating func registerScoped<T: Sendable>(
        key: RegistrationKey,
        type: T.Type,
        keyDescription: String?,
        override: Bool,
        file: String,
        line: Int,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> T
    ) throws {
        if scopedFactories[key] != nil, !override {
            let keyDesc = keyDescription ?? "type-only"
            throw DependencyError.registrationExists(
                "Scoped dependency \(type) with key \(keyDesc) already registered. Use override: true to replace."
            )
        }
        
        let erasedFactory: @Sendable (AnyFrozenContainer) throws -> any Sendable = { container in
            try factory(container)
        }
        
        scopedFactories[key] = Factory(scope: .scoped, factory: erasedFactory)
        metadata[key] = RegistrationMetadata(
            typeDescription: String(describing: T.self),
            scope: .scoped,
            file: file,
            line: line,
            keyDescription: keyDescription
        )
    }
    
    // MARK: - Freezing
    
    public mutating func freeze(
        requirements: [Requirement] = [],
        inputRequirements: [InputRequirement] = []
    ) -> DependencyContainer<Marker> {
        validateInputRequirements(inputRequirements)
        validateRequirements(requirements)
        
        return DependencyContainer(
            factories: factories,
            scopedFactories: scopedFactories,
            metadata: metadata,
            inputs: inputs,
            parent: parent
        )
    }
    
    // MARK: - Validation
    
    private func validateInputRequirements(_ inputRequirements: [InputRequirement]) {
        let missing = inputRequirements.filter { req in
            inputs[req.typeId] == nil
        }
        
        if !missing.isEmpty {
            let descriptions = missing.map { $0.description }
            let missingList = descriptions.joined(separator: ", ")
            fatalError("""
                Missing inputs: \(missingList)
                
                Ensure provideInput(Type.self, value) is called BEFORE buildChild().
                """)
        }
    }
    
    private func validateRequirements(_ requirements: [Requirement]) {
        let missing = requirements.filter { req in
            !req.isOptional && !canResolve(key: req.key)
        }
        
        if !missing.isEmpty {
            let descriptions = missing.map { buildMissingDependencyMessage(for: $0) }
            fatalError(DependencyError.missingDependencies(descriptions).description)
        }
    }
    
    private func canResolve(key: RegistrationKey) -> Bool {
        if factories[key] != nil { return true }
        if scopedFactories[key] != nil { return true }
        return parent?.canResolve(key: key) ?? false
    }
    
    private func buildMissingDependencyMessage(for requirement: Requirement) -> String {
        let typeId = requirement.key.typeId
        var keyedRegistrations: [String] = []
        var hasNonKeyed = false
        
        // Check local
        for (key, meta) in metadata {
            if key.typeId == typeId {
                if key.isKeyed, let desc = meta.keyDescription {
                    keyedRegistrations.append(desc)
                } else {
                    hasNonKeyed = true
                }
            }
        }
        
        // Check parent
        if let parent {
            keyedRegistrations.append(contentsOf: parent.findKeyedRegistrations(for: typeId))
            if parent.hasNonKeyedRegistration(for: typeId) {
                hasNonKeyed = true
            }
        }
        
        var message = requirement.description
        
        var availableRegistrations: [String] = []
        if hasNonKeyed {
            availableRegistrations.append("(no key)")
        }
        availableRegistrations.append(contentsOf: keyedRegistrations)
        
        if !availableRegistrations.isEmpty {
            let registrations = availableRegistrations.joined(separator: ", ")
            message += ". Available registrations: \(registrations)"
        }
        
        return message
    }
}

// MARK: - Root Builder Extension

extension DependencyBuilder where Marker == AppRoot {
    /// Freezes a root builder into an immutable container.
    public mutating func freeze() -> DependencyContainer<AppRoot> {
        freeze(requirements: [], inputRequirements: [])
    }
}
