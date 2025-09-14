import Foundation
import Combine

class PriceService: ObservableObject {
    @Published var productPrices: [ProductPrice] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    private let lithuanianAPI = LithuanianSupermarketAPI.shared
    private let webScrapingService = WebScrapingService.shared
    private let realWebScrapingService = RealWebScrapingService.shared
    
    init() {
        loadSampleData()
    }
    
    func fetchPrices(for products: [Product]) {
        isLoading = true
        errorMessage = nil
        
        // Use real web scraping to get actual prices from supermarket websites
        fetchRealPricesFromWebsites(products)
    }
    
    private func fetchRealPricesFromWebsites(_ products: [Product]) {
        let publishers = products.map { product in
            realWebScrapingService.searchProducts(query: product.name)
                .map { scrapedProducts in
                    self.convertScrapedProductsToProductPrices(scrapedProducts, originalProduct: product)
                }
        }
        
        Publishers.MergeMany(publishers)
            .collect()
            .sink { [weak self] allProductPrices in
                DispatchQueue.main.async {
                    self?.processScrapedPrices(allProductPrices.flatMap { $0 })
                }
            }
            .store(in: &cancellables)
    }
    
    private func convertScrapedProductsToProductPrices(_ scrapedProducts: [ScrapedProduct], originalProduct: Product) -> [ProductPrice] {
        return scrapedProducts.compactMap { scrapedProduct in
            guard let supermarket = Supermarket.sampleSupermarkets.first(where: { $0.name == scrapedProduct.supermarket }) else {
                return nil
            }
            
            return ProductPrice(
                product: originalProduct,
                supermarket: supermarket,
                price: scrapedProduct.price,
                unit: scrapedProduct.unit,
                isOnSale: scrapedProduct.isOnSale,
                originalPrice: scrapedProduct.originalPrice
            )
        }
    }
    
    private func processScrapedPrices(_ newPrices: [ProductPrice]) {
        // Remove existing prices for these products and add new ones
        let productIds = Set(newPrices.map { $0.product.id })
        productPrices.removeAll { productIds.contains($0.product.id) }
        productPrices.append(contentsOf: newPrices)
        
        isLoading = false
        
        if newPrices.isEmpty {
            errorMessage = "No prices found for the searched products"
        } else {
            errorMessage = nil
        }
    }
    
    private func fetchPricesFromLithuanianSupermarkets(_ products: [Product]) {
        // Generate mock data using the Lithuanian API structure
        var newPrices: [ProductPrice] = []
        
        for product in products {
            // Generate mock API products for each product
            let mockAPIProducts = lithuanianAPI.generateMockProducts(for: product.name)
            
            for apiProduct in mockAPIProducts {
                // Find the corresponding supermarket
                if let supermarket = Supermarket.sampleSupermarkets.first(where: { $0.name == apiProduct.supermarket }) {
                    let productPrice = ProductPrice(
                        product: product,
                        supermarket: supermarket,
                        price: apiProduct.price,
                        unit: apiProduct.unit,
                        isOnSale: apiProduct.isOnSale,
                        originalPrice: apiProduct.originalPrice
                    )
                    newPrices.append(productPrice)
                }
            }
        }
        
        // Remove existing prices for these products and add new ones
        productPrices.removeAll { price in
            products.contains { $0.id == price.product.id }
        }
        productPrices.append(contentsOf: newPrices)
        
        isLoading = false
    }
    
    private func generatePricesForProducts(_ products: [Product]) {
        var newPrices: [ProductPrice] = []
        
        for product in products {
            for supermarket in Supermarket.sampleSupermarkets {
                // Generate realistic price variations
                let basePrice = generateBasePrice(for: product)
                let variation = Double.random(in: 0.8...1.3)
                let finalPrice = basePrice * variation
                let isOnSale = Double.random(in: 0...1) < 0.2 // 20% chance of being on sale
                let originalPrice = isOnSale ? finalPrice * Double.random(in: 1.1...1.4) : nil
                
                let price = ProductPrice(
                    product: product,
                    supermarket: supermarket,
                    price: round(finalPrice * 100) / 100, // Round to 2 decimal places
                    unit: "each",
                    isOnSale: isOnSale,
                    originalPrice: originalPrice != nil ? round(originalPrice! * 100) / 100 : nil
                )
                newPrices.append(price)
            }
        }
        
        // Remove existing prices for these products and add new ones
        productPrices.removeAll { price in
            products.contains { $0.id == price.product.id }
        }
        productPrices.append(contentsOf: newPrices)
    }
    
    private func generateBasePrice(for product: Product) -> Double {
        switch product.category.lowercased() {
        case "dairy":
            return Double.random(in: 2.0...6.0)
        case "produce":
            return Double.random(in: 1.0...4.0)
        case "meat":
            return Double.random(in: 5.0...15.0)
        case "bakery":
            return Double.random(in: 1.5...4.0)
        case "pantry":
            return Double.random(in: 1.0...8.0)
        default:
            return Double.random(in: 1.0...10.0)
        }
    }
    
    func getBestPrices(for groceryList: GroceryList) -> [SupermarketComparison] {
        var supermarketTotals: [UUID: Double] = [:]
        var supermarketDetails: [UUID: [ProductPrice]] = [:]
        
        // Initialize totals for each supermarket
        for supermarket in Supermarket.sampleSupermarkets {
            supermarketTotals[supermarket.id] = 0.0
            supermarketDetails[supermarket.id] = []
        }
        
        // Calculate total price for each supermarket
        for item in groceryList.items {
            let itemPrices = productPrices.filter { $0.product.id == item.product.id }
            
            for price in itemPrices {
                let totalPrice = price.price * Double(item.quantity)
                supermarketTotals[price.supermarket.id]? += totalPrice
                supermarketDetails[price.supermarket.id]?.append(price)
            }
        }
        
        // Create comparison objects
        var comparisons: [SupermarketComparison] = []
        for supermarket in Supermarket.sampleSupermarkets {
            if let total = supermarketTotals[supermarket.id], total > 0 {
                let comparison = SupermarketComparison(
                    supermarket: supermarket,
                    totalPrice: total,
                    itemPrices: supermarketDetails[supermarket.id] ?? []
                )
                comparisons.append(comparison)
            }
        }
        
        // Sort by total price (cheapest first)
        return comparisons.sorted { $0.totalPrice < $1.totalPrice }
    }
    
    private func loadSampleData() {
        // Load some sample prices for demonstration
        let sampleProducts = Product.sampleProducts
        generatePricesForProducts(sampleProducts)
    }
}

struct SupermarketComparison: Identifiable {
    let id = UUID()
    let supermarket: Supermarket
    let totalPrice: Double
    let itemPrices: [ProductPrice]
    
    var savings: Double? {
        // This would be calculated against the most expensive option
        return nil
    }
}
