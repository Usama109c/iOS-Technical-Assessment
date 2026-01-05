//
//  Movie.swift
//  Task
//
//  MVVM Layer: Model
//  Purpose: Data models for movie information from IMDb236 API
//
//  Data Source: IMDb236 API via RapidAPI
//  - Search endpoint: /api/imdb/autocomplete
//  - Details endpoint: /api/imdb/{id}
//
//  Model Design:
//  - Codable: For JSON decoding from API responses
//  - Identifiable: For SwiftUI list rendering
//  - Equatable: For state comparison and diffing
//  - Hashable: For use in Sets and as Dictionary keys
//
//  Contains:
//  - Movie: Basic movie info from search results
//  - MovieDetail: Full movie information from detail endpoint
//  - Supporting types: MovieThumbnail, ProductionCompany, MoviePerson
//

import Foundation

// MARK: - Movie Search Result Model
/// Represents a movie from search results.
///
/// This is a lightweight model returned from the autocomplete/search API.
/// For full details, use the MovieDetail model fetched from the detail endpoint.
///
/// API Response Example:
/// ```json
/// {
///     "id": "tt0111161",
///     "primaryTitle": "The Shawshank Redemption",
///     "type": "movie",
///     "startYear": 1994,
///     "averageRating": 9.3
/// }
/// ```
struct Movie: Identifiable, Codable, Equatable, Hashable {
    
    // MARK: - Core Properties
    
    /// IMDb ID (e.g., "tt0111161")
    let id: String
    
    /// Main display title
    let primaryTitle: String
    
    /// Original language title (if different)
    let originalTitle: String?
    
    /// Content type (movie, tvSeries, etc.)
    let type: String?
    
    /// Short description/plot summary
    let description: String?
    
    /// URL to poster image
    let primaryImage: String?
    
    // MARK: - Year Information
    
    /// Release year (for movies) or start year (for series)
    let startYear: Int?
    
    /// End year (for completed series)
    let endYear: Int?
    
    // MARK: - Additional Metadata
    
    /// Runtime in minutes
    let runtimeMinutes: Int?
    
    /// List of genres
    let genres: [String]?
    
    /// IMDb user rating (0-10)
    let averageRating: Double?
    
    /// Number of user votes
    let numVotes: Int?
    
    /// Release date string
    let releaseDate: String?
    
    /// Content rating (PG, R, etc.)
    let contentRating: String?
    
    // MARK: - Computed Properties
    
    /// Poster image URL (converted from String)
    var posterURL: URL? {
        guard let image = primaryImage else { return nil }
        return URL(string: image)
    }
    
    /// Formatted year string for display
    var year: String {
        if let start = startYear {
            return "\(start)"
        }
        return "N/A"
    }
    
    /// Alias for primaryTitle (for convenience)
    var title: String {
        primaryTitle
    }
    
    /// User-friendly rating string (e.g., "8.5")
    var formattedRating: String {
        if let rating = averageRating {
            return String(format: "%.1f", rating)
        }
        return "N/A"
    }
}

// MARK: - Supporting Models

/// Movie poster thumbnail with dimensions
struct MovieThumbnail: Codable, Equatable, Hashable {
    let url: String
    let width: Int
    let height: Int
}

/// Production company information
struct ProductionCompany: Codable, Equatable {
    /// IMDb company ID
    let id: String
    /// Company name (e.g., "Warner Bros.")
    let name: String
}

/// Person involved in movie production (actor, director, writer)
struct MoviePerson: Codable, Equatable {
    /// IMDb person ID
    let id: String
    /// Profile URL on IMDb
    let url: String?
    /// Full name
    let fullName: String
    /// Profile image URL
    let primaryImage: String?
    /// Role in production (actor, director, writer)
    let job: String?
    /// Character names played (for actors)
    let characters: [String]?
}

// MARK: - Movie Detail Model
/// Full movie information from the detail API endpoint.
///
/// Contains comprehensive information including:
/// - Basic info (title, year, runtime)
/// - Media (poster, thumbnails, trailer)
/// - Ratings (IMDb, Metascore)
/// - Production info (budget, gross, companies)
/// - Credits (directors, writers, cast)
/// - Metadata (genres, countries, languages)
///
/// Usage:
/// ```swift
/// let detail = try await repository.fetchMovieDetails(id: "tt0111161")
/// print(detail.title) // "The Shawshank Redemption"
/// print(detail.runtime) // "2h 22m"
/// ```
struct MovieDetail: Identifiable, Codable, Equatable {
    
    // MARK: - Identity
    
    /// IMDb ID
    let id: String
    
    /// IMDb URL
    let url: String?
    
    // MARK: - Titles
    
    /// Primary display title
    let primaryTitle: String
    
    /// Original language title
    let originalTitle: String?
    
    // MARK: - Classification
    
    /// Content type (movie, tvSeries, etc.)
    let type: String?
    
    /// Plot description
    let description: String?
    
    // MARK: - Media
    
    /// Primary poster image URL
    let primaryImage: String?
    
    /// Array of thumbnail images
    let thumbnails: [MovieThumbnail]?
    
    /// Trailer URL
    let trailer: String?
    
    // MARK: - Ratings & Classification
    
    /// Content rating (PG, R, etc.)
    let contentRating: String?
    
    /// Adult content flag
    let isAdult: Bool?
    
    // MARK: - Release Info
    
    /// Release date string
    let releaseDate: String?
    
    /// Release/start year
    let startYear: Int?
    
    /// End year (for series)
    let endYear: Int?
    
    /// Duration in minutes
    let runtimeMinutes: Int?
    
    // MARK: - Categories
    
    /// Genre list
    let genres: [String]?
    
    /// Related interests/topics
    let interests: [String]?
    
    // MARK: - Production Details
    
    /// Countries where filmed/produced
    let countriesOfOrigin: [String]?
    
    /// Languages in the film
    let spokenLanguages: [String]?
    
    /// Filming locations
    let filmingLocations: [String]?
    
    /// Production companies
    let productionCompanies: [ProductionCompany]?
    
    // MARK: - Financial
    
    /// Production budget (in dollars)
    let budget: Int?
    
    /// Worldwide box office gross
    let grossWorldwide: Int?
    
    // MARK: - Ratings
    
    /// IMDb average rating (0-10)
    let averageRating: Double?
    
    /// Number of IMDb votes
    let numVotes: Int?
    
    /// Metacritic score
    let metascore: Int?
    
    // MARK: - Credits
    
    /// Directors
    let directors: [MoviePerson]?
    
    /// Writers
    let writers: [MoviePerson]?
    
    /// Cast members
    let cast: [MoviePerson]?
    
    // MARK: - Computed Properties
    
    /// Poster URL (converted from String)
    var posterURL: URL? {
        guard let image = primaryImage else { return nil }
        return URL(string: image)
    }
    
    /// Alias for primaryTitle
    var title: String {
        primaryTitle
    }
    
    /// Formatted year string
    var year: String {
        if let start = startYear {
            return "\(start)"
        }
        return "N/A"
    }
    
    /// Human-readable runtime (e.g., "2h 22m")
    var runtime: String {
        if let minutes = runtimeMinutes {
            let hours = minutes / 60
            let mins = minutes % 60
            if hours > 0 {
                return "\(hours)h \(mins)m"
            }
            return "\(mins) min"
        }
        return "N/A"
    }
    
    /// Safe access to genres
    var genreList: [String] {
        genres ?? []
    }
    
    /// User-friendly rating string
    var formattedRating: String {
        if let rating = averageRating {
            return String(format: "%.1f", rating)
        }
        return "N/A"
    }
    
    /// Formatted budget string with currency
    var formattedBudget: String {
        if let budget = budget {
            return "$\(budget.formatted())"
        }
        return "N/A"
    }
    
    /// Formatted worldwide gross with currency
    var formattedGross: String {
        if let gross = grossWorldwide {
            return "$\(gross.formatted())"
        }
        return "N/A"
    }
    
    /// Countries as comma-separated string
    var countries: String {
        countriesOfOrigin?.joined(separator: ", ") ?? "N/A"
    }
    
    /// Languages as comma-separated string
    var languages: String {
        spokenLanguages?.joined(separator: ", ") ?? "N/A"
    }
    
    /// List of production company names
    var productionCompanyNames: [String] {
        productionCompanies?.map { $0.name } ?? []
    }
    
    /// List of director names
    var directorNames: [String] {
        directors?.map { $0.fullName } ?? []
    }
    
    /// List of writer names
    var writerNames: [String] {
        writers?.map { $0.fullName } ?? []
    }
    
    /// Cast with character names for actors only
    var castList: [(name: String, character: String)] {
        cast?.filter { $0.job == "actor" || $0.job == "actress" }
            .map { ($0.fullName, $0.characters?.first ?? "") } ?? []
    }
}

// MARK: - Legacy Models

/// Movie rating from different sources (kept for compatibility)
/// May be used for future multi-source rating display
struct MovieRating: Codable, Equatable {
    let source: String
    let value: String
    
    enum CodingKeys: String, CodingKey {
        case source = "Source"
        case value = "Value"
    }
}
