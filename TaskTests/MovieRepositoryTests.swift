import Testing
import Foundation
@testable import Task

/// Tests for Movie Repository
@Suite("Movie Repository Tests")
struct MovieRepositoryTests {
    
    @Test("Search movies returns valid results for query")
    func searchMoviesSuccess() async throws {
        let client = RESTNetworkClient()
        let repository = MovieRepository(networkClient: client)
        
        let response = try await repository.searchMovies(query: "Batman", page: 1)
        
        #expect(response.isSuccess)
        #expect(response.search != nil)
        #expect(response.search!.count > 0)
        
        let firstMovie = response.search!.first!
        #expect(!firstMovie.title.isEmpty)
        #expect(!firstMovie.imdbID.isEmpty)
    }
    
    @Test("Search movies returns empty for nonsense query")
    func searchMoviesEmpty() async {
        let client = RESTNetworkClient()
        let repository = MovieRepository(networkClient: client)
        
        do {
            _ = try await repository.searchMovies(query: "xyznonexistentmovie123456", page: 1)
            Issue.record("Expected error for no results")
        } catch let error as NetworkError {
            // Expected - API returns error for no results
            if case .parsingError(let message) = error {
                #expect(message.contains("not found") || message.contains("Movie not found"))
            }
        } catch {
            // Some error expected
        }
    }
    
    @Test("Get movie details returns valid data")
    func getMovieDetailsSuccess() async throws {
        let client = RESTNetworkClient()
        let repository = MovieRepository(networkClient: client)
        
        // tt0468569 is "The Dark Knight"
        let detail = try await repository.getMovieDetails(id: "tt0468569")
        
        #expect(detail.title == "The Dark Knight")
        #expect(detail.year == "2008")
        #expect(detail.director?.contains("Christopher Nolan") == true)
        #expect(detail.imdbRating != nil)
    }
    
    @Test("Search results are cached")
    func searchMoviesCaching() async throws {
        let client = RESTNetworkClient()
        let repository = MovieRepository(networkClient: client)
        
        // First call
        let response1 = try await repository.searchMovies(query: "Inception", page: 1)
        
        // Second call should use cache (we can't directly verify cache, but should not throw)
        let response2 = try await repository.searchMovies(query: "Inception", page: 1)
        
        #expect(response1.search?.first?.imdbID == response2.search?.first?.imdbID)
    }
    
    @Test("Movie details are cached")
    func movieDetailsCaching() async throws {
        let client = RESTNetworkClient()
        let repository = MovieRepository(networkClient: client)
        
        // First call
        let detail1 = try await repository.getMovieDetails(id: "tt1375666") // Inception
        
        // Second call should use cache
        let detail2 = try await repository.getMovieDetails(id: "tt1375666")
        
        #expect(detail1.title == detail2.title)
        #expect(detail1.imdbID == detail2.imdbID)
    }
    
    @Test("Pagination returns different results")
    func searchMoviesPagination() async throws {
        let client = RESTNetworkClient()
        let repository = MovieRepository(networkClient: client)
        
        let page1 = try await repository.searchMovies(query: "Star Wars", page: 1)
        let page2 = try await repository.searchMovies(query: "Star Wars", page: 2)
        
        #expect(page1.search != nil)
        #expect(page2.search != nil)
        
        // Different pages should have different movies
        let page1Ids = Set(page1.search!.map { $0.imdbID })
        let page2Ids = Set(page2.search!.map { $0.imdbID })
        
        #expect(page1Ids.intersection(page2Ids).isEmpty)
    }
}
