import Foundation
import SwiftUI

class GroceryListManager: ObservableObject {
    @Published var groceryLists: [GroceryList] = []
    @Published var currentList: GroceryList?
    
    init() {
        loadGroceryLists()
        if currentList == nil && !groceryLists.isEmpty {
            currentList = groceryLists.first
        } else if currentList == nil {
            // Create a default list if none exists
            createNewList(name: "My Shopping List")
        }
    }
    
    func createNewList(name: String) {
        let newList = GroceryList(name: name)
        groceryLists.append(newList)
        currentList = newList
        saveGroceryLists()
    }
    
    func addItem(_ product: Product, quantity: Int = 1) {
        guard let currentList = currentList else { return }
        
        if let existingItem = currentList.items.first(where: { $0.product.id == product.id }) {
            existingItem.quantity += quantity
        } else {
            let newItem = GroceryListItem(product: product, quantity: quantity)
            currentList.items.append(newItem)
        }
        saveGroceryLists()
    }
    
    func removeItem(_ item: GroceryListItem) {
        guard let currentList = currentList else { return }
        currentList.items.removeAll { $0.id == item.id }
        saveGroceryLists()
    }
    
    func updateItemQuantity(_ item: GroceryListItem, quantity: Int) {
        guard let currentList = currentList else { return }
        if let index = currentList.items.firstIndex(where: { $0.id == item.id }) {
            currentList.items[index].quantity = max(1, quantity)
            saveGroceryLists()
        }
    }
    
    private func saveGroceryLists() {
        if let encoded = try? JSONEncoder().encode(groceryLists) {
            UserDefaults.standard.set(encoded, forKey: "GroceryLists")
        }
    }
    
    private func loadGroceryLists() {
        if let data = UserDefaults.standard.data(forKey: "GroceryLists"),
           let decoded = try? JSONDecoder().decode([GroceryList].self, from: data) {
            groceryLists = decoded
        }
    }
}

class GroceryList: ObservableObject, Identifiable, Codable {
    let id: UUID
    @Published var name: String
    @Published var items: [GroceryListItem] = []
    @Published var createdDate: Date
    
    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdDate = Date()
    }
    
    enum CodingKeys: String, CodingKey {
        case id, name, items, createdDate
    }
    
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        items = try container.decode([GroceryListItem].self, forKey: .items)
        createdDate = try container.decode(Date.self, forKey: .createdDate)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(items, forKey: .items)
        try container.encode(createdDate, forKey: .createdDate)
    }
}

class GroceryListItem: ObservableObject, Identifiable, Codable {
    let id: UUID
    @Published var product: Product
    @Published var quantity: Int
    @Published var isCompleted: Bool = false
    
    init(product: Product, quantity: Int = 1) {
        self.id = UUID()
        self.product = product
        self.quantity = quantity
    }
    
    enum CodingKeys: String, CodingKey {
        case id, product, quantity, isCompleted
    }
    
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        product = try container.decode(Product.self, forKey: .product)
        quantity = try container.decode(Int.self, forKey: .quantity)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(product, forKey: .product)
        try container.encode(quantity, forKey: .quantity)
        try container.encode(isCompleted, forKey: .isCompleted)
    }
}
