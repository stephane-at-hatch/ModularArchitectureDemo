import ModularNavigation
import SwiftUI

public extension ScreenB {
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
                    let viewModel = ScreenBViewModel(testClient: dependencies.testClient)
                    viewState = .main(viewModel)
                }
            case .internal(let internalDestination):
                switch internalDestination {
                case .testPage:
                    viewState = .testPage(TestPageDestinationViewState(
                        viewModel: nil // TODO: Create production ViewModel
                    ))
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
