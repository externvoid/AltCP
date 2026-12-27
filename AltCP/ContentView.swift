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
            if env.selection != nil {
                soloCodePlot()
            } else {
                switch env.mode {
                case .hist:
                    multiPlot()
                case .full:
                    fullCodesPlot()
                }
            }
        }
        .environment(env)
        .task {
            await env.loadCodes()
        }
    }

    private func multiPlot() -> some View {
        ScrollView(.vertical) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(sels.ar, id: \.self) { ticker in
                    StockView(selection: .constant(ticker), typ: env.typ)
                        .onLongPressGesture {
                            env.selection = ticker
                        }
                        .draggable(ticker)
                        .dropDestination(for: String.self) { draggedTickers, _ in
                            guard let draggedTicker = draggedTickers.first else { return false }
                            return reorderTicker(draggedTicker, before: ticker)
                        }
                        .frame(height: CHARTWIDTH * 0.75)
                        .padding(5)
                        .contextMenu {
                            Button(role: .destructive) {
                                removeTicker(ticker)
                            } label: {
                                Label("履歴から削除", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .modifier(TitleBarMnu2())
        .modifier(TitleBarBtn2())
        .modifier(TitleBarSelectBtn())
        .navigationTitle(env.titleBar)
        .padding(.bottom, 4.5)
        .padding([.top, .leading, .trailing], 3)
        .onAppear {
            env.titleBar = "Browse History"
        }
    }

    private func reorderTicker(_ draggedTicker: String, before targetTicker: String) -> Bool {
        var tickers = sels.ar
        guard let sourceIndex = tickers.firstIndex(of: draggedTicker),
              let targetIndex = tickers.firstIndex(of: targetTicker),
              sourceIndex != targetIndex else {
            return false
        }

        let ticker = tickers.remove(at: sourceIndex)
        guard let insertionIndex = tickers.firstIndex(of: targetTicker) else {
            return false
        }
        tickers.insert(ticker, at: insertionIndex)
        selStr = tickers.joined(separator: ",")
        return true
    }

    private func removeTicker(_ ticker: String) {
        var tickers = sels.ar
        guard let index = tickers.firstIndex(of: ticker) else { return }
        tickers.remove(at: index)
        selStr = tickers.joined(separator: ",")
    }

    // MARK: - full Codes
    private func fullCodesPlot() -> some View {
        let chunkSize = 30
        let visibleRange = 60

        return GeometryReader { geo in
            let colCount = max(1, Int((geo.size.width + 5) / (CHARTWIDTH + 5)))
            let activeScrollID = pendingGoToID ?? scrolledID ?? 0

            ScrollViewReader { proxy in
                ScrollView(.vertical) {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(Array(stride(from: 0, to: env.codes.endIndex, by: chunkSize)), id: \.self) { startIndex in
                            let endIndex = min(startIndex + chunkSize, env.codes.endIndex)
                            if abs(startIndex - activeScrollID) <= visibleRange {
                                Section {
                                    ForEach(startIndex..<endIndex, id: \.self) { n in
                                        StockView(selection: .constant(env.codes[n].first), typ: env.typ)
                                            .onLongPressGesture {
                                                env.selection = env.codes[n].first
                                            }
                                            .frame(height: CHARTWIDTH * 0.75)
                                            .padding(5)
                                            .id(n)
                                    }
                                }
                            } else {
                                let itemCount = endIndex - startIndex
                                let rows = Int(ceil(Double(itemCount) / Double(colCount)))
                                Color.clear
                                    .frame(height: CGFloat(rows) * (CHARTWIDTH * 0.75 + 10))
                            }
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicatorsFlash(onAppear: true)
                .scrollPosition(id: $scrolledID)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        proxy.scrollTo(scrolledID, anchor: .center)
                    }
                }
                .modifier(TitleBarMnu2())
                .modifier(TitleBarBtn2())
                .modifier(TitleBarGoToBtn { index in
                    scrollToStock(at: index, proxy: proxy)
                })
                .navigationTitle(env.titleBar)
                .padding(.bottom, 4.5)
                .padding([.top, .leading, .trailing], 3)
            }
            .onAppear {
                env.titleBar = "All Codes"
            }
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

    private func singlePlot() -> some View {
        StockView(selection: $env.selection, typ: env.typ)
            .onLongPressGesture {
                env.selection = nil
            }
            .modifier(TitleBarMnu2())
            .modifier(TitleBarBtn2())
            .navigationTitle(env.titleBar)
            .padding(.bottom, 4.5)
            .padding([.top, .leading, .trailing], 3)
    }

    func soloCodePlot() -> some View {
        VStack(spacing: 0.0) {
            if env.typ == .all {
                dwmPlot()
            } else {
                singlePlot()
            }
        }
    }

    func dwmPlot() -> some View {
        ScrollView(.vertical) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach([Typ.dy, Typ.wk, Typ.mn], id: \.id) { typ in
                    StockView(selection: $env.selection, typ: typ)
                        .frame(height: CHARTWIDTH * 0.75)
                        .padding(5)
                }
            }
        }
        .onLongPressGesture {
            env.selection = nil
            env.typ = .dy
        }
        .modifier(TitleBarMnu2())
        .modifier(TitleBarBtn2())
        .navigationTitle(env.titleBar)
        .padding(.bottom, 4.5)
        .padding([.top, .leading, .trailing], 3)
    }
}

#Preview {
    @Previewable @State var appState: AppState = .init()
    ContentView()
        .navigationTitle("ooPs")
        .frame(width: 420, height: 360)
        .padding([.top, .leading, .trailing], 5)
        .padding([.bottom], 7)
        .environment(appState)
}
