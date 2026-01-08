//
//  Depndencies.swift
//  Modules
//
//  Created by Stephane Magne
//

// MARK: - Dependency Requirements Protocol

/// Protocol for declaring a module's dependency requirements.
///
/// Two-phase design:
/// 1. **Registration phase** (static): `registerDependencies(in:)` mutates a builder
/// 2. **Usage phase** (instance): `init(_:)` receives a frozen container
public protocol DependencyRequirements: Sendable {
    
    /// The dependencies this module requires from its parent.
    static var requirements: [Requirement] { get }
    
    /// The inputs this module requires (runtime configuration).
    static var inputRequirements: [InputRequirement] { get }
    
    /// Registers this module's dependencies into the builder.
    /// Called during build phase, before freezing.
    static func registerDependencies(in builder: inout DependencyBuilder<Self>)
    
    /// Creates an instance with access to the frozen container.
    /// Called after freezing, for resolution during usage.
    init(_ container: DependencyContainer<Self>)
}

// MARK: - Default Implementations

public extension DependencyRequirements {
    static var inputRequirements: [InputRequirement] { [] }
    static func registerDependencies(in builder: inout DependencyBuilder<Self>) {}
}
