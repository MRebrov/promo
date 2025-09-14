import Foundation

struct Supermarket: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let logo: String?
    let website: String?
    let address: String?
    let isOnline: Bool
    
    init(name: String, logo: String? = nil, website: String? = nil, address: String? = nil, isOnline: Bool = true) {
        self.id = UUID()
        self.name = name
        self.logo = logo
        self.website = website
        self.address = address
        self.isOnline = isOnline
    }
}

extension Supermarket {
    static let sampleSupermarkets = [
        Supermarket(name: "LIDL", website: "lidl.lt", isOnline: true),
        Supermarket(name: "Rimi", website: "rimi.lt", isOnline: true),
        Supermarket(name: "Maxima", website: "maxima.lt", isOnline: true),
        Supermarket(name: "iki", website: "iki.lt", isOnline: true),
        Supermarket(name: "Norfa", website: "norfa.lt", isOnline: true)
    ]
}
