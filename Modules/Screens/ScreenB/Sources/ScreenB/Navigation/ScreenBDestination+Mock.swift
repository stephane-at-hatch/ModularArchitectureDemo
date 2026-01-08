import ModularNavigation
import SwiftUI
import TestClientInterface

public extension ScreenB {
    @MainActor
    static func mockBuilder() -> DestinationBuilder<DestinationView> {
        DestinationBuilder { destination, mode, navigationClient in
            let viewState: DestinationViewState

            switch destination.type {
            case .public(let publicDestination):
                switch publicDestination {
                case .main:
                    let viewModel = ScreenBViewModel(testClient: MockTestClient())
                    viewState = .main(viewModel)
                }
            case .internal(let internalDestination):
                switch internalDestination {
                case .testPage:
                    viewState = .testPage(TestPageDestinationViewState(
                        viewModel: nil // TODO: Create mock ViewModel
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

// MARK: - SwiftUI Preview

#Preview {
    let builder = ScreenB.mockBuilder()
    let rootClient = NavigationClient<RootDestination>.root()
    
    NavigationDestinationView(
        previousClient: rootClient,
        destination: .public(.main),
        mode: .root,
        builderFunction: builder.buildDestination
    )
}
