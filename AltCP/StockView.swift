//  Created by Tanaka Hiroshi on 2025/05/15.
import SwiftUI

// MARK: - StockView
/// Chart wrapper for a single ticker symbol
struct StockView: View {
    @Binding var selection: String?
    @State var c: VM
    @Environment(AppState.self) var env
    var codes: [[String]] { env.codes }

    // MARK: init
    init(selection: Binding<String?>, typ: Typ) {
        _selection = selection
        let initialTicker = selection.wrappedValue ?? ""
        _c = State(wrappedValue: VM(ticker: initialTicker, typ: typ))
    }

    // MARK: body
    var body: some View {
        GeometryReader { geometry in
            let fsize = geometry.frame(in: .local).size
            if !c.ar.isEmpty {
                chart(fsize: fsize)
            }
        }
        .onAppear {
            c.showMAInRange = env.showMA
            if c.maKind != env.maKind {
                c.maKind = env.maKind
            }
        }
        .onTapGesture {
            env.titleBar = c.ticker
        }
        .onChange(of: c.ticker) {
            if env.selection != nil {
                env.selection = c.ticker
            }
        }
        .onChange(of: selection) {
            if let newTicker = selection, newTicker != c.ticker {
                c.ticker = newTicker
            }
        }
        .onChange(of: env.typ) { c.typ = env.typ }
        .onChange(of: env.limit) { c.limit = env.limit }
        .onChange(of: env.showMA) { c.showMAInRange = env.showMA }
        .onChange(of: env.maKind) { c.maKind = env.maKind }
        .background(
            Color("chartBg").opacity(0.5),
            in: RoundedRectangle(cornerRadius: 5.0)
        )
    }
}

extension StockView {
    // MARK: chart
    func chart(fsize: CGSize) -> some View {
        ZStack(alignment: .bottomTrailing) {
            candle(fsize: fsize)
                .modifier(OnKeyPress(c: c, codes: codes))
            CursorOverlayView(
                candles: c.ar,
                maPeriods: c.maPeriods,
                maLines: c.maLines,
                deviationPeriod: c.deviationPeriod,
                deviationSeries: c.deviationSeries,
                maKind: env.maKind,
                showMA: env.showMA,
                showDeviation: env.showDeviation,
                fsize: fsize
            )
        }
    }
}

// MARK: - CursorOverlayView
private struct CursorOverlayView: View {
    let candles: [candle]
    let maPeriods: [Int]
    let maLines: [Int: [Double?]]
    let deviationPeriod: Int
    let deviationSeries: [Double?]
    let maKind: MovingAverageKind
    let showMA: Bool
    let showDeviation: Bool
    let fsize: CGSize

    @State private var hoLoc: CGPoint = .zero
    @State private var oldLoc: CGPoint = .zero

    private var hoveredIndex: Int? {
        guard !candles.isEmpty, fsize.width > 0 else { return nil }
        let raw = Int(hoLoc.x / fsize.width * Double(candles.count))
        return min(max(raw, 0), candles.count - 1)
    }

    private var ohlcvText: String {
        guard let i = hoveredIndex else { return "" }
        let bar = candles[i]
        let v = bar.volume.formatNumber
        let d = bar.date
        let o = bar.open.formatNumber
        let h = bar.high.formatNumber
        let l = bar.low.formatNumber
        let cl = bar.close.formatNumber
        var ch = 0.0
        if i > 0 {
            let prevClose = candles[i - 1].close
            if prevClose != 0 {
                ch = (bar.close - prevClose) / prevClose * 100.0
            }
        }

        var lines = [
            "d: \(d) v: \(v) ch: \(String(format: "%5.2f", ch))%",
            "o: \(o) h: \(h) l: \(l) c: \(cl)",
        ]

        var indicatorParts: [String] = []
        if showMA {
            let maParts = maPeriods.compactMap { period -> String? in
                guard let series = maLines[period],
                      i < series.count,
                      let val = series[i] else {
                    return nil
                }
                return "\(maKind.rawValue)\(period): \(val.formatNumber)"
            }
            if !maParts.isEmpty {
                indicatorParts.append(maParts.joined(separator: " "))
            }
        }
        if showDeviation || showMA,
           i < deviationSeries.count,
           let dev = deviationSeries[i] {
            let sign = dev >= 0 ? "+" : ""
            indicatorParts.append("乖離(\(deviationPeriod)): \(sign)\(String(format: "%.2f", dev))%")
        }
        if !indicatorParts.isEmpty {
            lines.append(indicatorParts.joined(separator: " | "))
        }

        return lines.joined(separator: "\n")
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .contentShape(Rectangle())
            CursorLine(hoLoc: hoLoc)
                .stroke(Color.red.opacity(0.3), lineWidth: 1)
                .frame(width: fsize.width, height: fsize.height)
                .allowsHitTesting(false)
            if !ohlcvText.isEmpty {
                VStack(spacing: 0.0) {
                    Spacer()
                    HStack {
                        Text(ohlcvText)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(.yellow.opacity(0.6))
                            .offset(y: -12)
                        Spacer()
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .frame(width: fsize.width, height: fsize.height)
        .modifier(OnHover(hoLoc: $hoLoc, oldLoc: $oldLoc, fsize: fsize))
    }
}

// MARK: - CursorLine
struct CursorLine: Shape {
    var hoLoc: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let x = min(max(hoLoc.x, rect.minX), rect.maxX)
        path.move(to: CGPoint(x: x, y: rect.minY))
        path.addLine(to: CGPoint(x: x, y: rect.maxY))
        return path
    }
}
