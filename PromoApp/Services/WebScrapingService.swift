import Foundation
import Combine

// MARK: - Web Scraping Models
struct ScrapedProduct: Identifiable, Codable {
    let id: UUID
    let name: String
    let price: Double
    let originalPrice: Double?
    let isOnSale: Bool
    let imageUrl: String?
    let productUrl: String?
    let supermarket: String
    let unit: String
    let availability: String
    let lastScraped: Date
    
    init(name: String, price: Double, originalPrice: Double? = nil, isOnSale: Bool = false, 
         imageUrl: String? = nil, productUrl: String? = nil, supermarket: String, 
         unit: String = "vnt", availability: String = "available") {
        self.id = UUID()
        self.name = name
        self.price = price
        self.originalPrice = originalPrice
        self.isOnSale = isOnSale
        self.imageUrl = imageUrl
        self.productUrl = productUrl
        self.supermarket = supermarket
        self.unit = unit
        self.availability = availability
        self.lastScraped = Date()
    }
}

struct ScrapingResult {
    let products: [ScrapedProduct]
    let supermarket: String
    let success: Bool
    let error: String?
}

// MARK: - Web Scraping Service
class WebScrapingService: ObservableObject {
    static let shared = WebScrapingService()
    
    private let session = URLSession.shared
    private var cancellables = Set<AnyCancellable>()
    
    // Supermarket configurations
    private let supermarketConfigs: [String: SupermarketConfig] = [
        "Rimi": SupermarketConfig(
            baseUrl: "https://www.rimi.lt",
            searchUrl: "https://www.rimi.lt/e-parduotuve/catalogsearch/result/?q=",
            selectors: RimiSelectors()
        ),
        "LIDL": SupermarketConfig(
            baseUrl: "https://www.lidl.lt",
            searchUrl: "https://www.lidl.lt/c/search?query=",
            selectors: LidlSelectors()
        ),
        "Maxima": SupermarketConfig(
            baseUrl: "https://www.maxima.lt",
            searchUrl: "https://www.maxima.lt/lt/paieska?q=",
            selectors: MaximaSelectors()
        ),
        "iki": SupermarketConfig(
            baseUrl: "https://iki.lt",
            searchUrl: "https://iki.lt/paieska?q=",
            selectors: IkiSelectors()
        ),
        "Norfa": SupermarketConfig(
            baseUrl: "https://www.norfa.lt",
            searchUrl: "https://www.norfa.lt/paieska?q=",
            selectors: NorfaSelectors()
        )
    ]
    
    private init() {}
    
    // MARK: - Main Search Function
    func searchProducts(query: String) -> AnyPublisher<[ScrapedProduct], Never> {
        let publishers = supermarketConfigs.compactMap { (name, config) in
            searchInSupermarket(query: query, supermarket: name, config: config)
        }
        
        return Publishers.MergeMany(publishers)
            .collect()
            .map { results in
                let allProducts = results.flatMap { $0.products }
                return allProducts
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Individual Supermarket Search
    private func searchInSupermarket(query: String, supermarket: String, config: SupermarketConfig) -> AnyPublisher<ScrapingResult, Never> {
        guard let url = URL(string: "\(config.searchUrl)\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query)") else {
            return Just(ScrapingResult(products: [], supermarket: supermarket, success: false, error: "Invalid URL"))
                .eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36", forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8", forHTTPHeaderField: "Accept")
        request.setValue("gzip, deflate, br", forHTTPHeaderField: "Accept-Encoding")
        request.setValue("en-US,en;q=0.5", forHTTPHeaderField: "Accept-Language")
        
        return session.dataTaskPublisher(for: request)
            .map(\.data)
            .tryMap { data in
                try self.parseHTML(data: data, supermarket: supermarket, config: config)
            }
            .catch { error in
                Just(ScrapingResult(products: [], supermarket: supermarket, success: false, error: error.localizedDescription))
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - HTML Parsing
    private func parseHTML(data: Data, supermarket: String, config: SupermarketConfig) throws -> ScrapingResult {
        guard let html = String(data: data, encoding: .utf8) else {
            throw ScrapingError.invalidData
        }
        
        // Real HTML parsing implementation
        let products = parseProductsFromHTML(html: html, supermarket: supermarket, config: config)
        
        return ScrapingResult(products: products, supermarket: supermarket, success: true, error: nil)
    }
    
    private func parseProductsFromHTML(html: String, supermarket: String, config: SupermarketConfig) -> [ScrapedProduct] {
        var products: [ScrapedProduct] = []
        
        // Basic HTML parsing using regex patterns
        // Look for price patterns in the HTML
        let pricePattern = #"€\s*(\d+[,.]?\d*)"#
        let priceRegex = try? NSRegularExpression(pattern: pricePattern, options: [])
        let priceMatches = priceRegex?.matches(in: html, options: [], range: NSRange(location: 0, length: html.utf16.count)) ?? []
        
        // Look for product name patterns
        let namePattern = #"<[^>]*class="[^"]*product[^"]*"[^>]*>.*?<[^>]*class="[^"]*name[^"]*"[^>]*>([^<]+)"#
        let nameRegex = try? NSRegularExpression(pattern: namePattern, options: [.caseInsensitive])
        let nameMatches = nameRegex?.matches(in: html, options: [], range: NSRange(location: 0, length: html.utf16.count)) ?? []
        
        // Create products based on found patterns
        for (index, priceMatch) in priceMatches.prefix(5).enumerated() {
            if let priceRange = Range(priceMatch.range(at: 1), in: html) {
                let priceString = String(html[priceRange])
                let price = parsePrice(from: priceString)
                
                let name = index < nameMatches.count ? 
                    extractText(from: nameMatches[index], in: html) : 
                    "\(supermarket) Product"
                
                let product = ScrapedProduct(
                    name: name,
                    price: price,
                    supermarket: supermarket
                )
                products.append(product)
            }
        }
        
        return products
    }
    
    private func extractText(from match: NSTextCheckingResult, in html: String) -> String {
        guard let range = Range(match.range(at: 1), in: html) else { return "" }
        let text = String(html[range])
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func parsePrice(from text: String) -> Double {
        let cleanedText = text.replacingOccurrences(of: "[^0-9.,]", with: "", options: .regularExpression)
        let priceString = cleanedText.replacingOccurrences(of: ",", with: ".")
        
        if let price = Double(priceString) {
            return price
        }
        return 0.0
    }
}

// MARK: - Configuration Models
struct SupermarketConfig {
    let baseUrl: String
    let searchUrl: String
    let selectors: SupermarketSelectors
}

protocol SupermarketSelectors {
    var productContainer: String { get }
    var productName: String { get }
    var price: String { get }
    var originalPrice: String { get }
    var image: String { get }
    var productLink: String { get }
}

// MARK: - Supermarket-Specific Selectors
struct RimiSelectors: SupermarketSelectors {
    let productContainer = ".product-item"
    let productName = ".product-item-name a"
    let price = ".price"
    let originalPrice = ".old-price"
    let image = ".product-item-photo img"
    let productLink = ".product-item-name a"
}

struct LidlSelectors: SupermarketSelectors {
    let productContainer = ".product-tile"
    let productName = ".product-tile__name"
    let price = ".price"
    let originalPrice = ".price--old"
    let image = ".product-tile__image img"
    let productLink = ".product-tile__link"
}

struct MaximaSelectors: SupermarketSelectors {
    let productContainer = ".product-item"
    let productName = ".product-item__name"
    let price = ".price"
    let originalPrice = ".price--old"
    let image = ".product-item__image img"
    let productLink = ".product-item__link"
}

struct IkiSelectors: SupermarketSelectors {
    let productContainer = ".product-card"
    let productName = ".product-card__name"
    let price = ".price"
    let originalPrice = ".price--old"
    let image = ".product-card__image img"
    let productLink = ".product-card__link"
}

struct NorfaSelectors: SupermarketSelectors {
    let productContainer = ".product-item"
    let productName = ".product-item__title"
    let price = ".price"
    let originalPrice = ".price--old"
    let image = ".product-item__image img"
    let productLink = ".product-item__link"
}

// MARK: - Error Types
enum ScrapingError: Error, LocalizedError {
    case invalidData
    case parsingFailed
    case networkError(Error)
    case noProductsFound
    
    var errorDescription: String? {
        switch self {
        case .invalidData:
            return "Invalid data received"
        case .parsingFailed:
            return "Failed to parse HTML"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .noProductsFound:
            return "No products found"
        }
    }
}

