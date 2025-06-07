//  Created by Tanaka Hiroshi on 2024/10/01.
import Foundation
import NWer
@Observable
class AppState {
  var typ: Typ = .dy
  var limit: Int = CANNUMSMA
  var titleBar: String = "browse history"
  var codes: [[String]] = []
  var selection: String? = nil
  var mode: Mode = .full
  init() {
    do {
      print("QuerryCodeTbl")
      codes = try Task.sync {
        try await Networker.queryCodeTbl(
          DBPath.dbPath(1), DBPath.dbPath(2))
      }
    } catch {
      print("error: \(error)")
    }
  }
}
