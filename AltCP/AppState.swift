//  Created by Tanaka Hiroshi on 2024/10/01.
import Foundation
import NWer

@MainActor
@Observable
class AppState {
    var typ: Typ = .dy
    var limit: Int = CANNUMSMA
    var titleBar: String = "browse history"
    var codes: [[String]] = [] {
        didSet {
            rebuildLookupCaches()
        }
    }
    var selection: String? = nil
    var mode: Mode = .full
    var showMA: Bool = true
    var showDeviation: Bool = true
    var maKind: MovingAverageKind = .sma
    var isLoadingCodes: Bool = false
    var loadError: String? = nil

    @ObservationIgnored private var codeMap: [String: [String]] = [:]
    @ObservationIgnored private var codeIndexMap: [String: Int] = [:]

    func loadCodes() async {
        guard !isLoadingCodes, codes.isEmpty else { return }
        isLoadingCodes = true
        loadError = nil
        defer { isLoadingCodes = false }

        do {
            codes = try await Networker.queryCodeTbl(
                DBPath.dbPath(1),
                DBPath.dbPath(2)
            )
        } catch {
            loadError = error.localizedDescription
            print("AppState.loadCodes error: \(error)")
        }
    }

    func info(for ticker: String) -> [String] {
        codeMap[ticker] ?? ["Not Found"]
    }

    func index(for ticker: String) -> Int? {
        codeIndexMap[ticker]
    }

    private func rebuildLookupCaches() {
        var map: [String: [String]] = [:]
        var indexMap: [String: Int] = [:]
        map.reserveCapacity(codes.count)
        indexMap.reserveCapacity(codes.count)
        for (idx, row) in codes.enumerated() {
            if let code = row.first {
                map[code] = row
                indexMap[code] = idx
            }
        }
        codeMap = map
        codeIndexMap = indexMap
    }
}
