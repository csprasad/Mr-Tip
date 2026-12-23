import Foundation

struct TipEntry: Identifiable, Codable {
    var id = UUID()
    var date = Date()
    var subtotal: Decimal
    var tip: Decimal
    var total: Decimal
    var people: Int
    var currency: String
    var percentage: Int
    var taxAmount: Decimal? = 0
    var discountAmount: Decimal? = 0
    var tipMode: String? = "percentage"
    var kind: String? = "Quick bill"
    var splitDetails: [SavedSplitPerson]? = nil
    var items: [SavedSplitItem]? = nil
}

struct SavedSplitPerson: Codable, Identifiable {
    var id: String { name }
    var name: String
    var amount: Decimal
}

struct SavedSplitItem: Codable, Identifiable {
    var id: UUID
    var name: String
    var unitPrice: Decimal
    var quantity: Int
    var assignedPeople: [String]
}
