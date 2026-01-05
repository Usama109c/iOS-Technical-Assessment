import SwiftUI

/// Customer Service Locations List View
struct LocationsListView: View {
    @StateObject private var viewModel: LocationsViewModel
    @EnvironmentObject private var locationManager: LocationManager
    
    init(viewModel: LocationsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.state {
                case .idle, .loading:
                    LoadingView(message: "Loading service centers...")
                    
                case .loaded(let locations):
                    locationsList(locations)
                    
                case .empty:
                    EmptyStateView(
                        icon: "building.2",
                        title: "No Service Centers",
                        message: "Unable to find any customer service centers."
                    )
                    
                case .error(let message):
                    ErrorView(
                        message: message,
                        retryAction: {
                            Task { await viewModel.fetchLocations() }
                        }
                    )
                }
            }
            .navigationTitle("Service Centers")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingDetail) {
                if let location = viewModel.selectedLocation {
                    LocationDetailViewControllerWrapper(location: location)
                }
            }
        }
        .task {
            locationManager.requestAuthorization()
            await viewModel.fetchLocations()
        }
    }
    
    // MARK: - Locations List
    
    @ViewBuilder
    private func locationsList(_ locations: [CustomerServiceCenter]) -> some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible())], spacing: 16) {
                ForEach(locations) { location in
                    LocationCardView(location: location)
                        .onTapGesture {
                            viewModel.selectLocation(location)
                        }
                        .contextMenu {
                            contextMenuItems(for: location)
                        }
                }
            }
            .padding()
        }
        .refreshable {
            await viewModel.refresh()
        }
    }
    
    // MARK: - Context Menu
    
    @ViewBuilder
    private func contextMenuItems(for location: CustomerServiceCenter) -> some View {
        Button {
            viewModel.selectLocation(location)
        } label: {
            Label("View Details", systemImage: "info.circle")
        }
        
        if let url = URL(string: "tel:\(location.callCenterNumber)") {
            Link(destination: url) {
                Label("Call Center", systemImage: "phone")
            }
        }
        
        Button {
            openInMaps(location: location)
        } label: {
            Label("Open in Maps", systemImage: "map")
        }
    }
    
    private func openInMaps(location: CustomerServiceCenter) {
        let urlString = "https://www.google.com/maps/dir/?api=1&destination=\(location.latitude),\(location.longitude)"
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Location Card View

struct LocationCardView: View {
    let location: CustomerServiceCenter
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "building.2.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(location.title)
                        .font(.headline)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    
                    Text(location.city)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                // Distance badge
                if location.distance != nil {
                    DistanceBadge(distance: location.formattedDistance)
                }
            }
            
            Divider()
            
            // Address
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "mappin.circle.fill")
                    .foregroundStyle(.red)
                
                Text(location.addressLine1.isEmpty ? location.address : location.addressLine1)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            // Working Hours
            if !location.workingHours.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "clock.fill")
                        .foregroundStyle(.orange)
                    
                    Text(location.workingHours)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding()
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
    
    private var cardBackground: some ShapeStyle {
        colorScheme == .dark ? Color(.systemGray6) : Color.white
    }
}

// MARK: - Distance Badge

struct DistanceBadge: View {
    let distance: String
    
    var body: some View {
        Text(distance)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.blue.opacity(0.15))
            .foregroundStyle(.blue)
            .clipShape(Capsule())
    }
}

// MARK: - Preview

#Preview {
    let container = DependencyContainer.shared
    LocationsListView(viewModel: container.makeLocationsViewModel())
        .environmentObject(container.locationManager)
}
