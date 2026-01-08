//
//  ContentView.swift
//  AppShell
//
//  Created by Stephane Magne
//

import AppCoordinator
import ModularDependencyContainer
import TestClient
import SwiftUI

struct ContentView: View {

    let appCoordinatorViewModel: AppCoordinatorViewModel

    init(
        appDependencies: AppDependencies
    ) {
        let appCoordinatorDependencies = appDependencies.buildChild(AppCoordinator.Dependencies.self)
        self.appCoordinatorViewModel = .live(dependencies: appCoordinatorDependencies)
    }

    var body: some View {
        VStack {
            AppCoordinatorRootView(viewModel: appCoordinatorViewModel)
        }
        .padding()
    }
}

#Preview {
    let appDependencies = RootDependencyBuilder.buildChild(AppDependencies.self)
    ContentView(appDependencies: appDependencies)
}
