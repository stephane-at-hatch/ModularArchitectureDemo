import ModularNavigation
import SwiftUI

// MARK: - Destination-Specific ViewModels

extension ScreenB {
    struct MainDestinationViewState {
        // TODO: Replace with actual ViewModel type
        let viewModel: Any?
    }

    struct TestPageDestinationViewState {
        // TODO: Replace with actual ViewModel type
        let viewModel: Any?
    }

}

// MARK: - ViewModel Enum

extension ScreenB {
    enum DestinationViewState {
        case main(ScreenBViewModel)
        case testPage(TestPageDestinationViewState)
    }
}
