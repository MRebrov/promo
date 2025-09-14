import Foundation
import Combine

// MARK: - Real Web Scraping Service
class RealWebScrapingService: ObservableObject {
    static let shared = RealWebScrapingService()
    
    private let session = URLSession.shared
    private var cancellables = Set<AnyCancellable>()
    
    // Real supermarket search URLs based on the actual websites
    private let searchUrls: [String: String] = [
        "Rimi": "https://www.rimi.lt/e-parduotuve/catalogsearch/result/?q=",
        "LIDL": "https://www.lidl.lt/c/search?query=",
        "Maxima": "https://www.maxima.lt/lt/paieska?q=",
        "iki": "https://iki.lt/paieska?q=",
        "Norfa": "https://www.norfa.lt/paieska?q="
    ]
    
    private init() {}
    
    // MARK: - Search Products
    func searchProducts(query: String) -> AnyPublisher<[ScrapedProduct], Never> {
        let publishers = searchUrls.compactMap { (supermarket, url) in
            searchInSupermarket(query: query, supermarket: supermarket, url: url)
        }
        
        return Publishers.MergeMany(publishers)
            .collect()
            .map { results in
                results.flatMap { $0 }
            }
            .eraseToAnyPublisher()
    }
    
    private func searchInSupermarket(query: String, supermarket: String, url: String) -> AnyPublisher<[ScrapedProduct], Never> {
        guard let searchURL = URL(string: "\(url)\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query)") else {
            return Just([]).eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: searchURL)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36", forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8", forHTTPHeaderField: "Accept")
        request.setValue("gzip, deflate, br", forHTTPHeaderField: "Accept-Encoding")
        request.setValue("en-US,en;q=0.5", forHTTPHeaderField: "Accept-Language")
        request.setValue("https://www.google.com/", forHTTPHeaderField: "Referer")
        
        return session.dataTaskPublisher(for: request)
            .map(\.data)
            .map { data in
                self.parseProductsFromHTML(data: data, supermarket: supermarket, query: query)
            }
            .catch { error in
                print("Error scraping \(supermarket): \(error)")
                return Just([ScrapedProduct]())
            }
            .eraseToAnyPublisher()
    }
    
    private func parseProductsFromHTML(data: Data, supermarket: String, query: String) -> [ScrapedProduct] {
        guard let html = String(data: data, encoding: .utf8) else {
            return []
        }
        
        // Basic HTML parsing using regex patterns
        let products = parseProductsFromHTML(html: html, supermarket: supermarket, query: query)
        
        return products
    }
    
    private func parseProductsFromHTML(html: String, supermarket: String, query: String) -> [ScrapedProduct] {
        var products: [ScrapedProduct] = []
        
        // This is a simplified parser - in production, you would use a proper HTML parser
        // For now, we'll extract basic information using regex patterns
        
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
                    "\(query) - \(supermarket)"
                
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
