//
//  DependencyContainer.swift
//  Modules
//
//  Created by Stephane Magne
//

import Foundation

// MARK: - Dependency Container (Frozen, Immutable)

public struct DependencyContainer<Marker>: Sendable {
    
    // All storage is immutable
    let factories: [RegistrationKey: Factory]
    let scopedFactories: [RegistrationKey: Factory]
    let metadata: [RegistrationKey: RegistrationMetadata]
    let inputs: [ObjectIdentifier: any Sendable]
    let parent: AnyFrozenContainer?
    
    // Scoped cache is the one mutable element—justified and minimal
    let scopedCache: ScopedCache
    
    // No public initializer—only created by Builder.freeze()
    init(
        factories: [RegistrationKey: Factory],
        scopedFactories: [RegistrationKey: Factory],
        metadata: [RegistrationKey: RegistrationMetadata],
        inputs: [ObjectIdentifier: any Sendable],
        parent: AnyFrozenContainer?
    ) {
        self.factories = factories
        self.scopedFactories = scopedFactories
        self.metadata = metadata
        self.inputs = inputs
        self.parent = parent
        self.scopedCache = ScopedCache()
    }
    
    // MARK: - Resolution (Public API)
    
    public func resolve<T>(_ type: T.Type) throws -> T {
        let key = RegistrationKey(type: type)
        return try resolve(key: key, type: type, keyDescription: nil)
    }
    
    public func resolve<T, Key: Hashable>(_ type: T.Type, key: Key) throws -> T {
        let registrationKey = RegistrationKey(type: type, key: key)
        let keyDescription = "\(String(describing: Key.self)).\(key)"
        return try resolve(key: registrationKey, type: type, keyDescription: keyDescription)
    }
    
    public func resolveInput<T>(_ type: T.Type) throws -> T {
        let key = ObjectIdentifier(type)
        guard let value = inputs[key], let typed = value as? T else {
            throw DependencyError.inputNotFound(String(describing: type))
        }
        return typed
    }
    
    // MARK: - Resolution (Internal)
    
    private func resolve<T>(key: RegistrationKey, type: T.Type, keyDescription: String?) throws -> T {
        do {
            let resolved = try resolveAny(key: key)

            guard let typed = resolved as? T else {
                throw DependencyError.resolutionFailed(
                    "Type mismatch: expected \(T.self), got \(Swift.type(of: resolved))"
                )
            }
            return typed
        } catch DependencyError.resolutionFailed(let message) {
            // Enrich the error message with type information if it's a generic "not found" error
            throw DependencyError.resolutionFailed(
                buildResolutionErrorMessage(for: key, typeDescription: String(describing: T.self))
            )
        }
    }

    private func resolveAny(key: RegistrationKey) throws -> any Sendable {
        // 1. Check local transient/singleton factories
        if let factory = factories[key] {
            return try factory.resolve(in: AnyFrozenContainer(self))
        }

        // 2. Check local scoped factories (with caching)
        if let factory = scopedFactories[key] {
            return try scopedCache.getOrCreate(key: key) {
                try factory.resolve(in: AnyFrozenContainer(self))
            }
        }

        // 3. Walk up parent chain
        if let parent {
            return try parent.resolveErased(key: key)
        }

        // 4. Not found
        throw DependencyError.resolutionFailed(buildResolutionErrorMessage(for: key))
    }

    // MARK: - Child Building
    
    public func buildChild<T: DependencyRequirements>(_ type: T.Type) -> T {
        var builder = DependencyBuilder<T>(parent: AnyFrozenContainer(self), inputs: inputs)
        
        T.registerDependencies(in: &builder)
        
        let childContainer = builder.freeze(
            requirements: T.requirements,
            inputRequirements: T.inputRequirements
        )
        
        return T(childContainer)
    }
    
    /// Builds a child with a configuration closure for providing inputs.
    public func buildChild<T: DependencyRequirements>(
        _ type: T.Type,
        configure: (inout DependencyBuilder<T>) -> Void
    ) -> T {
        var builder = DependencyBuilder<T>(parent: AnyFrozenContainer(self), inputs: inputs)
        
        configure(&builder)
        T.registerDependencies(in: &builder)
        
        let childContainer = builder.freeze(
            requirements: T.requirements,
            inputRequirements: T.inputRequirements
        )
        
        return T(childContainer)
    }

    public func newScope() -> DependencyContainer<Marker> {
        DependencyContainer(
            factories: factories,
            scopedFactories: scopedFactories,
            metadata: metadata,
            inputs: inputs,
            parent: parent
        )
    }

    // MARK: - Helpers (for type erasure)
    
    func resolveErased(key: RegistrationKey) throws -> any Sendable {
        try resolveAny(key: key)
    }
    
    func canResolve(key: RegistrationKey) -> Bool {
        if factories[key] != nil { return true }
        if scopedFactories[key] != nil { return true }
        return parent?.canResolve(key: key) ?? false
    }
    
    func findKeyedRegistrations(for typeId: ObjectIdentifier) -> [String] {
        var descriptions: [String] = []
        
        for (key, meta) in metadata {
            if key.typeId == typeId && key.isKeyed, let desc = meta.keyDescription {
                descriptions.append(desc)
            }
        }
        
        if let parent {
            descriptions.append(contentsOf: parent.findKeyedRegistrations(for: typeId))
        }
        
        return descriptions
    }
    
    func hasNonKeyedRegistration(for typeId: ObjectIdentifier) -> Bool {
        let hasLocal = factories.keys.contains { $0.typeId == typeId && !$0.isKeyed } ||
        scopedFactories.keys.contains { $0.typeId == typeId && !$0.isKeyed }
        
        if hasLocal { return true }
        return parent?.hasNonKeyedRegistration(for: typeId) ?? false
    }
    
    // MARK: - Diagnostics
    
    public func diagnose() -> String {
        diagnose(level: 0)
    }
    
    func diagnose(level: Int) -> String {
        var output = ""
        let indent = String(repeating: "  ", count: level)
        
        if let parent {
            output += parent.diagnose(level: level)
        }
        
        let markerName = String(describing: Marker.self)
        output += "\n\(indent)▶︎ \(markerName) Container\n"
        
        let allMetadata = metadata.sorted { $0.value.line < $1.value.line }
        
        for (_, meta) in allMetadata {
            let fileName = URL(fileURLWithPath: meta.file).lastPathComponent
            let keyPart = meta.keyDescription.map { "(key: \($0)) " } ?? ""
            output += "\(indent)  ├─ \(meta.scope.rawValue): \(meta.typeDescription) \(keyPart)@ \(fileName):\(meta.line)\n"
        }
        
        return output
    }

    // Two overloads of buildResolutionErrorMessage
    private func buildResolutionErrorMessage(for key: RegistrationKey) -> String {
        buildResolutionErrorMessage(for: key, typeDescription: nil)
    }

    private func buildResolutionErrorMessage(for key: RegistrationKey, typeDescription: String?) -> String {
        let typeId = key.typeId
        let keyedRegistrations = findKeyedRegistrations(for: typeId)
        let hasNonKeyed = hasNonKeyedRegistration(for: typeId)

        let keyDesc = key.isKeyed ? "keyed" : "nil"
        let typePart = typeDescription ?? "unknown type"
        var message = "No registration found for \(typePart) (key: \(keyDesc))."

        var available: [String] = []
        if hasNonKeyed { available.append("(no key)") }
        available.append(contentsOf: keyedRegistrations)

        if !available.isEmpty {
            let count = available.count
            message += " However, there \(count == 1 ? "is" : "are") \(count) registration\(count == 1 ? "" : "s"): \(available.joined(separator: ", "))"
        }

        return message
    }}

// MARK: - App Root Marker

public enum AppRoot {}

/*
**Key points:**

- All stored properties are `let` except `scopedCache`, which is a reference to a lock-protected cache
- The struct itself is truly `Sendable`—no `@unchecked` needed at this level
- Resolution walks: local factories → local scoped (with cache) → parent chain
- Two `buildChild` overloads: simple one for no inputs, configured one for providing inputs
- `diagnose()` preserved for debugging

**The resolution flow:**

                   ┌─────────────────────────┐
                   │     Resolve<T>(key)     │
                   └─────────────┬───────────┘
                                 │
         ┌───────────────────────┴────────────────────────┐
         │                                                │
  Transient check                                  Singleton check
 (factories[key]?)                        (factories[key] & SingletonCache)
         │                                                │
         ▼                                                ▼
┌──────────────────────┐                     ┌──────────────────────────────┐
│ Call factory()       │                     │ SingletonCache.getOrCreate() │
│ return new instance  │                     │ - Lock acquired              │
└──────────────────────┘                     │ - If exists, return cached   │
                                             │ - Else, call factory()       │
                                             │ - Store in cache             │
                                             └──────────────────────────────┘
                                                          │
                                                          ▼
                                               Return singleton instance
                                                          │
                                                          ▼
                                             If not found locally, check parent
                                                          │
        ┌─────────────────────────────────────────────────┴───────────────────────────┐
        │                                                                             │
   Scoped check                                                                Parent fallback
  (scopedFactories[key]?)                                               (AnyFrozenContainer.resolveErased)
        │                                                                             │
        ▼                                                                             ▼
┌────────────────────────┐                                            ┌───────────────────────────────┐
│ ScopedCache.getOrCreate│                                            │ Parent container repeat same  │
│ - Lock acquired        │                                            │ flow: Transient → Singleton   │
│ - If exists, return    │                                            │ → Scoped → Parent…            │
│ - Else, call factory() │                                            └───────────────────────────────┘
│ - Store in cache       │
└────────────────────────┘
        │
        ▼
Return scoped instance

 */

