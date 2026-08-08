import Foundation

/// Money is stored as integer minor units, so all conversion happens here where it
/// can be tested against locale separators and junk input.
enum PriceFormatting {
    /// Accepts "12.50", "12,50", "$12.50", "12" — anything the user might type.
    /// Returns nil for empty or unparseable input rather than guessing at zero.
    static func minorUnits(fromUserInput input: String) -> Int? {
        let allowed = input.filter { $0.isNumber || $0 == "." || $0 == "," }
        if allowed.isEmpty {
            return nil
        }

        // Whichever separator appears last is the decimal one: "1,299.50" and
        // "1.299,50" both mean the same amount.
        let normalized = normalizeSeparators(allowed)
        guard let amount = Double(normalized) else {
            return nil
        }
        if amount < 0 {
            return nil
        }
        return Int((amount * 100).rounded())
    }

    static func userInput(fromMinorUnits minorUnits: Int?) -> String {
        guard let minorUnits else {
            return ""
        }
        let major = Double(minorUnits) / 100
        return String(format: "%.2f", major)
    }

    static func displayString(minorUnits: Int?, currencyCode: String?) -> String? {
        guard let minorUnits else {
            return nil
        }
        let amount = Decimal(minorUnits) / 100
        let code = currencyCode ?? Locale.current.currency?.identifier ?? "USD"
        return amount.formatted(.currency(code: code))
    }

    private static func normalizeSeparators(_ input: String) -> String {
        let lastDot = input.lastIndex(of: ".")
        let lastComma = input.lastIndex(of: ",")

        var decimalSeparator: Character?
        if let lastDot, let lastComma {
            if lastDot > lastComma {
                decimalSeparator = "."
            } else {
                decimalSeparator = ","
            }
        } else if lastDot != nil {
            decimalSeparator = "."
        } else if lastComma != nil {
            decimalSeparator = ","
        }

        guard let decimalSeparator else {
            return input
        }

        var result = ""
        let separatorIndex = input.lastIndex(of: decimalSeparator)
        for index in input.indices {
            let character = input[index]
            if character == "." || character == "," {
                if index == separatorIndex {
                    result.append(".")
                }
                // Grouping separators are dropped.
                continue
            }
            result.append(character)
        }
        return result
    }
}
