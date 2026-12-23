import Foundation

struct PremiumItem: Identifiable {
    let id = UUID()
    var name: String
    var unitPrice: Decimal
    var quantity: Int
    var people: Set<String>
    var amount: Decimal { unitPrice * Decimal(quantity) }
}
