//
//  StateViews.swift
//  Task
//
//  MVVM Layer: Shared Components
//  Purpose: Reusable UI components for common view states
//
//  These components provide consistent UI for:
//  - Loading states
//  - Empty states
//  - Error states with retry
//
//  Design Philosophy:
//  - Reusable across all features
//  - Consistent visual language
//  - Configurable through parameters
//  - Support Light/Dark mode automatically
//
//  Usage Example:
//  ```swift
//  switch viewModel.state {
//  case .loading:
//      LoadingView(message: "Fetching data...")
//  case .empty:
//      EmptyStateView(icon: "magnifyingglass", title: "No Results", message: "...")
//  case .error(let message):
//      ErrorView(message: message) { Task { await viewModel.refresh() } }
//  case .loaded(let data):
//      // Show data
//  }
//  ```
//

import SwiftUI

// MARK: - Loading View
/// Displays a loading indicator with an optional message.
///
/// Use this view when content is being fetched or processed.
/// Centers vertically and horizontally in available space.
///
/// Example:
/// ```swift
/// LoadingView(message: "Loading movies...")
/// ```
struct LoadingView: View {
    /// Message displayed below the spinner
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            // Circular progress indicator
            ProgressView()
                .scaleEffect(1.2)  // Slightly larger for visibility
            
            // Descriptive message
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Empty State View
/// Displays an empty state with icon, title, and message.
///
/// Use this view when there's no content to display, such as:
/// - Empty search results
/// - No favorites saved
/// - No data available
///
/// Example:
/// ```swift
/// EmptyStateView(
///     icon: "magnifyingglass",
///     title: "No Results",
///     message: "Try searching for something else"
/// )
/// ```
struct EmptyStateView: View {
    /// SF Symbol name for the icon
    let icon: String
    
    /// Primary title text
    let title: String
    
    /// Descriptive message (supports multi-line)
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            // Large icon
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            // Title
            Text(title)
                .font(.title2)
                .fontWeight(.semibold)
            
            // Description message
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)  // Prevent edge-to-edge text
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Error View
/// Displays an error state with message and retry button.
///
/// Use this view when an operation fails and user action might help.
/// The retry button triggers the provided closure.
///
/// Example:
/// ```swift
/// ErrorView(message: "Network error occurred") {
///     Task { await viewModel.refresh() }
/// }
/// ```
struct ErrorView: View {
    /// Error message to display
    let message: String
    
    /// Closure called when retry button is tapped
    let retryAction: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            // Warning icon
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundStyle(.orange)
            
            // Error title
            Text("Something went wrong")
                .font(.title2)
                .fontWeight(.semibold)
            
            // Detailed error message
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            // Retry button
            Button(action: retryAction) {
                Label("Try Again", systemImage: "arrow.clockwise")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .clipShape(Capsule())
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Previews
/// Preview showing loading state
#Preview("Loading") {
    LoadingView(message: "Loading content...")
}

/// Preview showing empty state
#Preview("Empty") {
    EmptyStateView(
        icon: "tray",
        title: "No Data",
        message: "There's nothing to show here yet."
    )
}

/// Preview showing error state
#Preview("Error") {
    ErrorView(message: "Unable to connect to the server. Please check your internet connection.") {
        print("Retry tapped")
    }
}
