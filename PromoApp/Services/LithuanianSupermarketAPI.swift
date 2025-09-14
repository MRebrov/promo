import Foundation
import Combine

// MARK: - API Models
struct APIProduct: Codable {
    let id: String
    let name: String
    let brand: String?
    let category: String
    let barcode: String?
    let imageUrl: String?
    let unit: String
    let price: Double
    let originalPrice: Double?
    let isOnSale: Bool
    let discountPercentage: Int?
    let lastUpdated: String
    let supermarket: String
    let storeId: String?
    let availability: String
}

struct APISearchResponse: Codable {
    let products: [APIProduct]
    let totalCount: Int
    let page: Int
    let pageSize: Int
    let hasMore: Bool
}

struct APIPriceResponse: Codable {
    let productId: String
    let supermarket: String
    let price: Double
    let originalPrice: Double?
    let isOnSale: Bool
    let lastUpdated: String
    let availability: String
}

// MARK: - API Error Types
enum SupermarketAPIError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError
    case networkError(Error)
    case apiKeyMissing
    case rateLimitExceeded
    case maintenanceMode
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noData:
            return "No data received"
        case .decodingError:
            return "Failed to decode response"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .apiKeyMissing:
            return "API key is missing"
        case .rateLimitExceeded:
            return "Rate limit exceeded"
        case .maintenanceMode:
            return "Service is under maintenance"
        }
    }
}

// MARK: - Lithuanian Supermarket API Service
class LithuanianSupermarketAPI: ObservableObject {
    static let shared = LithuanianSupermarketAPI()
    
    private let session = URLSession.shared
    private var cancellables = Set<AnyCancellable>()
    
    // API Configuration
    private let baseURLs: [String: String] = [
        "LIDL": "https://api.lidl.lt/v1",
        "Rimi": "https://api.rimi.lt/v1",
        "Maxima": "https://api.maxima.lt/v1",
        "iki": "https://api.iki.lt/v1",
        "Norfa": "https://api.norfa.lt/v1"
    ]
    
    // API Keys (in production, these would be stored securely)
    private let apiKeys: [String: String] = [
        "LIDL": "lidl_api_key_placeholder",
        "Rimi": "rimi_api_key_placeholder",
        "Maxima": "maxima_api_key_placeholder",
        "iki": "iki_api_key_placeholder",
        "Norfa": "norfa_api_key_placeholder"
    ]
    
    private init() {}
    
    // MARK: - Search Products
    func searchProducts(query: String, supermarket: String? = nil, page: Int = 1, pageSize: Int = 20) -> AnyPublisher<APISearchResponse, SupermarketAPIError> {
        let supermarkets = supermarket != nil ? [supermarket!] : Array(baseURLs.keys)
        let publishers = supermarkets.compactMap { store in
            searchProductsInSupermarket(query: query, supermarket: store, page: page, pageSize: pageSize)
        }
        
        return Publishers.MergeMany(publishers)
            .collect()
            .map { responses in
                let allProducts = responses.flatMap { $0.products }
                return APISearchResponse(
                    products: allProducts,
                    totalCount: allProducts.count,
                    page: page,
                    pageSize: pageSize,
                    hasMore: false
                )
            }
            .eraseToAnyPublisher()
    }
    
    private func searchProductsInSupermarket(query: String, supermarket: String, page: Int, pageSize: Int) -> AnyPublisher<APISearchResponse, SupermarketAPIError>? {
        guard let baseURL = baseURLs[supermarket],
              let url = URL(string: "\(baseURL)/products/search") else {
            return nil
        }
        
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "limit", value: String(pageSize)),
            URLQueryItem(name: "supermarket", value: supermarket)
        ]
        
        guard let finalURL = components?.url else {
            return Fail(error: SupermarketAPIError.invalidURL)
                .eraseToAnyPublisher()
        }
        
        return makeRequest(url: finalURL, supermarket: supermarket)
            .decode(type: APISearchResponse.self, decoder: JSONDecoder())
            .mapError { error in
                if error is DecodingError {
                    return SupermarketAPIError.decodingError
                } else {
                    return SupermarketAPIError.networkError(error)
                }
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Get Product Prices
    func getProductPrices(productIds: [String]) -> AnyPublisher<[APIPriceResponse], SupermarketAPIError> {
        let publishers = baseURLs.keys.compactMap { supermarket in
            getProductPricesInSupermarket(productIds: productIds, supermarket: supermarket)
        }
        
        return Publishers.MergeMany(publishers)
            .collect()
            .map { responses in
                responses.flatMap { $0 }
            }
            .eraseToAnyPublisher()
    }
    
    private func getProductPricesInSupermarket(productIds: [String], supermarket: String) -> AnyPublisher<[APIPriceResponse], SupermarketAPIError>? {
        guard let baseURL = baseURLs[supermarket],
              let url = URL(string: "\(baseURL)/products/prices") else {
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKeys[supermarket] ?? "")", forHTTPHeaderField: "Authorization")
        
        let requestBody = ["product_ids": productIds]
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            return Fail(error: SupermarketAPIError.decodingError)
                .eraseToAnyPublisher()
        }
        
        return makeRequest(request: request, supermarket: supermarket)
            .decode(type: [APIPriceResponse].self, decoder: JSONDecoder())
            .mapError { error in
                if error is DecodingError {
                    return SupermarketAPIError.decodingError
                } else {
                    return SupermarketAPIError.networkError(error)
                }
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Get Store Locations
    func getStoreLocations(supermarket: String, latitude: Double? = nil, longitude: Double? = nil) -> AnyPublisher<[StoreLocation], SupermarketAPIError> {
        guard let baseURL = baseURLs[supermarket],
              let url = URL(string: "\(baseURL)/stores") else {
            return Fail(error: SupermarketAPIError.invalidURL)
                .eraseToAnyPublisher()
        }
        
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if let lat = latitude, let lon = longitude {
            components?.queryItems = [
                URLQueryItem(name: "latitude", value: String(lat)),
                URLQueryItem(name: "longitude", value: String(lon))
            ]
        }
        
        guard let finalURL = components?.url else {
            return Fail(error: SupermarketAPIError.invalidURL)
                .eraseToAnyPublisher()
        }
        
        return makeRequest(url: finalURL, supermarket: supermarket)
            .decode(type: [StoreLocation].self, decoder: JSONDecoder())
            .mapError { error in
                if error is DecodingError {
                    return SupermarketAPIError.decodingError
                } else {
                    return SupermarketAPIError.networkError(error)
                }
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Private Helper Methods
    private func makeRequest(url: URL, supermarket: String) -> AnyPublisher<Data, SupermarketAPIError> {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKeys[supermarket] ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        return makeRequest(request: request, supermarket: supermarket)
    }
    
    private func makeRequest(request: URLRequest, supermarket: String) -> AnyPublisher<Data, SupermarketAPIError> {
        return session.dataTaskPublisher(for: request)
            .map(\.data)
            .mapError { error in
                SupermarketAPIError.networkError(error)
            }
            .eraseToAnyPublisher()
    }
}

// MARK: - Store Location Model
struct StoreLocation: Codable, Identifiable {
    let id: String
    let name: String
    let address: String
    let city: String
    let latitude: Double
    let longitude: Double
    let phone: String?
    let openingHours: [String: String]
    let isOpen: Bool
    let distance: Double?
}

// MARK: - Mock Data for Development
extension LithuanianSupermarketAPI {
    func generateMockProducts(for query: String) -> [APIProduct] {
        let mockProducts = [
            ("Milk", "Dairy", "Pieno žvaigždės", "pienas"),
            ("Bread", "Bakery", "Vilniaus duona", "duona"),
            ("Apples", "Produce", nil, "obuoliai"),
            ("Chicken", "Meat", "Vičiūnų", "vištiena"),
            ("Rice", "Pantry", "Uncle Ben's", "ryžiai"),
            ("Cheese", "Dairy", "Džiugas", "sūris"),
            ("Potatoes", "Produce", nil, "bulvės"),
            ("Eggs", "Dairy", "Kiaulės", "kiaušiniai"),
            ("Tomatoes", "Produce", nil, "pomidorai"),
            ("Yogurt", "Dairy", "Rokiskio", "jogurtas")
        ]
        
        return mockProducts.compactMap { (name, category, brand, lithuanianName) in
            // Check if query matches the product
            let searchTerms = [name.lowercased(), lithuanianName.lowercased(), category.lowercased()]
            let brandSearch = brand?.lowercased() ?? ""
            let allSearchTerms = searchTerms + [brandSearch]
            
            guard allSearchTerms.contains(where: { $0.contains(query.lowercased()) }) else {
                return nil
            }
            
            let supermarket = Supermarket.sampleSupermarkets.randomElement()!
            let basePrice = generateBasePrice(for: category)
            let variation = Double.random(in: 0.8...1.3)
            let finalPrice = round((basePrice * variation) * 100) / 100
            let isOnSale = Double.random(in: 0...1) < 0.2
            let originalPrice = isOnSale ? round((finalPrice * Double.random(in: 1.1...1.4)) * 100) / 100 : nil
            
            return APIProduct(
                id: UUID().uuidString,
                name: name,
                brand: brand,
                category: category,
                barcode: generateBarcode(),
                imageUrl: "https://example.com/images/\(name.lowercased()).jpg",
                unit: "vnt",
                price: finalPrice,
                originalPrice: originalPrice,
                isOnSale: isOnSale,
                discountPercentage: isOnSale ? Int.random(in: 10...30) : nil,
                lastUpdated: ISO8601DateFormatter().string(from: Date()),
                supermarket: supermarket.name,
                storeId: UUID().uuidString,
                availability: ["available", "limited", "out_of_stock"].randomElement()!
            )
        }
    }
    
    private func generateBasePrice(for category: String) -> Double {
        switch category.lowercased() {
        case "dairy":
            return Double.random(in: 1.5...4.0)
        case "produce":
            return Double.random(in: 0.8...3.0)
        case "meat":
            return Double.random(in: 3.0...12.0)
        case "bakery":
            return Double.random(in: 1.0...3.0)
        case "pantry":
            return Double.random(in: 0.5...6.0)
        default:
            return Double.random(in: 1.0...8.0)
        }
    }
    
    private func generateBarcode() -> String {
        return String(Int.random(in: 1000000000000...9999999999999))
    }
}
