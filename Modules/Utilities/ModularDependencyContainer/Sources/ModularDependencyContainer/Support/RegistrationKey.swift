//
//  RegistrationKey.swift
//  ModularDependencyContainer
//
//  Created by Stephane Magne
//

import Foundation

// MARK: - Registration Key

/// Composite key for dependency registration supporting both type-only and keyed registration
struct RegistrationKey: Hashable {
    let typeId: ObjectIdentifier
    let keyTypeId: ObjectIdentifier?
    let keyHashValue: Int?
    
    /// Whether this is a keyed registration
    var isKeyed: Bool {
        keyTypeId != nil
    }
    
    /// Type-only key
    init(type: Any.Type) {
        self.typeId = ObjectIdentifier(type)
        self.keyTypeId = nil
        self.keyHashValue = nil
    }
    
    /// Type + key
    init<T, Key: Hashable>(type: T.Type, key: Key) {
        self.typeId = ObjectIdentifier(type)
        self.keyTypeId = ObjectIdentifier(Key.self)
        self.keyHashValue = key.hashValue
    }
    
    /// ObjectIdentifier-based key (for internal lookup)
    init(typeId: ObjectIdentifier) {
        self.typeId = typeId
        self.keyTypeId = nil
        self.keyHashValue = nil
    }
}

// MARK: - Registration Metadata

enum RegistrationScope: String {
    case transient
    case singleton
    case scoped
}

/// Stores additional information about a registration for debugging
struct RegistrationMetadata {
    let typeDescription: String
    let scope: RegistrationScope
    let file: String
    let line: Int
    let keyDescription: String?
}

// MARK: - Singleton Cache (minimal @unchecked Sendable)

final class SingletonCache: @unchecked Sendable {
    private var instance: (any Sendable)?
    private let lock = NSLock()
    
    func getOrCreate(_ factory: () throws -> any Sendable) rethrows -> any Sendable {
        lock.lock()
        defer { lock.unlock() }
        
        if let instance { return instance }
        
        let new = try factory()
        instance = new
        return new
    }
}

// MARK: - Scoped Cache (minimal @unchecked Sendable)

final class ScopedCache: @unchecked Sendable {
    private var instances: [RegistrationKey: any Sendable] = [:]
    private let lock = NSLock()
    
    func getOrCreate(
        key: RegistrationKey,
        factory: () throws -> any Sendable
    ) rethrows -> any Sendable {
        lock.lock()
        defer { lock.unlock() }
        
        if let instance = instances[key] { return instance }
        
        let new = try factory()
        instances[key] = new
        return new
    }
}
