//  Created by Tanaka Hiroshi on 2024/10/01.
import NWer
import SwiftUI

struct ContentView: View {
  @AppStorage("foo") var selStr: String = "0000,6952,9432,1301,130A"
  var sels: Queue<String> { str2Que(selStr) }
  @State var env: AppState = .init()
  @State var scrolledID: Int? = 0
  @State var pendingGoToID: Int? = nil
  var body: some View {
    Group {
    if let _ = env.selection {
      soloCodePlot()
    } else {
      let _ = print("\n <-- Start Plot\n")
      let _ = print("selStr: \(selStr), sels: \(sels.count)")
      switch env.mode {
        case .hist: multiPlot()
        case .full: fullCodesPlot()
      }
    }
    }
    .environment(env)
  }
  //
  private func multiPlot() -> some View {
    ScrollView(.vertical) {
      LazyVGrid(columns: columns, spacing: 10) {
        ForEach(sels.ar, id: \.self) {e in
          StockView(selection: .constant(e), typ: env.typ)
            .onLongPressGesture {
              env.selection = e
            }
            .draggable(e)
            .dropDestination(for: String.self) { draggedTickers, _ in
              guard let draggedTicker = draggedTickers.first else { return false }
              return reorderTicker(draggedTicker, before: e)
            }
            .frame(height: CHARTWIDTH*0.75)
            .padding(5)
            .contextMenu {
              Button(role: .destructive) {
                removeTicker(e)
              } label: {
                Label("履歴から削除", systemImage: "trash")
              }
            }
        }
      }
    } // ScrollView
    .modifier(TitleBarMnu2())
    .modifier(TitleBarBtn2())
    .modifier(TitleBarSelectBtn())
    //    .modifier(TitleBarMnu(limit: $env.limit))
    //    .modifier(TitleBarBtn(typ: $env.typ))
    .navigationTitle(env.titleBar)
    .padding(.bottom, 4.5)
    .padding([.top, .leading, .trailing], 3)
    .onAppear {
      env.titleBar = "Browse History"
    }
  }

  private func reorderTicker(_ draggedTicker: String, before targetTicker: String) -> Bool {
    var tickers = Array(sels.ar)
    guard let sourceIndex = tickers.firstIndex(of: draggedTicker),
          let targetIndex = tickers.firstIndex(of: targetTicker),
          sourceIndex != targetIndex else {
      return false
    }

    let ticker = tickers.remove(at: sourceIndex)
    guard let insertionIndex = tickers.firstIndex(of: targetTicker),
          insertionIndex != sourceIndex else {
      return false
    }
    tickers.insert(ticker, at: insertionIndex)
    selStr = tickers.joined(separator: ",")
    return true
  }

  private func removeTicker(_ ticker: String) {
    var tickers = Array(sels.ar)
    guard let index = tickers.firstIndex(of: ticker) else { return }
    tickers.remove(at: index)
    selStr = tickers.joined(separator: ",")
  }

  // MARK: full Codes
  private func fullCodesPlot() -> some View {
    let chunkSize = 30
    let visibleRange = 60 // 表示領域の前後に読み込むアイテム数

    return ScrollViewReader { proxy in
      ScrollView(.vertical) {
        LazyVGrid(columns: columns, spacing: 10) {
//          ForEach(Array(stride(from: 0, to: 300, by: chunkSize)), id: \.self) { startIndex in
          ForEach(Array(stride(from: 0, to: env.codes.endIndex, by: chunkSize)), id: \.self) { startIndex in
            let endIndex = min(startIndex + chunkSize, env.codes.endIndex)
            // スクロール位置周辺のデータのみを初期表示
            let activeScrollID = pendingGoToID ?? scrolledID ?? 0
            if abs(startIndex - activeScrollID) <= visibleRange {
              Section(content: {
                ForEach(startIndex..<endIndex, id: \.self) { n in
                  StockView(selection: .constant(env.codes[n].first), typ: env.typ)
                    .onLongPressGesture {
                      env.selection = env.codes[n].first
                    }
                    .frame(height: CHARTWIDTH*0.75)
                    .padding(5)
                    .id(n)
                }
              })
            } else {
              Color.clear
                .frame(height: CGFloat(endIndex - startIndex) * (CHARTWIDTH*0.75 + 10))
            }
          }
        }
        .scrollTargetLayout()
      } // ScrollView
//    let chunkSize = 250
//    return ScrollViewReader { proxy in
//      ScrollView(.vertical) {
//        LazyVGrid(columns: columns, spacing: 10) {
//          ForEach(Array(stride(from: 0, to: env.codes.count, by: chunkSize)), id: \.self) { startIndex in
//            let endIndex = min(startIndex + chunkSize, env.codes.count)
//            Section(content: {
//              ForEach(startIndex..<endIndex, id: \.self) { n in
//                StockView(selection: .constant(env.codes[n].first), typ: env.typ)
//                  .onLongPressGesture {
//                    env.selection = env.codes[n].first
//                  }
//                  .frame(height: CHARTWIDTH*0.75)
//                  .padding(5)
//                  .id(n)
//              }
//            })
//          }
//        }
//        .scrollTargetLayout()
//      } // ScrollView
      .scrollIndicatorsFlash(onAppear: true)
      .scrollPosition(id: $scrolledID)
      .onChange(of: scrolledID) {
        print("@-# onChange@ScReader: \(String(describing: scrolledID)) ---")
      }
      .onAppear {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
          proxy.scrollTo(scrolledID, anchor: .center)
        }
//        proxy.scrollTo(scrolledID, anchor: .top)
        print("@-@ onAppear@ScReader: \(String(describing: scrolledID)) ---")
      }
      .modifier(TitleBarMnu2())
      .modifier(TitleBarBtn2())
      .modifier(TitleBarGoToBtn { index in
        scrollToStock(at: index, proxy: proxy)
      })
        //    .modifier(TitleBarMnu(limit: $env.limit))
      //    .modifier(TitleBarBtn(typ: $env.typ))
      .navigationTitle(env.titleBar)
      .padding(.bottom, 4.5)
      .padding([.top, .leading, .trailing], 3)
    }
    .onAppear {
      env.titleBar = "All Codes"
    }
  }

  private func scrollToStock(at index: Int, proxy: ScrollViewProxy) {
    pendingGoToID = index
    scrolledID = index
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(50))
      proxy.scrollTo(index, anchor: .center)
      try? await Task.sleep(for: .milliseconds(100))
      proxy.scrollTo(index, anchor: .center)
      if pendingGoToID == index {
        pendingGoToID = nil
      }
    }
  }
  //    ScrollViewReader { proxy in
  //      ScrollView(.vertical) {
  //        LazyVGrid(columns: columns, spacing: 10) {
  //          ForEach(0..<env.codes.endIndex, id: \.self) {n in
  //            StockView(selection: .constant(env.codes[n].first), typ: env.typ)
  //              .onLongPressGesture {
  //                env.selection = env.codes[n].first
  //              }
  //              .frame(height: CHARTWIDTH*0.75)
  //              .padding(5)
  //              .id(n)
  //          }
  //        }
  //        .scrollTargetLayout()
  //      } // ScrollView
  private func singlePlot() -> some View {
    StockView(selection: $env.selection, typ: env.typ)
    //    StockView(selected: text, selection: $env.selection)
      .onLongPressGesture {
        env.selection = nil
      }
      .modifier(TitleBarMnu2())
      .modifier(TitleBarBtn2())
  //      .modifier(TitleBarMnu(limit: $env.limit))
//      .modifier(TitleBarBtn(typ: $env.typ))
      .navigationTitle(env.titleBar)
      .padding(.bottom, 4.5)
      .padding([.top, .leading, .trailing], 3)
  }
  func soloCodePlot() -> some View {
    VStack(spacing: 0.0) {
      if env.typ == .all {
        let _ = print("selection@ContentView: \(env.selection ?? "Empty")")
        dwmPlot() // passed via onLongPressed
      } else {
        singlePlot()
      }
    }
    .onChange(of: env.selection) { // unreachable
      //      selStr = env.selection
      print("onChange@ContentView: \(env.selection ?? "nil")")
    }
    .onChange(of: env.typ) { // unreachable
      print("onChange@ContentView: \(env.typ)")
    }
  }

  func dwmPlot() -> some View {
    ScrollView(.vertical) {
      LazyVGrid(columns: columns, spacing: 10) {
        ForEach([Typ.dy, Typ.wk, Typ.mn], id: \.id) {typ in
          //      ForEach(Typ.allCases, id: \.id) {typ in
          StockView(selection: $env.selection, typ: typ)
          .frame(height: CHARTWIDTH*0.75)
          .padding(5)
        }
      }
    } // ScrollView
    .onLongPressGesture {
      print("LongPressGesture@dwmPlot")
      env.selection = nil
      env.typ = .dy
    }
    .modifier(TitleBarMnu2())
    .modifier(TitleBarBtn2())
    //    .modifier(TitleBarMnu(limit: $env.limit))
    //    .modifier(TitleBarBtn(typ: $env.typ, dwm: $env.dwm))
    .navigationTitle(env.titleBar)
    .padding(.bottom, 4.5)
    .padding([.top, .leading, .trailing], 3)
  }

//  func singlePlot() -> some View {
//    StockView(selected: sels, codes: $codes, selection: $env.selection)
//      .modifier(TitleBarMnu2())
//      .modifier(TitleBarBtn2())
//      .navigationTitle(env.titleBar)
//      .padding(.bottom, 4.5)
//      .padding([.top, .leading, .trailing], 3)
//      .onAppear {
//        env.selection = sels
//      }
//  }
}
//let _ = print("selStr: \(selStr)"); let _ = print("sels: \(sels.count)")
#Preview {
  @Previewable @State var appState: AppState = .init()
  ContentView()
    .navigationTitle("ooPs")
    .frame(width: 420, height: 360*1)
  //    .frame(width: 200, height: 200)
    .padding([.top, .leading, .trailing], 5)
    .padding([.bottom], 7)
    .environment(appState)
}
// ???: xx
// !!!: xx
// MARK:
// TODO:
// FIXME:
// ???:
// !!!:
