import Foundation

enum TipMath {
    static func calculate(
        _ subtotal: Decimal,
        tipPercent: Int,
        people: Int,
        taxPercent: Decimal = 0,
        discount: Decimal = 0
    ) -> (tax: Decimal, tip: Decimal, total: Decimal, each: Decimal) {
        let safeSubtotal = max(0, subtotal).roundedMoney
        let safeDiscount = min(safeSubtotal, max(0, discount)).roundedMoney
        let taxableBase = max(0, safeSubtotal - safeDiscount)
        let tax = (taxableBase * max(0, taxPercent) / 100).roundedMoney
        let tip = ((taxableBase + tax) * Decimal(max(0, tipPercent)) / 100).roundedMoney
        let total = (taxableBase + tax + tip).roundedMoney
        let count = max(1, people)
        return (tax, tip, total, (total / Decimal(count)).roundedMoney)
    }
}

extension Decimal {
    var roundedMoney: Decimal {
        var input = self
        var output = Decimal()
        NSDecimalRound(&output, &input, 2, .bankers)
        return output
    }

    /// Parses common decimal and grouping separators without silently treating
    /// a comma decimal as a thousands separator.
    static func fromUserInput(_ rawValue: String) -> Decimal? {
        var value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }

        value = value.replacingOccurrences(of: " ", with: "")
        value = value.replacingOccurrences(of: "₹", with: "")
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: "£", with: "")

        let comma = value.lastIndex(of: ",")
        let dot = value.lastIndex(of: ".")

        if let comma, let dot {
            if comma > dot {
                value = value.replacingOccurrences(of: ".", with: "")
                value = value.replacingOccurrences(of: ",", with: ".")
            } else {
                value = value.replacingOccurrences(of: ",", with: "")
            }
        } else if let comma {
            let decimals = value.distance(from: comma, to: value.endIndex) - 1
            if decimals == 3 {
                value = value.replacingOccurrences(of: ",", with: "")
            } else {
                value = value.replacingOccurrences(of: ",", with: ".")
            }
        }

        return Decimal(string: value, locale: Locale(identifier: "en_US_POSIX"))
    }
}

func money(_ value: Decimal, _ currency: String) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.currencyCode = currency
    formatter.maximumFractionDigits = 2
    formatter.minimumFractionDigits = 2
    return formatter.string(from: NSDecimalNumber(decimal: value)) ?? "\(currency) \(value)"
}
