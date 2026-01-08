import ModularDependencyContainer
import TestClient

extension ScreenD {
    @DependencyRequirements([])
    public struct Dependencies: DependencyRequirements {
        public static func registerDependencies(in builder: inout DependencyBuilder<Self>) {
            try! builder.registerSingleton(TestClientProtocol.self, key: TestClientKey.testClient) { _ in
                TestClient()
            }
        }
    }
}
