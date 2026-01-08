import ModularNavigation
import SwiftUI

// MARK: - Destination Enum

/// Represents all possible destinations within the ScreenA module
public extension ScreenA {
    struct Destination: Hashable {
        public enum Public: Hashable {
            case main
        }

        enum External: Hashable {
            case screenB
        }

        enum DestinationType: Hashable {
            case `public`(Public)
            case external(External)
        }

        var type: DestinationType

        init(_ destination: Public) {
            self.type = .public(destination)
        }

        init(_ destination: External) {
            self.type = .external(destination)
        }

        public static func `public`(_ destination: Public) -> Self {
            self.init(destination)
        }

        static func external(_ destination: External) -> Self {
            self.init(destination)
        }
    }
}

// MARK: - Destination Builder

/// Generic builder for ScreenA destinations
/// The generic DestinationView parameter allows swapping between production and test views
public extension ScreenA {
    @MainActor
    struct DestinationBuilder<DestinationView: View> {

        public let buildDestination: ModularNavigation.DestinationBuilder<ScreenA.Destination, DestinationView>

        public init(
            buildDestination: @escaping ModularNavigation.DestinationBuilder<ScreenA.Destination, DestinationView>
        ) {
            self.buildDestination = buildDestination
        }
    }
}
