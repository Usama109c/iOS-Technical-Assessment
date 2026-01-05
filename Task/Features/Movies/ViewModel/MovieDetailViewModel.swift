import Foundation
import SwiftData
import Observation

/// ViewModel for Movie Details with favorite functionality
@MainActor
@Observable
final class MovieDetailViewModel {
    
    // MARK: - Published Properties
    private(set) var movieDetail: MovieDetail?
    private(set) var isLoading: Bool = false
    private(set) var error: String?
    var isFavorite: Bool = false
    
    // MARK: - Dependencies
    private let repository: MovieRepository
    private let movieId: String
    private var modelContext: ModelContext?
    
    // MARK: - Initialization
    init(movieId: String, repository: MovieRepository) {
        self.movieId = movieId
        self.repository = repository
    }
    
    // MARK: - Public Methods
    
    /// Set model context for SwiftData operations
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
        checkIfFavorite()
    }
    
    /// Fetch movie details
    func fetchDetails() async {
        isLoading = true
        error = nil
        
        do {
            let detail = try await repository.getMovieDetails(id: movieId)
            movieDetail = detail
            checkIfFavorite()
        } catch {
            self.error = error.localizedDescription
        }
        
        isLoading = false
    }
    
    /// Toggle favorite status
    func toggleFavorite() {
        guard let detail = movieDetail, let context = modelContext else { return }
        
        let detailId = detail.id
        
        if isFavorite {
            // Remove from favorites
            let descriptor = FetchDescriptor<FavoriteMovie>(
                predicate: #Predicate { $0.imdbID == detailId }
            )
            
            do {
                let favorites = try context.fetch(descriptor)
                for favorite in favorites {
                    context.delete(favorite)
                }
                try context.save()
                isFavorite = false
            } catch {
                print("Error removing favorite: \(error)")
            }
        } else {
            // Add to favorites
            let favorite = FavoriteMovie(from: detail)
            context.insert(favorite)
            
            do {
                try context.save()
                isFavorite = true
            } catch {
                print("Error saving favorite: \(error)")
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func checkIfFavorite() {
        guard let context = modelContext else { return }
        
        let descriptor = FetchDescriptor<FavoriteMovie>(
            predicate: #Predicate { $0.imdbID == movieId }
        )
        
        do {
            let favorites = try context.fetch(descriptor)
            isFavorite = !favorites.isEmpty
        } catch {
            isFavorite = false
        }
    }
}
