import SwiftUI
import SwiftData

/// Movies Browser List View
struct MoviesListView: View {
    @StateObject private var viewModel: MoviesViewModel
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FavoriteMovie.dateAdded, order: .reverse) private var favorites: [FavoriteMovie]
    
    init(viewModel: MoviesViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // Search Bar
                    searchBar
                    
                    // Favorites Section (always visible if there are favorites)
                    if !favorites.isEmpty {
                        favoritesSection
                    }
                    
                    // Content
                    contentSection
                }
            }
            .navigationTitle("Movies")
        }
    }
    
    // MARK: - Favorites Section
    
    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "heart.fill")
                    .foregroundStyle(.red)
                Text("My Favorites")
                    .font(.title3)
                    .fontWeight(.bold)
                
                Spacer()
                
                Text("\(favorites.count)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red.opacity(0.15))
                    .foregroundStyle(.red)
                    .clipShape(Capsule())
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                    ForEach(favorites) { favorite in
                        NavigationLink(destination: MovieDetailView(
                            movieId: favorite.imdbID,
                            repository: DependencyContainer.shared.movieRepository
                        )) {
                            FavoriteMovieCard(favorite: favorite)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(role: .destructive) {
                                removeFavorite(favorite)
                            } label: {
                                Label("Remove from Favorites", systemImage: "heart.slash")
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .background(Color(.systemBackground))
    }
    
    private func removeFavorite(_ favorite: FavoriteMovie) {
        modelContext.delete(favorite)
        try? modelContext.save()
    }
    
    // MARK: - Content Section
    
    @ViewBuilder
    private var contentSection: some View {
        switch viewModel.state {
        case .idle:
            idleView
            
        case .loading:
            LoadingView(message: "Searching movies...")
                .frame(minHeight: 300)
            
        case .loaded, .loadingMore:
            moviesList
            
        case .empty:
            EmptyStateView(
                icon: "film",
                title: "No Movies Found",
                message: "Try a different search term."
            )
            .frame(minHeight: 300)
            
        case .error(let message):
            ErrorView(
                message: message,
                retryAction: {
                    Task { await viewModel.search() }
                }
            )
            .frame(minHeight: 300)
        }
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                
                TextField("Search movies...", text: $viewModel.searchQuery)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                
                if !viewModel.searchQuery.isEmpty {
                    Button {
                        viewModel.clearSearch()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding()
    }
    
    // MARK: - Idle View
    
    private var idleView: some View {
        VStack(spacing: 16) {
            if favorites.isEmpty {
                Image(systemName: "film.stack")
                    .font(.system(size: 60))
                    .foregroundStyle(.secondary)
                
                Text("Search for Movies")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Enter a movie name to start browsing")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                
                Text("Discover More Movies")
                    .font(.title3)
                    .fontWeight(.semibold)
                
                Text("Search to find new movies to add to your collection")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .frame(minHeight: favorites.isEmpty ? 400 : 200)
    }
    
    // MARK: - Movies List
    
    private var moviesList: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section Header
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.blue)
                Text("Search Results")
                    .font(.title3)
                    .fontWeight(.bold)
                
                Spacer()
                
                Text("\(viewModel.movies.count) found")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.top, 8)
            
            LazyVStack(spacing: 12) {
                ForEach(viewModel.movies) { movie in
                    let isFavorite = favorites.contains { $0.imdbID == movie.id }
                    
                    NavigationLink(destination: MovieDetailView(
                        movieId: movie.id,
                        repository: DependencyContainer.shared.movieRepository
                    )) {
                        MovieRowView(movie: movie, isFavorite: isFavorite)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        contextMenuItems(for: movie, isFavorite: isFavorite)
                    } preview: {
                        MoviePreviewView(movie: movie)
                    }
                    .onAppear {
                        viewModel.loadMoreIfNeeded(currentItem: movie)
                    }
                }
                
                // Loading more indicator
                if viewModel.state == .loadingMore {
                    ProgressView()
                        .padding()
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom)
    }
    
    // MARK: - Context Menu
    
    @ViewBuilder
    private func contextMenuItems(for movie: Movie, isFavorite: Bool) -> some View {
        NavigationLink(destination: MovieDetailView(
            movieId: movie.id,
            repository: DependencyContainer.shared.movieRepository
        )) {
            Label("View Details", systemImage: "info.circle")
        }
        
        if isFavorite {
            Button(role: .destructive) {
                removeFromFavorites(movie)
            } label: {
                Label("Remove from Favorites", systemImage: "heart.slash")
            }
        } else {
            Button {
                addToFavorites(movie)
            } label: {
                Label("Add to Favorites", systemImage: "heart")
            }
        }
        
        Button {
            shareMovie(movie)
        } label: {
            Label("Share", systemImage: "square.and.arrow.up")
        }
    }
    
    private func addToFavorites(_ movie: Movie) {
        let favorite = FavoriteMovie(from: movie)
        modelContext.insert(favorite)
        try? modelContext.save()
    }
    
    private func removeFromFavorites(_ movie: Movie) {
        if let favorite = favorites.first(where: { $0.imdbID == movie.id }) {
            modelContext.delete(favorite)
            try? modelContext.save()
        }
    }
    
    private func shareMovie(_ movie: Movie) {
        let text = "\(movie.title) (\(movie.year))"
        let activityVC = UIActivityViewController(
            activityItems: [text],
            applicationActivities: nil
        )
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootVC = window.rootViewController {
            rootVC.present(activityVC, animated: true)
        }
    }
}

// MARK: - Favorite Movie Card (Horizontal Scroll)

struct FavoriteMovieCard: View {
    let favorite: FavoriteMovie
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Poster with heart overlay
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: URL(string: favorite.poster)) { phase in
                    switch phase {
                    case .empty:
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .overlay { ProgressView() }
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure:
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .overlay {
                                Image(systemName: "film")
                                    .font(.title2)
                                    .foregroundStyle(.secondary)
                            }
                    @unknown default:
                        EmptyView()
                    }
                }
                .frame(width: 120, height: 160)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                
                // Heart badge
                Image(systemName: "heart.fill")
                    .font(.caption)
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(Color.red)
                    .clipShape(Circle())
                    .offset(x: 6, y: -6)
            }
            
            // Title
            Text(favorite.title)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(width: 120, alignment: .leading)
            
            // Year
            Text(favorite.year)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(colorScheme == .dark ? Color(.systemGray6) : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Movie Row View

struct MovieRowView: View {
    let movie: Movie
    var isFavorite: Bool = false
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(spacing: 12) {
            // Poster
            AsyncImage(url: movie.posterURL) { phase in
                switch phase {
                case .empty:
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .overlay {
                            ProgressView()
                        }
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure:
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .overlay {
                            Image(systemName: "film")
                                .font(.title)
                                .foregroundStyle(.secondary)
                        }
                @unknown default:
                    EmptyView()
                }
            }
            .frame(width: 80, height: 120)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            
            // Info
            VStack(alignment: .leading, spacing: 8) {
                Text(movie.title)
                    .font(.headline)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                
                HStack {
                    Image(systemName: "calendar")
                        .font(.caption)
                    Text(movie.year)
                        .font(.subheadline)
                }
                .foregroundStyle(.secondary)
                
                if let rating = movie.averageRating {
                    HStack {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                        Text(String(format: "%.1f", rating))
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
                
                if let genres = movie.genres, !genres.isEmpty {
                    Text(genres.prefix(2).joined(separator: ", "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            VStack(spacing: 8) {
                if isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    private var cardBackground: some ShapeStyle {
        colorScheme == .dark ? Color(.systemGray6) : Color.white
    }
}

// MARK: - Movie Preview View (for Context Menu)

struct MoviePreviewView: View {
    let movie: Movie
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AsyncImage(url: movie.posterURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                default:
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .aspectRatio(2/3, contentMode: .fit)
                }
            }
            .frame(width: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            
            Text(movie.title)
                .font(.headline)
            
            Text(movie.year)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(width: 240)
    }
}

// MARK: - Preview

#Preview {
    MoviesListView(viewModel: DependencyContainer.shared.makeMoviesViewModel())
        .modelContainer(for: FavoriteMovie.self, inMemory: true)
}
