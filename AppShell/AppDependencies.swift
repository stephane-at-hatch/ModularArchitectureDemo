//
//  AppDependencies.swift
//  AppShell
//
//  Created by Stephane Magne
//

import Logger
import ModularDependencyContainer
import TestClient

@DependencyRequirements([])
public struct AppDependencies: DependencyRequirements {
    public static func registerDependencies(in builder: inout DependencyBuilder<Self>) {
        // Register Inputs
        let loggerConfiguration = LoggerConfiguration(domain: "AppShell")
        builder.provideInput(LoggerConfiguration.self, loggerConfiguration)

        // Register Dependencies
        try! builder.registerSingleton(TestClientProtocol.self, key: TestClientKey.testClient) { _ in
            TestClient()
        }
        try! builder.registerInstance(Logger.self) { container in
            let configuration = try container.resolve(LoggerConfiguration.self)
            return Logger.live(domain: configuration.domain)
        }
    }
}
