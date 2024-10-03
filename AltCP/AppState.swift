//
//
//  Created by Tanaka Hiroshi on 2024/10/01.
//
import Foundation

class AppState: ObservableObject {
  @Published var isShown: Bool = false
}
import SwiftData

@Model
final class Item {
  var selected: String = "0000"

  init(selected: String) {
    self.selected = selected
  }
}
