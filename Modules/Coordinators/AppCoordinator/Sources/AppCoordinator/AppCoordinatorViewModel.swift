import Foundation
import SwiftUI
import TabCoordinator

/// ViewModel for AppCoordinator
/// Manages navigation state between screens
@MainActor
@Observable
final class AppCoordinatorViewModel {
    // MARK: Dependencies

    let tabCoordinatorViewModel: TabCoordinatorViewModel

    // MARK: - Init

    static func live(
        dependencies: AppCoordinator.Dependencies
    ) -> AppCoordinatorViewModel {
        let tabCoordinatorDependencies = dependencies.buildChild(TabCoordinator.Dependencies.self)
        return AppCoordinatorViewModel(destinationBuilder: TabCoordinator.liveBuilder(dependencies: tabCoordinatorDependencies))
    }

    static func mock(
        dependencies: AppCoordinator.Dependencies
    ) -> AppCoordinatorViewModel {
        let tabCoordinatorDependencies = dependencies.buildChild(TabCoordinator.Dependencies.self)
        return AppCoordinatorViewModel(destinationBuilder: TabCoordinator.liveBuilder(dependencies: tabCoordinatorDependencies))
    }

    init(
        destinationBuilder: TabCoordinator.DestinationBuilder<TabCoordinator.DestinationView>
    ) {
        self.tabCoordinatorViewModel = TabCoordinatorViewModel(destinationBuilder: destinationBuilder)
    }

    func handleDeepLink(_ url: URL) {
        // TODO: Parse URL and navigate accordingly
    }
}
