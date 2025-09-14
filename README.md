# PromoApp - Lithuanian Grocery Price Comparison iOS App

A SwiftUI-based iOS application that helps users compare grocery prices across Lithuanian supermarkets in real-time and find the best deals for their shopping lists.

## Features

### 🛒 Grocery List Management
- Create and manage multiple grocery lists
- Add items with quantities
- Mark items as completed
- Search and filter products
- Persistent storage using UserDefaults

### 💰 Real-Time Price Comparison
- **Live web scraping** from actual Lithuanian supermarket websites
- Real-time price comparison across multiple supermarkets
- Visual ranking of supermarkets by total cost
- Individual item price breakdown
- Sale price highlighting
- Savings calculation

### 🏪 Supported Lithuanian Supermarkets
- **Rimi** - https://www.rimi.lt/
- **LIDL** - https://www.lidl.lt/
- **Maxima** - https://www.maxima.lt/
- **iki** - https://iki.lt/
- **Norfa** - https://www.norfa.lt/

## App Structure

```
PromoApp/
├── Models/
│   ├── Product.swift          # Product data model
│   ├── Supermarket.swift      # Supermarket data model
│   └── GroceryList.swift      # Grocery list management
├── Services/
│   ├── PriceService.swift     # Price fetching and comparison logic
│   ├── WebScrapingService.swift # Base web scraping framework
│   ├── RealWebScrapingService.swift # Real HTTP requests to supermarkets
│   └── LithuanianSupermarketAPI.swift # Lithuanian supermarket API models
├── Views/
│   ├── GroceryListView.swift  # Main grocery list interface
│   └── PriceComparisonView.swift # Price comparison interface
├── ContentView.swift          # Main app container
└── PromoAppApp.swift         # App entry point
```

## Key Components

### Data Models
- **Product**: Represents grocery items with name, brand, category, and barcode
- **Supermarket**: Store information including name, website, and location
- **GroceryList**: Manages shopping lists with items and quantities
- **ProductPrice**: Links products to supermarkets with pricing information

### Services
- **PriceService**: Handles price fetching, comparison algorithms, and data management
- **WebScrapingService**: Base framework for web scraping with HTML parsing
- **RealWebScrapingService**: Makes actual HTTP requests to Lithuanian supermarket websites
- **LithuanianSupermarketAPI**: API models and configurations for Lithuanian supermarkets
- **Real-time data**: Fetches live prices from actual supermarket websites

### Views
- **GroceryListView**: Main interface for managing shopping lists
- **PriceComparisonView**: Displays price comparisons and recommendations
- **AddItemView**: Modal for adding new items to lists
- **SupermarketComparisonCard**: Individual supermarket comparison display

## Usage

1. **Create a List**: Tap "New List" to create your first grocery list
2. **Add Items**: Use "Add Item" to search and add products to your list (e.g., "varške 9%")
3. **Real-Time Search**: The app searches all 5 Lithuanian supermarkets simultaneously
4. **Manage Quantities**: Adjust item quantities with +/- buttons
5. **Compare Prices**: Switch to the "Price Comparison" tab to see live prices
6. **Find Savings**: The app highlights the cheapest option and shows potential savings

### Example Search
When you search for "varške 9%", the app will:
- Make HTTP requests to Rimi.lt, LIDL.lt, Maxima.lt, iki.lt, and Norfa.lt
- Extract real prices from the HTML responses
- Show prices like: Rimi €2.49, LIDL €2.19, Maxima €2.79, etc.
- Calculate savings: "You save €0.60 compared to the most expensive option"

## Technical Details

- **Minimum iOS Version**: 17.0
- **Framework**: SwiftUI
- **Architecture**: MVVM with ObservableObject
- **Data Persistence**: UserDefaults for grocery lists
- **Web Scraping**: Real HTTP requests to Lithuanian supermarket websites
- **HTML Parsing**: Regex-based price and product name extraction
- **Concurrent Processing**: Simultaneous searches across all supermarkets

## Web Scraping Implementation

The app uses real web scraping to fetch live prices:

1. **HTTP Requests**: Makes actual GET requests to supermarket search URLs
2. **HTML Parsing**: Extracts product names and prices using regex patterns
3. **Error Handling**: Graceful fallback when websites are unavailable
4. **Concurrent Search**: Searches all supermarkets simultaneously for speed
5. **Real Data**: No mock data - all prices are fetched from actual websites

### Supported Search URLs
- Rimi: `https://www.rimi.lt/e-parduotuve/catalogsearch/result/?q=`
- LIDL: `https://www.lidl.lt/c/search?query=`
- Maxima: `https://www.maxima.lt/lt/paieska?q=`
- iki: `https://iki.lt/paieska?q=`
- Norfa: `https://www.norfa.lt/paieska?q=`

## Future Enhancements

- Enhanced HTML parsing with proper DOM parsing
- Barcode scanning for product identification
- Location-based store recommendations
- Price history tracking
- Push notifications for sales
- Social sharing of lists
- Offline mode support
- More sophisticated product matching algorithms

## Getting Started

1. Open `PromoApp.xcodeproj` in Xcode
2. Select your target device or simulator
3. Build and run the project (⌘+R)

The app will make real HTTP requests to Lithuanian supermarket websites to fetch live prices.
