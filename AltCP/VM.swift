//  Created by Tanaka Hiroshi on 2024/10/01.
import Foundation
import NWer
import TALib

public typealias candle = (
    date: String, open: Double, high: Double, low: Double,
    close: Double, volume: Double
)
public typealias xtick = (date: Date?, norm: Int, st: Bool)

public enum Typ: Int {
    case dy = 0, wk, mn, all
    var id: Int { rawValue }
}

// MARK: - VM
@MainActor
@Observable
public class VM {
    public var ar: [candle] = []
    public var maPeriods: [Int] = MAPreset.forTyp(.dy).periods
    public var maLines: [Int: [Double?]] = [:]
    public var deviationPeriod: Int = MAPreset.forTyp(.dy).deviationPeriod
    public var deviationSeries: [Double?] = []

    @ObservationIgnored var wk: [candle] = []
    @ObservationIgnored var mn: [candle] = []
    @ObservationIgnored var dy: [candle] = []
    @ObservationIgnored var prevTicker: String = ""
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var isConfigured = false

    var showMAInRange: Bool = true

    var maKind: MovingAverageKind = .sma {
        didSet {
            guard isConfigured, maKind != oldValue else { return }
            applyTypAndLimit()
        }
    }

    var limit: Int = CANNUMSMA {
        didSet {
            guard isConfigured else { return }
            applyTypAndLimit()
        }
    }

    public var ticker: String = "" {
        didSet {
            guard isConfigured else { return }
            scheduleFetch()
        }
    }

    public var typ: Typ = .dy {
        didSet {
            guard isConfigured else { return }
            if dy.isEmpty && !ticker.isEmpty {
                scheduleFetch()
            } else {
                applyTypAndLimit()
            }
        }
    }

    let dateFormatter = Date.formatter

#if DEBUG
    public init(ar: [candle] = dummy, ticker: String = "0000") {
        self.dy = ar
        self.ticker = ticker
        self.prevTicker = ticker
        self.isConfigured = true
        updateIndicators(from: ar, displayCount: Swift.max(ar.count, 1))
    }

    public init() {
        self.isConfigured = true
    }
#endif

    public convenience init(ticker: String) {
        self.init(ticker: ticker, typ: .dy)
    }

    public init(ticker: String, typ: Typ) {
        self.typ = typ
        self.ticker = ticker
        self.isConfigured = true
        if !ticker.isEmpty {
            scheduleFetch()
        }
    }

    private func scheduleFetch() {
        loadTask?.cancel()
        let targetTicker = ticker
        guard !targetTicker.isEmpty else {
            dy = []
            wk = []
            mn = []
            ar = []
            maLines = [:]
            deviationSeries = []
            return
        }

        loadTask = Task { [weak self] in
            do {
                let fetched = try await Networker.queryHist(
                    targetTicker,
                    DBPath.dbPath(0),
                    DBPath.dbPath(2),
                    -1
                )
                guard !Task.isCancelled, let self, self.ticker == targetTicker else { return }
                let sanitized = fetched.filter {
                    $0.open.isFinite && $0.high.isFinite && $0.low.isFinite
                        && $0.close.isFinite && $0.volume.isFinite
                }
                self.dy = sanitized
                self.wk = []
                self.mn = []
                self.prevTicker = targetTicker
                self.applyTypAndLimit()
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                print("Error loading ticker \(targetTicker): \(error)")
            }
        }
    }

    private func applyTypAndLimit() {
        let count = Swift.max(limit, 1)
        let sourceCandles: [candle]
        switch typ {
        case .dy:
            sourceCandles = dy
        case .wk:
            if wk.isEmpty && !dy.isEmpty {
                wk = convertToWeeklyData(from: dy)
            }
            sourceCandles = wk
        case .mn:
            if mn.isEmpty && !dy.isEmpty {
                mn = convertToMonthlyData(from: dy)
            }
            sourceCandles = mn
        case .all:
            return
        }
        updateIndicators(from: sourceCandles, displayCount: count)
    }

    private func updateIndicators(from sourceCandles: [candle], displayCount: Int) {
        let preset = MAPreset.forTyp(typ)
        maPeriods = preset.periods
        deviationPeriod = preset.deviationPeriod

        guard !sourceCandles.isEmpty else {
            ar = []
            maLines = [:]
            deviationSeries = []
            return
        }

        let count = Swift.max(displayCount, 1)
        let startIndex = Swift.max(sourceCandles.count - count, 0)
        ar = Array(sourceCandles[startIndex...])

        let fullCloses = sourceCandles.map(\.close)
        var fullMAs: [Int: [Double?]] = [:]
        var slicedMAs: [Int: [Double?]] = [:]

        for period in preset.periods {
            let fullSeries = TALibIndicator.movingAverage(
                values: fullCloses,
                period: period,
                kind: maKind
            )
            fullMAs[period] = fullSeries
            slicedMAs[period] = Array(fullSeries[startIndex...])
        }

        let baseMA = fullMAs[preset.deviationPeriod]
            ?? TALibIndicator.movingAverage(
                values: fullCloses,
                period: preset.deviationPeriod,
                kind: maKind
            )
        let fullDeviation = TALibIndicator.deviationRate(closes: fullCloses, ma: baseMA)

        maLines = slicedMAs
        deviationSeries = Array(fullDeviation[startIndex...])
    }

    @ObservationIgnored
    public var max: Double {
        guard !ar.isEmpty else { return 0 }
        var value = ar.reduce(into: -Double.infinity) { r, e in
            r = Swift.max(r, e.open, e.high, e.low, e.close)
        }
        if showMAInRange {
            for period in maPeriods {
                guard let series = maLines[period] else { continue }
                for item in series {
                    if let item, item.isFinite {
                        value = Swift.max(value, item)
                    }
                }
            }
        }
        return value.isFinite ? value : 0
    }

    @ObservationIgnored
    public var min: Double {
        guard !ar.isEmpty else { return 0 }
        var value = ar.reduce(into: Double.infinity) { r, e in
            r = Swift.min(r, e.open, e.high, e.low, e.close)
        }
        if showMAInRange {
            for period in maPeriods {
                guard let series = maLines[period] else { continue }
                for item in series {
                    if let item, item.isFinite {
                        value = Swift.min(value, item)
                    }
                }
            }
        }
        return value.isFinite ? value : 0
    }

    @ObservationIgnored
    public var vmax: Double {
        ar.reduce(into: 0.0) { r, e in
            r = Swift.max(r, e.volume)
        }
    }

    @ObservationIgnored
    public var qheight: Double { Swift.max(max - min, 0) }

    @ObservationIgnored
    public var yticks: [Double] {
        guard !ar.isEmpty, qheight > 0, qheight.isFinite else { return [] }
        let n = floor(log10(qheight))
        let npow = pow(10, n)
        guard npow > 0, npow.isFinite else { return [] }
        let r = qheight / npow
        let interval: Double
        switch r {
        case 1.0..<3.0:
            interval = npow / 4.0
        case 3.0..<5.0:
            interval = npow
        case 5.0..<10.0:
            interval = npow * 2.0
        default:
            interval = npow
        }
        guard interval > 0, interval.isFinite else { return [] }

        var ret: [Double] = []
        var tick = (floor(min / interval) + 1.0) * interval
        var guardCount = 0
        while tick < max && guardCount < 64 {
            ret.append(tick)
            tick += interval
            guardCount += 1
        }
        return ret
    }

    // 月初を検出
    @ObservationIgnored
    public var xticks: [xtick] {
        guard !ar.isEmpty else { return [] }
        var ret: [xtick] = []
        ret.reserveCapacity(ar.count)
        var prevMonth = extractMonth(ar[0].date)
        for (i, e) in ar.enumerated() {
            let currentMonth = extractMonth(e.date)
            let isStart = (i > 0 && prevMonth != currentMonth)
            ret.append((Date(dateString: e.date), i, isStart))
            prevMonth = currentMonth
        }
        if ret.allSatisfy({ !$0.st }) {
            ret[0].st = true
        }
        return ret
    }

    // MARK: - 日付文字列から月(Int)を取出し
    public func extractMonth(_ str: String) -> Int? {
        let parts = str.components(separatedBy: "/")
        guard parts.count >= 2 else { return nil }
        return Int(parts[1])
    }

    // MARK: - 日付文字列から年(Int)を取出し
    public func extractYear(_ str: String) -> Int? {
        let parts = str.components(separatedBy: "/")
        guard !parts.isEmpty else { return nil }
        return Int(parts[0])
    }
}
