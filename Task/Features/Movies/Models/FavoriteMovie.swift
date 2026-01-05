//
//  FavoriteMovie.swift
//  Task
//
//  MVVM Layer: Model (Persistence)
//  Purpose: SwiftData model for storing favorite movies locally
//
//  Persistence Strategy:
//  - Uses SwiftData (iOS 17+) for local data persistence
//  - @Model macro generates necessary persistence code
//  - Unique constraint on imdbID prevents duplicates
//
//  SwiftData Benefits over Core Data:
//  - Declarative model definition with macros
//  - Automatic CloudKit sync (if configured)
//  - Simpler API with modern Swift features
//  - Better integration with SwiftUI via @Query
//
//  Usage in Views:
//  ```swift
//  @Query var favorites: [FavoriteMovie]
//  // Automatically updates when data changes
//  ```
//

import Foundation
import SwiftData

// MARK: - Favorite Movie Model
/// SwiftData model for persisting favorite movies.
///
/// This class represents a user's favorite movie saved locally.
/// It stores essential information needed to display the movie
/// in favorites lists and check favorite status.
///
/// Features:
/// - Unique constraint on imdbID prevents duplicate favorites
/// - Timestamp tracks when movie was added
/// - Convenience initializers for easy creation from API models
///
/// Database Schema:
/// ```
/// FavoriteMovie
/// ├── imdbID: String (primary key, unique)
/// ├── title: String
/// ├── year: String
/// ├── poster: String (URL)
/// └── dateAdded: Date
/// ```
@Model
final class FavoriteMovie {
    
    // MARK: - Persisted Properties
    
    /// IMDb ID - unique identifier, prevents duplicate favorites
    /// Using @Attribute(.unique) ensures database-level uniqueness
    @Attribute(.unique) var imdbID: String
    
    /// Movie title for display
    var title: String
    
    /// Release year for display
    var year: String
    
    /// Poster image URL string
    var poster: String
    
    /// Timestamp when movie was added to favorites
    /// Used for sorting favorites by date added
    var dateAdded: Date
    
    // MARK: - Designated Initializer
    
    /// Creates a new FavoriteMovie with explicit values
    /// - Parameters:
    ///   - imdbID: The IMDb identifier
    ///   - title: Movie title
    ///   - year: Release year
    ///   - poster: Poster image URL
    init(imdbID: String, title: String, year: String, poster: String) {
        self.imdbID = imdbID
        self.title = title
        self.year = year
        self.poster = poster
        self.dateAdded = Date()  // Auto-set to current time
    }
    
    // MARK: - Convenience Initializers
    
    /// Creates a FavoriteMovie from a search result Movie
    /// - Parameter movie: Movie from search results
    convenience init(from movie: Movie) {
        self.init(
            imdbID: movie.id,
            title: movie.title,
            year: movie.year,
            poster: movie.primaryImage ?? ""
        )
    }
    
    /// Creates a FavoriteMovie from a MovieDetail
    /// - Parameter detail: Full movie details
    convenience init(from detail: MovieDetail) {
        self.init(
            imdbID: detail.id,
            title: detail.title,
            year: detail.year,
            poster: detail.primaryImage ?? ""
        )
    }
}
