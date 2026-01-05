import SwiftUI
import SwiftData

/// Movie Detail View with full information and favorite functionality
struct MovieDetailView: View {
    @State private var viewModel: MovieDetailViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    
    init(movieId: String, repository: MovieRepository) {
        _viewModel = State(wrappedValue: MovieDetailViewModel(
            movieId: movieId,
            repository: repository
        ))
    }
    
    var body: some View {
        ScrollView {
            if viewModel.isLoading {
                LoadingView(message: "Loading details...")
                    .frame(maxWidth: .infinity, minHeight: 400)
            } else if let error = viewModel.error {
                ErrorView(message: error) {
                    Task { await viewModel.fetchDetails() }
                }
                .frame(maxWidth: .infinity, minHeight: 400)
            } else if let detail = viewModel.movieDetail {
                movieDetailContent(detail)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    viewModel.toggleFavorite()
                } label: {
                    Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(viewModel.isFavorite ? .red : .primary)
                }
            }
        }
        .task {
            viewModel.setModelContext(modelContext)
            await viewModel.fetchDetails()
        }
    }
    
    // MARK: - Movie Detail Content
    
    @ViewBuilder
    private func movieDetailContent(_ detail: MovieDetail) -> some View {
        VStack(spacing: 0) {
            // Header with poster
            headerSection(detail)
            
            // Info sections
            VStack(spacing: 24) {
                // Quick Info
                quickInfoSection(detail)
                
                // Plot
                if let plot = detail.description {
                    plotSection(plot)
                }
                
                // Cast & Crew
                castCrewSection(detail)
                
                // Ratings
                ratingsSection(detail)
                
                // Additional Info
                additionalInfoSection(detail)
            }
            .padding()
        }
    }
    
    // MARK: - Header Section
    
    @ViewBuilder
    private func headerSection(_ detail: MovieDetail) -> some View {
        ZStack(alignment: .bottom) {
            // Background blur
            AsyncImage(url: detail.posterURL) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
            }
            .frame(height: 300)
            .clipped()
            .overlay {
                LinearGradient(
                    colors: [.clear, colorScheme == .dark ? .black : .white],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            
            // Content
            HStack(alignment: .bottom, spacing: 16) {
                // Poster
                AsyncImage(url: detail.posterURL) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .overlay {
                            Image(systemName: "film")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                        }
                }
                .frame(width: 120, height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(radius: 10)
                
                // Title and basic info
                VStack(alignment: .leading, spacing: 8) {
                    Text(detail.title)
                        .font(.title2)
                        .fontWeight(.bold)
                        .lineLimit(3)
                    
                    HStack {
                        Text(detail.year)
                        Text("•")
                        Text(detail.runtime)
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    
                    if let rated = detail.contentRating {
                        Text(rated)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.secondary.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }
                
                Spacer()
            }
            .padding()
        }
    }
    
    // MARK: - Quick Info Section
    
    @ViewBuilder
    private func quickInfoSection(_ detail: MovieDetail) -> some View {
        if !detail.genreList.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Genre")
                    .font(.headline)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(detail.genreList, id: \.self) { genre in
                            Text(genre)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.15))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Plot Section
    
    @ViewBuilder
    private func plotSection(_ plot: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Description")
                .font(.headline)
            
            Text(plot)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
        }
    }
    
    // MARK: - Cast & Crew Section
    
    @ViewBuilder
    private func castCrewSection(_ detail: MovieDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cast & Crew")
                .font(.headline)
            
            if !detail.directorNames.isEmpty {
                infoRow(icon: "megaphone.fill", title: "Director", value: detail.directorNames.joined(separator: ", "))
            }
            
            if !detail.writerNames.isEmpty {
                infoRow(icon: "pencil.circle.fill", title: "Writers", value: detail.writerNames.joined(separator: ", "))
            }
            
            if !detail.castList.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) {
                        Image(systemName: "person.3.fill")
                            .foregroundStyle(.blue)
                            .frame(width: 24)
                        
                        Text("Top Cast")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    ForEach(detail.castList.prefix(5), id: \.name) { actor in
                        HStack {
                            Text(actor.name)
                                .font(.subheadline)
                            if !actor.character.isEmpty {
                                Text("as")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(actor.character)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.leading, 36)
                    }
                }
            }
            
            if !detail.productionCompanyNames.isEmpty {
                infoRow(icon: "building.2.fill", title: "Production", value: detail.productionCompanyNames.joined(separator: ", "))
            }
            
            if let locations = detail.filmingLocations, !locations.isEmpty {
                infoRow(icon: "mappin.and.ellipse", title: "Filming Locations", value: locations.joined(separator: ", "))
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Ratings Section
    
    @ViewBuilder
    private func ratingsSection(_ detail: MovieDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ratings & Reviews")
                .font(.headline)
            
            if let rating = detail.averageRating {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                    Text("IMDb Rating")
                    Spacer()
                    Text(String(format: "%.1f/10", rating))
                        .fontWeight(.semibold)
                    if let votes = detail.numVotes {
                        Text("(\(votes.formatted()) votes)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            if let metascore = detail.metascore {
                HStack {
                    Image(systemName: "m.circle.fill")
                        .foregroundStyle(.green)
                    Text("Metascore")
                    Spacer()
                    Text("\(metascore)/100")
                        .fontWeight(.semibold)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Additional Info Section
    
    @ViewBuilder
    private func additionalInfoSection(_ detail: MovieDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Additional Info")
                .font(.headline)
            
            if let releaseDate = detail.releaseDate {
                infoRow(icon: "calendar", title: "Released", value: releaseDate)
            }
            
            infoRow(icon: "globe", title: "Language", value: detail.languages)
            
            infoRow(icon: "flag.fill", title: "Country", value: detail.countries)
            
            infoRow(icon: "dollarsign.circle.fill", title: "Budget", value: detail.formattedBudget)
            
            infoRow(icon: "chart.line.uptrend.xyaxis", title: "Box Office", value: detail.formattedGross)
            
            if let interests = detail.interests, !interests.isEmpty {
                infoRow(icon: "tag.fill", title: "Themes", value: interests.prefix(5).joined(separator: ", "))
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Helper Views
    
    @ViewBuilder
    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text(value)
                    .font(.subheadline)
            }
            
            Spacer()
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        MovieDetailView(
            movieId: "tt1375666",
            repository: MovieRepository(networkClient: RESTNetworkClient())
        )
    }
    .modelContainer(for: FavoriteMovie.self, inMemory: true)
}
