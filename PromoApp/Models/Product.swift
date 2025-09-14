import Foundation

struct Product: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let brand: String?
    let category: String
    let barcode: String?
    
    init(name: String, brand: String? = nil, category: String = "General", barcode: String? = nil) {
        self.id = UUID()
        self.name = name
        self.brand = brand
        self.category = category
        self.barcode = barcode
    }
}

struct ProductPrice: Identifiable, Codable {
    let id: UUID
    let product: Product
    let supermarket: Supermarket
    let price: Double
    let unit: String
    let lastUpdated: Date
    let isOnSale: Bool
    let originalPrice: Double?
    
    init(product: Product, supermarket: Supermarket, price: Double, unit: String = "each", isOnSale: Bool = false, originalPrice: Double? = nil) {
        self.id = UUID()
        self.product = product
        self.supermarket = supermarket
        self.price = price
        self.unit = unit
        self.lastUpdated = Date()
        self.isOnSale = isOnSale
        self.originalPrice = originalPrice
    }
}

extension Product {
    static let sampleProducts = [
        Product(name: "Milk", brand: "Pieno žvaigždės", category: "Dairy"),
        Product(name: "Bread", brand: "Vilniaus duona", category: "Bakery"),
        Product(name: "Apples", brand: nil, category: "Produce"),
        Product(name: "Chicken", brand: "Vičiūnų", category: "Meat"),
        Product(name: "Rice", brand: "Uncle Ben's", category: "Pantry"),
        Product(name: "Cheese", brand: "Džiugas", category: "Dairy"),
        Product(name: "Potatoes", brand: nil, category: "Produce"),
        Product(name: "Eggs", brand: "Kiaulės", category: "Dairy"),
        Product(name: "Tomatoes", brand: nil, category: "Produce"),
        Product(name: "Yogurt", brand: "Rokiskio", category: "Dairy")
    ]
}
