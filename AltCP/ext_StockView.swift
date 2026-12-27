//  Created by Tanaka Hiroshi on 2025/05/15.
import SwiftUI

// MARK: - Helper function extension
extension StockView {
    /// Obtain the array of the detailed code related info:
    /// [code, name, market, capital, feat, category]
    func findInfo(_ code: String) -> [String] {
        env.info(for: code)
    }

    func findNext(_ code: String) -> [String] {
        guard !codes.isEmpty else { return [] }
        for i in codes.indices {
            if codes[i].first == code {
                return i + 1 < codes.count ? codes[i + 1] : codes[0]
            }
        }
        return []
    }

    func codeInfo(_ scPos: Int?) -> String {
        guard let scPos, codes.indices.contains(scPos), codes[scPos].count >= 2 else {
            return "Not Found"
        }
        return codes[scPos][0] + codes[scPos][1]
    }
}
