import ModularNavigation
import SwiftUI
import ScreenA
import ScreenC
import ScreenD

public extension TabCoordinator {
    @MainActor
    static func mockBuilder() -> DestinationBuilder<DestinationView> {
        DestinationBuilder { destination, mode, navigationClient in
            let viewState: DestinationViewState
            
            switch destination.type {
            case .external(let externalDestination):
                switch externalDestination {
                case .firstTab:
                    let builder = ScreenA.mockBuilder()
                    viewState = .firstTab(builder)
                case .secondTab:
                    let builder = ScreenC.mockBuilder()
                    viewState = .secondTab(builder)
                case .thirdTab:
                    let builder = ScreenD.mockBuilder()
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
