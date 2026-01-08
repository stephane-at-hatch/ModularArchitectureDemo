import Logger
import ModularDependencyContainer
import TestClientInterface

extension ScreenB {
    @DependencyRequirements([
        Requirement(Logger.self),
        Requirement(TestClientProtocol.self, key: TestClientKey.testClient),
    ])
    public struct Dependencies: DependencyRequirements {
        public static func registerDependencies(in builder: inout DependencyBuilder<Self>) {
            // Register any dependencies this module provides
        }
    }
}
