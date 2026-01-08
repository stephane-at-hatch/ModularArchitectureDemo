import ModularNavigation
import SwiftUI
import ScreenA
import ScreenC
import ScreenD

public extension TabCoordinator {
    @MainActor
    static func liveBuilder(
        dependencies: Dependencies
    ) -> DestinationBuilder<DestinationView> {
        DestinationBuilder { destination, mode, navigationClient in
            let viewState: DestinationViewState
            
            switch destination.type {
            case .external(let externalDestination):
                switch externalDestination {
                case .firstTab:
                    let screenADependencies = dependencies.buildChild(ScreenA.Dependencies.self)
                    let builder = ScreenA.liveBuilder(dependencies: screenADependencies)
                    viewState = .firstTab(builder)
                case .secondTab:
                    let screenCDependencies = dependencies.buildChild(ScreenC.Dependencies.self)
                    let builder = ScreenC.liveBuilder(dependencies: screenCDependencies)
                    viewState = .secondTab(builder)
                case .thirdTab:
                    let screenDDependencies = dependencies.buildChild(ScreenD.Dependencies.self)
                    let builder = ScreenD.liveBuilder(dependencies: screenDDependencies)
                    viewState = .thirdTab(builder)
                }
            }
            
            return DestinationView(
                viewState: viewState,
                mode: mode,
                client: navigationClient
            )
        }
    }
}
