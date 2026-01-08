import ModularNavigation
import SwiftUI

// MARK: - Destination Enum

public extension TabCoordinator {
    struct Destination: Hashable {
        enum External: Hashable {
            case firstTab
            case secondTab
            case thirdTab
        }

        enum DestinationType: Hashable {
            case external(External)
        }

        var type: DestinationType

        init(_ destination: External) {
            self.type = .external(destination)
        }
        
        static func external(_ destination: External) -> Self {
            self.init(destination)
        }
        
    }
}

// MARK: - Destination Builder

public extension TabCoordinator {
    @MainActor
    struct DestinationBuilder<DestinationView: View> {
        public let buildDestination: ModularNavigation.DestinationBuilder<Destination, DestinationView>
        
        public init(
            buildDestination: @escaping ModularNavigation.DestinationBuilder<Destination, DestinationView>
        ) {
            self.buildDestination = buildDestination
        }
    }
}
