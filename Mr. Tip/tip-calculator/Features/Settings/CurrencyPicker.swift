import SwiftUI

struct CurrencyPicker: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var currency: String
    private let options = ["USD", "EUR", "GBP", "INR", "CAD", "AUD", "JPY", "SGD", "AED", "CHF", "NZD", "SEK"]
    var body: some View {
        NavigationStack {
            List(options, id: \.self) { code in
                Button {
                    currency = code
                    dismiss()
                } label: {
                    HStack {
                        Text(code).font(.system(.body, design: .rounded).weight(.semibold))
                        Spacer()
                        Text(Locale.current.localizedString(forCurrencyCode: code) ?? code)
                            .foregroundStyle(.secondary)
                        if currency == code { Image(systemName: "checkmark").foregroundStyle(Palette.accent) }
                    }
                }
                .foregroundStyle(Palette.ink)
            }
            .navigationTitle("Currency")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }
}
