import SwiftUI

struct PriceComparisonView: View {
    @EnvironmentObject var groceryListManager: GroceryListManager
    @StateObject private var priceService = PriceService()
    @State private var comparisons: [SupermarketComparison] = []
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            VStack {
                if groceryListManager.currentList == nil || groceryListManager.currentList!.items.isEmpty {
                    EmptyComparisonView()
                } else {
                    if isLoading {
                        ProgressView("Comparing prices...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if comparisons.isEmpty {
                        NoComparisonView()
                    } else {
                        ComparisonListView(comparisons: comparisons)
                    }
                }
            }
            .navigationTitle("Price Comparison")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Refresh") {
                        refreshPrices()
                    }
                    .disabled(isLoading)
                }
            }
            .onAppear {
                refreshPrices()
            }
        }
    }
    
    private func refreshPrices() {
        guard let currentList = groceryListManager.currentList,
              !currentList.items.isEmpty else { return }
        
        isLoading = true
        
        let products = currentList.items.map { $0.product }
        priceService.fetchPrices(for: products)
        
        // Simulate processing time
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            comparisons = priceService.getBestPrices(for: currentList)
            isLoading = false
        }
    }
}

struct EmptyComparisonView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.bar")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No Items to Compare")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Add items to your grocery list to see price comparisons across different supermarkets")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
        }
    }
}

struct NoComparisonView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            
            Text("No Price Data Available")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Unable to find price information for the items in your list. Try refreshing or check your internet connection.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal)
        }
    }
}

struct ComparisonListView: View {
    let comparisons: [SupermarketComparison]
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(Array(comparisons.enumerated()), id: \.element.id) { index, comparison in
                    SupermarketComparisonCard(
                        comparison: comparison,
                        rank: index + 1,
                        isBest: index == 0,
                        allComparisons: comparisons
                    )
                }
            }
            .padding()
        }
    }
}

struct SupermarketComparisonCard: View {
    let comparison: SupermarketComparison
    let rank: Int
    let isBest: Bool
    let allComparisons: [SupermarketComparison]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(comparison.supermarket.name)
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        if isBest {
                            Text("BEST DEAL")
                                .font(.caption)
                                .fontWeight(.bold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(4)
                        }
                    }
                    
                    if let website = comparison.supermarket.website {
                        Text(website)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Total")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("$\(comparison.totalPrice, specifier: "%.2f")")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(isBest ? .green : .primary)
                }
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Item Prices")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                ForEach(comparison.itemPrices) { price in
                    ItemPriceRow(price: price)
                }
            }
            
            if isBest && allComparisons.count > 1 {
                let savings = allComparisons.last!.totalPrice - comparison.totalPrice
                HStack {
                    Image(systemName: "dollarsign.circle.fill")
                        .foregroundColor(.green)
                    Text("You save $\(savings, specifier: "%.2f") compared to the most expensive option")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                .padding(.top, 8)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isBest ? Color.green : Color.clear, lineWidth: 2)
        )
    }
}

struct ItemPriceRow: View {
    let price: ProductPrice
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(price.product.name)
                    .font(.caption)
                    .fontWeight(.medium)
                
                if let brand = price.product.brand {
                    Text(brand)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            HStack(spacing: 4) {
                if price.isOnSale {
                    if let originalPrice = price.originalPrice {
                        Text("$\(originalPrice, specifier: "%.2f")")
                            .font(.caption2)
                            .strikethrough()
                            .foregroundColor(.secondary)
                    }
                    
                    Text("$\(price.price, specifier: "%.2f")")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.red)
                } else {
                    Text("$\(price.price, specifier: "%.2f")")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                
                Text("/\(price.unit)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    PriceComparisonView()
        .environmentObject(GroceryListManager())
}
