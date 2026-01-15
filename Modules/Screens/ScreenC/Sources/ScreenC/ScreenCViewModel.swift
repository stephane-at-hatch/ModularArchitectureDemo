import ScreenCViews
import SwiftUI

/// ViewModel for ScreenC
/// Uses computed ViewState pattern (DreamState default)
/// Private domain state, computed viewState
@MainActor
@Observable
final class ScreenCViewModel {
    // MARK: - Private Domain State
    
    private var isLoading = false
    private var errorMessage: String?
    
    // MARK: - Computed ViewState (automatically updates when domain state changes)
    
    var viewState: ScreenCViewState {
        ScreenCViewState(
            title: "ScreenC",
            isLoading: isLoading,
            errorMessage: errorMessage
        )
    }
    
    // MARK: - Init
    
    init() {}
    
    // MARK: - Methods (called by RootView in response to Actions)
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // TODO: Load data from dependencies
            try await Task.sleep(for: .milliseconds(500))
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func dismissError() {
        errorMessage = nil
    }
}
