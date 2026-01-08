import ScreenB
import ModularNavigation
import TestClientInterface
import SwiftUI

extension ScreenA {

    @MainActor
    public static func mockBuilder() -> DestinationBuilder<DestinationView> {
        DestinationBuilder { destination, mode, navigationClient in
            
            let viewState: DestinationViewState

            switch destination.type {
            case .public(let publicDestination):
                switch publicDestination {
                case .main:
                    viewState = .main(
                        ScreenAViewModel(
                            navigationClient: navigationClient,
                            testClient: MockTestClient()
                        )
                    )
                }
            case .external(let externalDestination):
                switch externalDestination {
                case .screenB:
                    let builder = ScreenB.mockBuilder()
                    viewState = .screenB(builder)
                @unknown default:
                    fatalError()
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
    let builder = ScreenA.mockBuilder()
    let rootClient = NavigationClient<RootDestination>.root()

    NavigationDestinationView(
        previousClient: rootClient,
        destination: .public(.main),
        mode: .root,
        builderFunction: builder.buildDestination
    )
}
