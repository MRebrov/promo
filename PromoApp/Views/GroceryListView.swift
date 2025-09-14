import SwiftUI

struct GroceryListView: View {
    @EnvironmentObject var groceryListManager: GroceryListManager
    @StateObject private var priceService = PriceService()
    @State private var showingAddItem = false
    @State private var showingNewList = false
    @State private var newListName = ""
    
    var body: some View {
        NavigationView {
            VStack {
                if let currentList = groceryListManager.currentList {
                    if currentList.items.isEmpty {
                        EmptyListStateView()
                    } else {
                        List {
                            ForEach(currentList.items) { item in
                                GroceryListItemView(item: item)
                                    .environmentObject(groceryListManager)
                            }
                            .onDelete(perform: deleteItems)
                        }
                    }
                } else {
                    EmptyStateView()
                }
            }
            .navigationTitle("Grocery List")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("New List") {
                        showingNewList = true
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Item") {
                        showingAddItem = true
                    }
                    .disabled(groceryListManager.currentList == nil)
                }
            }
            .sheet(isPresented: $showingAddItem) {
                AddItemView()
                    .environmentObject(groceryListManager)
                    .environmentObject(priceService)
            }
            .sheet(isPresented: $showingNewList) {
                NewListSheet(newListName: $newListName, isPresented: $showingNewList)
                    .environmentObject(groceryListManager)
            }
        }
    }
    
    private func deleteItems(offsets: IndexSet) {
        guard let currentList = groceryListManager.currentList else { return }
        for index in offsets {
            groceryListManager.removeItem(currentList.items[index])
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "cart")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No Grocery List")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Create a new list to start adding items and comparing prices")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

struct EmptyListStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "list.bullet")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("Your list is empty")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Tap 'Add Item' to start building your grocery list")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

struct GroceryListItemView: View {
    @EnvironmentObject var groceryListManager: GroceryListManager
    let item: GroceryListItem
    
    var body: some View {
        HStack {
            Button(action: {
                item.isCompleted.toggle()
            }) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(item.isCompleted ? .green : .gray)
                    .font(.title2)
            }
            .buttonStyle(PlainButtonStyle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.product.name)
                    .font(.headline)
                    .strikethrough(item.isCompleted)
                
                if let brand = item.product.brand {
                    Text(brand)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text(item.product.category)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(4)
            }
            
            Spacer()
            
            HStack {
                Button(action: {
                    if item.quantity > 1 {
                        groceryListManager.updateItemQuantity(item, quantity: item.quantity - 1)
                    }
                }) {
                    Image(systemName: "minus.circle")
                        .foregroundColor(.red)
                }
                .disabled(item.quantity <= 1)
                
                Text("\(item.quantity)")
                    .font(.headline)
                    .frame(minWidth: 30)
                
                Button(action: {
                    groceryListManager.updateItemQuantity(item, quantity: item.quantity + 1)
                }) {
                    Image(systemName: "plus.circle")
                        .foregroundColor(.green)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct AddItemView: View {
    @EnvironmentObject var groceryListManager: GroceryListManager
    @EnvironmentObject var priceService: PriceService
    @Environment(\.dismiss) private var dismiss
    
    @State private var searchText = ""
    @State private var selectedProduct: Product?
    
    private var filteredProducts: [Product] {
        if searchText.isEmpty {
            return Product.sampleProducts
        } else {
            return Product.sampleProducts.filter { product in
                product.name.localizedCaseInsensitiveContains(searchText) ||
                (product.brand?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                SearchBar(text: $searchText)
                
                List(filteredProducts) { product in
                    ProductRowView(product: product) {
                        groceryListManager.addItem(product)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Add Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ProductRowView: View {
    let product: Product
    let onAdd: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.headline)
                
                if let brand = product.brand {
                    Text(brand)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text(product.category)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(4)
            }
            
            Spacer()
            
            Button("Add") {
                onAdd()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 4)
    }
}

struct SearchBar: View {
    @Binding var text: String
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
            
            TextField("Search products...", text: $text)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
        .padding(.horizontal)
    }
}

struct NewListSheet: View {
    @EnvironmentObject var groceryListManager: GroceryListManager
    @Binding var newListName: String
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("List Name", text: $newListName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                
                Spacer()
            }
            .navigationTitle("New List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        if !newListName.isEmpty {
                            groceryListManager.createNewList(name: newListName)
                            newListName = ""
                            isPresented = false
                        }
                    }
                    .disabled(newListName.isEmpty)
                }
            }
        }
    }
}

#Preview {
    GroceryListView()
        .environmentObject(GroceryListManager())
}
