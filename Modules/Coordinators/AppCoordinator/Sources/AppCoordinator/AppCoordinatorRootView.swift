import Foundation
import SwiftUI
import TabCoordinator

/// RootView - bridges ViewModel to View and provides screen implementations
struct AppCoordinatorRootView: View {
    @State private var viewModel: AppCoordinatorViewModel
    
    init(
        viewModel: AppCoordinatorViewModel
    ) {
        self._viewModel = State(initialValue: viewModel)
    }
    
    var body: some View {
        TabCoordinatorRootView(viewModel: viewModel.tabCoordinatorViewModel)
    }
}

#Preview {
    AppCoordinatorRootView(
        viewModel: AppCoordinatorViewModel(
            destinationBuilder: TabCoordinator.mockBuilder()
        )
    )
}
