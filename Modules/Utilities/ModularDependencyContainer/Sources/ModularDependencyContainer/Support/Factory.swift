//
//  Factory.swift
//  ModularDependencyContainer
//
//  Created by Stephane Magne
//

import Foundation

// MARK: - Factory

struct Factory: Sendable {
    
    let scope: RegistrationScope
    private let create: @Sendable (AnyFrozenContainer) throws -> any Sendable
    private let singletonCache: SingletonCache?  // Only non-nil for .singleton
    
    init(
        scope: RegistrationScope,
        factory: @escaping @Sendable (AnyFrozenContainer) throws -> any Sendable
    ) {
        self.scope = scope
        self.create = factory
        self.singletonCache = (scope == .singleton) ? SingletonCache() : nil
    }
    
    func resolve(in container: AnyFrozenContainer) throws -> any Sendable {
        switch scope {
        case .transient:
            return try create(container)
            
        case .singleton:
            return try singletonCache!.getOrCreate {
                try create(container)
            }
            
        case .scoped:
            // Caller (container) is responsible for scoped caching
            return try create(container)
        }
    }
}

// MARK: - Type-Erased Frozen Container

public struct AnyFrozenContainer: Sendable {
    private let _resolveErased: @Sendable (RegistrationKey) throws -> any Sendable
    private let _resolveInput: @Sendable (ObjectIdentifier) throws -> any Sendable
    private let _canResolve: @Sendable (RegistrationKey) -> Bool
    private let _findKeyedRegistrations: @Sendable (ObjectIdentifier) -> [String]
    private let _hasNonKeyedRegistration: @Sendable (ObjectIdentifier) -> Bool
    private let _diagnose: @Sendable (Int) -> String
    
    init<Marker>(_ container: DependencyContainer<Marker>) {
        _resolveErased = { try container.resolveErased(key: $0) }
        _resolveInput = { key in
            guard let value = container.inputs[key] else {
                throw DependencyError.inputNotFound("Input not found for key")
            }
            return value
        }
        _canResolve = { container.canResolve(key: $0) }
        _findKeyedRegistrations = { container.findKeyedRegistrations(for: $0) }
        _hasNonKeyedRegistration = { container.hasNonKeyedRegistration(for: $0) }
        _diagnose = { container.diagnose(level: $0) }
    }
    
    func resolveErased(key: RegistrationKey) throws -> any Sendable {
        try _resolveErased(key)
    }
    
    func canResolve(key: RegistrationKey) -> Bool {
        _canResolve(key)
    }
    
    func findKeyedRegistrations(for typeId: ObjectIdentifier) -> [String] {
        _findKeyedRegistrations(typeId)
    }
    
    func hasNonKeyedRegistration(for typeId: ObjectIdentifier) -> Bool {
        _hasNonKeyedRegistration(typeId)
    }
    
    func diagnose(level: Int) -> String {
        _diagnose(level)
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// MARK: - Typed Resolution on AnyFrozenContainer
// ═══════════════════════════════════════════════════════════════════════════

extension AnyFrozenContainer {
    
    public func resolve<T>(_ type: T.Type) throws -> T {
        let key = RegistrationKey(type: type)
        let resolved = try resolveErased(key: key)
        
        guard let typed = resolved as? T else {
            throw DependencyError.resolutionFailed(
                "Type mismatch: expected \(T.self), got \(Swift.type(of: resolved))"
            )
        }
        return typed
    }
    
    public func resolve<T, Key: Hashable>(_ type: T.Type, key: Key) throws -> T {
        let registrationKey = RegistrationKey(type: type, key: key)
        let resolved = try resolveErased(key: registrationKey)
        
        guard let typed = resolved as? T else {
            throw DependencyError.resolutionFailed(
                "Type mismatch: expected \(T.self), got \(Swift.type(of: resolved))"
            )
        }
        return typed
    }
    
    public func resolveInput<T>(_ type: T.Type) throws -> T {
        let key = ObjectIdentifier(type)
        let resolved = try _resolveInput(key)
        
        guard let typed = resolved as? T else {
            throw DependencyError.resolutionFailed(
                "Input type mismatch: expected \(T.self), got \(Swift.type(of: resolved))"
            )
        }
        return typed
    }
}
