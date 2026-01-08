import ModularNavigation
import SwiftUI
import ScreenA
import ScreenC
import ScreenD

// MARK: - ViewState Enum

extension TabCoordinator {
    enum DestinationViewState {
        case firstTab(ScreenA.DestinationBuilder<ScreenA.DestinationView>)
        case secondTab(ScreenC.DestinationBuilder<ScreenC.DestinationView>)
        case thirdTab(ScreenD.DestinationBuilder<ScreenD.DestinationView>)
    }
}
