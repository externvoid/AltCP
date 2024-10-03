//  Created by Tanaka Hiroshi on 2024/10/01.
import SwiftUI
import SwiftData

@main
struct AltCPApp: App {
  var appState: AppState = .init()
    var body: some Scene {
        WindowGroup("ChartPlot") {
            ContentView()
//            .navigationTitle("ChartPlot")
            .frame(minWidth: 400, minHeight: 400)
        }
        .environmentObject(appState)
        .modelContainer(for: Item.self)
//        .windowStyle(HiddenTitleBarWindowStyle())
    }
}
