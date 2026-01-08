import ModularNavigation
import SwiftUI

public extension ScreenC {
    @MainActor
    static func mockBuilder() -> DestinationBuilder<DestinationView> {
        DestinationBuilder { destination, mode, navigationClient in
            let viewState: DestinationViewState

            switch destination.type {
            case .public(let publicDestination):
                switch publicDestination {
                case .main:
                    let viewModel = ScreenCViewModel()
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

// MARK: - SwiftUI Preview

#Preview {
    let builder = ScreenC.mockBuilder()
    let rootClient = NavigationClient<RootDestination>.root()
    
    NavigationDestinationView(
        previousClient: rootClient,
        destination: .public(.main),
        mode: .root,
        builderFunction: builder.buildDestination
    )
}
