import Logger
import ModularDependencyContainer
import TestClient

struct SomeObject { }

extension ScreenD {
    @DependencyRequirements([],
    inputs: [
        InputRequirement(LoggerConfiguration.self)
    ])
    public struct Dependencies: DependencyRequirements {
        public static func registerDependencies(in builder: inout DependencyBuilder<Self>) {
            let loggerConfiguration = LoggerConfiguration(domain: "ScreenD")
            builder.provideInput(LoggerConfiguration.self, loggerConfiguration)
        }
    }
}
