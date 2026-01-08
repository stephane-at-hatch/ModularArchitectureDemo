import ModularNavigation
import SwiftUI

public extension ScreenD {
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
                    let viewModel = ScreenDViewModel()
                    viewState = .main(viewModel)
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
