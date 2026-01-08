import Foundation
import ModularNavigation
import SwiftUI
import ScreenA
import ScreenC
import ScreenD

/// RootView - bridges ViewModel to View and provides screen implementations
public struct TabCoordinatorRootView: View {
    @State private var viewModel: TabCoordinatorViewModel
    
    public init(
        viewModel: TabCoordinatorViewModel
    ) {
        self._viewModel = State(initialValue: viewModel)
    }
    
    public var body: some View {
        NavigationTabView(
            selectedTab: $viewModel.currentTab,
            rootClient: viewModel.navigationClient,
            builderFunction: viewModel.destinationBuilder.buildDestination,
            tabModels: [
                NavigationTabModel(
                    label: Label("First", systemImage: "bell.fill"),
                    destination: .external(.firstTab),
                    tab: .first
                ),
                NavigationTabModel(
                    label: Label("Second", systemImage: "cat.fill"),
                    destination: .external(.secondTab),
                    tab: .second
                ),
                NavigationTabModel(
                    label: Label("Third", systemImage: "moon.fill"),
                    destination: .external(.thirdTab),
                    tab: .third
                )
            ]
        )
    }
}

#Preview {
    let rootClient = NavigationClient<RootDestination>.root()
    let builder = TabCoordinator.mockBuilder()

    let viewModel = TabCoordinatorViewModel(
        navigationClient: rootClient,
        destinationBuilder: builder
    )

    TabCoordinatorRootView(
        viewModel: viewModel
    )
}
