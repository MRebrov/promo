import SwiftUI

struct ContentView: View {
    @StateObject private var groceryListManager = GroceryListManager()
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            GroceryListView()
                .environmentObject(groceryListManager)
                .tabItem {
                    Image(systemName: "list.bullet")
                    Text("Grocery List")
                }
                .tag(0)
            
            PriceComparisonView()
                .environmentObject(groceryListManager)
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Price Comparison")
                }
                .tag(1)
        }
        .accentColor(.green)
    }
}

#Preview {
    ContentView()
}
