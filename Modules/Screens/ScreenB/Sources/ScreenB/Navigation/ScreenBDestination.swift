import ModularNavigation
import SwiftUI

// MARK: - Destination Enum

public extension ScreenB {
    struct Destination: Hashable {
        public enum Public: Hashable {
            case main
        }

        enum Internal: Hashable {
            case testPage
        }

        enum DestinationType: Hashable {
            case `public`(Public)
            case `internal`(Internal)
        }

        var type: DestinationType

        init(_ destination: Public) {
            self.type = .public(destination)
        }
        
        init(_ destination: Internal) {
            self.type = .internal(destination)
        }
        
        public static func `public`(_ destination: Public) -> Self {
            self.init(destination)
        }
        
        static func `internal`(_ destination: Internal) -> Self {
            self.init(destination)
        }
    }
}

// MARK: - Destination Builder

public extension ScreenB {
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
