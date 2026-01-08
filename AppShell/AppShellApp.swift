//
//  AppShellApp.swift
//  AppShell
//
//  Created by Stephane Magne
//

import ModularDependencyContainer
import SwiftUI

@main
struct AppShellApp: App {

    let appDependencies: AppDependencies = RootDependencyBuilder.buildChild(AppDependencies.self)

    var body: some Scene {
        WindowGroup {
            ContentView(appDependencies: appDependencies)
        }
    }
}
