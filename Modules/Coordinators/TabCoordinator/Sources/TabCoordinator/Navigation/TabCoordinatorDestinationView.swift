import ModularNavigation
import SwiftUI

public extension TabCoordinator {
    struct DestinationView: View {
        let viewState: DestinationViewState
        let mode: NavigationMode
        let client: NavigationClient<Destination>
        
        init(
            viewState: DestinationViewState,
            mode: NavigationMode,
            client: NavigationClient<Destination>
        ) {
            self.viewState = viewState
            self.mode = mode
            self.client = client
        }
        
        public var body: some View {
            switch viewState {
            case .firstTab(let builder):
                NavigationDestinationView(
                    previousClient: client,
                    destination: .public(.main),
                    mode: mode,
                    builderFunction: builder.buildDestination
                )
            case .secondTab(let builder):
                NavigationDestinationView(
                    previousClient: client,
                    destination: .public(.main),
                    mode: mode,
                    builderFunction: builder.buildDestination
                )
            case .thirdTab(let builder):
                NavigationDestinationView(
                    previousClient: client,
                    destination: .public(.main),
                    mode: mode,
                    builderFunction: builder.buildDestination
                )
            }
        }
    }
}
