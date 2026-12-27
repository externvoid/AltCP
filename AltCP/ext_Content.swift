//  Created by Tanaka Hiroshi on 2024/10/01.
// MARK: candle
import SwiftUI

extension StockView {
    @ViewBuilder
    func candle(fsize: CGSize) -> some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0.0) {
                Canvas { ctx, size in
                    candlestick(ctx, size)
                    gridlinesNcompanyInfo(ctx, size)
                }
                .frame(width: fsize.width, height: fsize.height * 3.0 / 4.0)

                Canvas { ctx, size in
                    volumes(ctx, size)
                }
                .frame(width: fsize.width, height: fsize.height / 4.0)
            }

            Canvas { ctx, size in
                xaxisDateTick(ctx, size)
            }
            .frame(width: fsize.width, height: 20, alignment: .bottom)
            .offset(y: 4)
        }
    }

    func volumes(_ ctx: GraphicsContext, _ size: CGSize) {
        let n = c.ar.count
        guard n > 0, c.vmax > 0, size.width > 0, size.height > 0 else { return }
        let width = size.width
        let h = size.height
        let w = width / CGFloat(n)
        let mtx0 = CGAffineTransform(translationX: 0.0, y: h)
        let mtx = mtx0.scaledBy(x: 1.0, y: -h)
        var ps = Path()
        var pf = Path()

        for (i, e) in c.ar.enumerated() {
            let ratio = Swift.max(e.volume, 0.0) / c.vmax
            let rect = CGRect(x: CGFloat(i) * w, y: 0.0, width: w, height: ratio)
            pf.addRect(rect)
            ps.addRect(rect)
        }
        ctx.fill(pf.applying(mtx), with: .color(.blue.opacity(0.3)))
        ctx.stroke(ps.applying(mtx), with: .color(.red.opacity(0.3)))
    }

    // MARK: - draw 日付キャプション, xaxisDateTick
    func xaxisDateTick(_ ctx: GraphicsContext, _ size: CGSize) {
        let ticks = c.xticks
        let n = c.ar.count
        guard n > 0, !ticks.isEmpty, size.width > 0 else { return }
        let w = size.width / CGFloat(n)

        switch c.typ {
        case .dy:
            for (i, e) in ticks.enumerated() where e.st {
                guard let date = e.date else { continue }
                let strDate = Date.formatter.string(from: date)
                guard let mo = c.extractMonth(strDate) else { continue }
                let point = CGPoint(x: CGFloat(i) * w, y: 0.0)
                ctx.draw(
                    Text("\(mo)月").font(.system(size: 11.5)),
                    at: point,
                    anchor: UnitPoint(x: 0.0, y: 0.0)
                )
            }

        case .wk:
            for (i, e) in ticks.enumerated() where e.st {
                guard let date = e.date else { continue }
                let strDate = Date.formatter.string(from: date)
                guard let mo = c.extractMonth(strDate), mo % 3 == 1 else { continue }
                let point = CGPoint(x: CGFloat(i) * w, y: 0.0)
                ctx.draw(
                    Text("\(mo)月").font(.system(size: 11.5)),
                    at: point,
                    anchor: UnitPoint(x: 0.0, y: 0.0)
                )
            }

        case .mn:
            var notFound = true
            for (i, e) in ticks.enumerated() where e.st {
                guard let date = e.date else { continue }
                let strDate = Date.formatter.string(from: date)
                guard let mo = c.extractMonth(strDate), mo % 12 == 1,
                      let yr = c.extractYear(strDate), yr % 2 == 0 else {
                    continue
                }
                notFound = false
                let point = CGPoint(x: CGFloat(i) * w, y: 0.0)
                ctx.draw(
                    Text("\(yr)").font(.system(size: 11.5)),
                    at: point,
                    anchor: UnitPoint(x: 0.0, y: 0.0)
                )
            }
            if notFound, let firstDate = ticks.first?.date {
                let strDate = Date.formatter.string(from: firstDate)
                if let yr = c.extractYear(strDate) {
                    ctx.draw(
                        Text("\(yr)").font(.system(size: 11.5)),
                        at: CGPoint(x: 0.0, y: 0.0),
                        anchor: UnitPoint(x: 0.0, y: 0.0)
                    )
                }
            }

        case .all:
            break
        }
    }

    // MARK: - draw 縦軸目盛り線キャプション+横線 & 銘柄コード、銘柄名、特徴
    func gridlinesNcompanyInfo(_ ctx: GraphicsContext, _ size: CGSize) {
        guard !c.ar.isEmpty, c.qheight > 0, size.height > 0 else { return }
        let h = size.height
        let rect = CGRect(origin: .zero, size: size)
        let mtx = CGAffineTransform(
            a: 1.0, b: 0.0, c: 0.0, d: -h / c.qheight, tx: 0.0, ty: h
        )
        let mt0 = CGAffineTransform.identity.translatedBy(x: 0, y: -c.min)

        var ps = Path()
        let ticks = c.yticks
        for e in ticks {
            ps.move(to: CGPoint(x: rect.minX, y: e))
            ps.addLine(to: CGPoint(x: rect.maxX, y: e))
        }
        ctx.stroke(
            ps.applying(mt0).applying(mtx),
            with: .color(.gray),
            style: StrokeStyle(dash: [2, 2, 2, 2])
        )

        for e in ticks.reversed() {
            let y: Double = -(e - c.min) * h / c.qheight + h
            ctx.draw(
                Text(e.formatNumber).font(.system(size: 10.5)),
                at: CGPoint(x: rect.minX, y: y),
                anchor: UnitPoint(x: 0.0, y: -0.1)
            )
        }

        let pos = env.index(for: c.ticker) ?? -1
        let info = env.info(for: c.ticker).joined(separator: ": ")
        ctx.draw(
            Text("\(pos)--\(info)")
                .font(.system(size: 10.5))
                .foregroundColor(.yellow.opacity(0.6)),
            at: CGPoint(x: 0, y: 0),
            anchor: UnitPoint(x: 0.0, y: -0.1)
        )
    }

    // MARK: - draw チャート座標系に描画してCanvas Viewの座標系へaffine transform
    func candlestick(_ ctx: GraphicsContext, _ size: CGSize) {
        let n = c.ar.count
        guard n > 0, c.qheight > 0, size.width > 0, size.height > 0 else { return }
        let width = size.width
        let h = size.height
        let w = width / CGFloat(n)
        let mtx = CGAffineTransform(
            a: 1.0, b: 0.0, c: 0.0, d: -h / c.qheight, tx: 0.0, ty: h
        )
        let mt0 = CGAffineTransform.identity.translatedBy(x: 0, y: -c.min)
        var pf = Path()
        var ps = Path()

        for (i, e) in c.ar.enumerated() {
            let rect = CGRect(
                x: CGFloat(i) * w,
                y: Swift.min(e.open, e.close),
                width: w,
                height: abs(e.open - e.close)
            )
            if e.open < e.close {
                pf.addRect(rect)
            } else {
                ps.addRect(rect)
            }
            ps.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            ps.addLine(to: CGPoint(x: rect.midX, y: e.high))
            ps.move(to: CGPoint(x: rect.midX, y: rect.minY))
            ps.addLine(to: CGPoint(x: rect.midX, y: e.low))
        }
        ctx.fill(pf.applying(mt0).applying(mtx), with: .color(.blue))
        ctx.stroke(ps.applying(mt0).applying(mtx), with: .color(.blue))
    }
}

#Preview {
    @Previewable @State var selection: String? = "0000"
    @Previewable @State var env = AppState()
    VStack(spacing: 0.0) {
        StockView(selection: $selection, typ: .dy)
            .frame(width: 400, height: 260)
    }
    .environment(env)
    .padding(.all, 3)
}
