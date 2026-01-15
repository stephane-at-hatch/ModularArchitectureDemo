import ScreenB
import ModularNavigation
import SwiftUI

// MARK: - Destination-Specific ViewModels

// MARK: - Destination ViewModels

extension ScreenA {

    enum DestinationViewState {
        case main(ScreenAViewModel)
        case screenB(ScreenB.DestinationBuilder<ScreenB.DestinationView>)
    }
}
