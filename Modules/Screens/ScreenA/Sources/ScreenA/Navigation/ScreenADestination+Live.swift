import ModularNavigation
import ScreenB
import SwiftUI

public extension ScreenA {

    @MainActor
    static func liveBuilder(
        dependencies: Dependencies
    ) -> DestinationBuilder<DestinationView> {
        DestinationBuilder { destination, mode, navigationClient in
            
            let viewState: DestinationViewState

            switch destination.type {
            case .public(let publicDestination):
                switch publicDestination {
                case .main:
                    viewState = .main(
                        ScreenAViewModel(
                            navigationClient: navigationClient,
                            testClient: dependencies.testClient
                        )
                    )
                }
            case .external(let externalDestination):
                switch externalDestination {
                case .screenB:
                    let screenBDependencies = dependencies.buildChild(ScreenB.Dependencies.self)
                    let builder = ScreenB.liveBuilder(dependencies: screenBDependencies)
                    viewState = .screenB(builder)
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
