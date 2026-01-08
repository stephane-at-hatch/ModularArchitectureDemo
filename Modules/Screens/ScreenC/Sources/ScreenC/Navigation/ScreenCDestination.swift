import ModularNavigation
import SwiftUI

// MARK: - Destination Enum

public extension ScreenC {
    struct Destination: Hashable {
        public enum Public: Hashable {
            case main
        }

        enum DestinationType: Hashable {
            case `public`(Public)
        }

        var type: DestinationType

        init(_ destination: Public) {
            self.type = .public(destination)
        }
        
        public static func `public`(_ destination: Public) -> Self {
            self.init(destination)
        }
        
    }
}

// MARK: - Destination Builder

public extension ScreenC {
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
