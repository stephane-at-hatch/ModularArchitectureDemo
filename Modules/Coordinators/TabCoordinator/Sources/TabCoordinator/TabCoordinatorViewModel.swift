import ModularNavigation
import SwiftUI

/// ViewModel for TabCoordinator
/// Manages navigation state between screens

enum Tab {
    case first
    case second
    case third
}

@MainActor
@Observable
final class TabCoordinatorViewModel {

    // MARK: - Dependencies

    let navigationClient: NavigationClient<RootDestination>
    let destinationBuilder: TabCoordinator.DestinationBuilder<TabCoordinator.DestinationView>

    // MARK: - Private State

    var currentTab: Tab = .first
    private var isNavigating = false
    
    // MARK: - Init

    init(
        navigationClient: NavigationClient<RootDestination>? = nil,
        destinationBuilder: TabCoordinator.DestinationBuilder<TabCoordinator.DestinationView>
    ) {
        self.navigationClient = navigationClient ?? .root()
        self.destinationBuilder = destinationBuilder
    }
    
    // MARK: - Navigation Methods
    
    func navigateToFirstTab() {
        currentTab = .first
    }
    
    func navigateToSecondTab() {
        currentTab = .second
    }

    func navigateToThirdTab() {
        currentTab = .third
    }

    func handleDeepLink(_ url: URL) {
        // TODO: Parse URL and navigate accordingly
    }
}
