import Foundation
import Testing
@testable import AltCP

@Suite("AltCP Core Logic Tests")
struct AltCPTests {
    @Test("VM handles empty candles safely without crashing")
    @MainActor
    func emptyCandlesSafety() {
        let vm = VM(ar: [], ticker: "0000")
        #expect(vm.max == 0)
        #expect(vm.min == 0)
        #expect(vm.vmax == 0)
        #expect(vm.qheight == 0)
        #expect(vm.yticks.isEmpty)
        #expect(vm.xticks.isEmpty)
    }

    @Test("VM handles flat price candles (qheight == 0) without crashing")
    @MainActor
    func flatPriceSafety() {
        let flat: [candle] = [
            ("2025/01/06", 100, 100, 100, 100, 500),
            ("2025/01/07", 100, 100, 100, 100, 600),
        ]
        let vm = VM(ar: flat, ticker: "1301")
        #expect(vm.qheight == 0)
        #expect(vm.yticks.isEmpty)
        #expect(vm.xticks.count == 2)
        #expect(vm.xticks.first?.st == true)
    }

    @Test("Monthly aggregation keeps same month in different years separate")
    @MainActor
    func monthlyConversionAcrossYears() {
        let daily: [candle] = [
            ("2024/01/10", 100, 110, 95, 105, 1000),
            ("2024/01/20", 106, 120, 104, 115, 2000),
            ("2025/01/10", 200, 210, 190, 205, 3000),
        ]
        let vm = VM()
        let monthly = vm.convertToMonthlyData(from: daily)
        #expect(monthly.count == 2)
        #expect(monthly[0].date == "2024/01/10")
        #expect(monthly[0].open == 100)
        #expect(monthly[0].high == 120)
        #expect(monthly[0].low == 95)
        #expect(monthly[0].close == 115)
        #expect(monthly[0].volume == 3000)
        #expect(monthly[1].date == "2025/01/10")
        #expect(monthly[1].volume == 3000)
    }

    @Test("Weekly aggregation keeps same week number in different years separate")
    @MainActor
    func weeklyConversionAcrossYears() {
        let daily: [candle] = [
            ("2024/01/04", 100, 105, 98, 102, 500),
            ("2025/01/02", 200, 210, 195, 208, 800),
        ]
        let vm = VM()
        let weekly = vm.convertToWeeklyData(from: daily)
        #expect(weekly.count == 2)
        #expect(weekly[0].date == "2024/01/04")
        #expect(weekly[1].date == "2025/01/02")
    }

    @Test("str2Que deduplicates, trims, and enforces maxSize")
    func queueConversion() {
        let codes = (1...25).map { String(format: "%04d", $0) }.joined(separator: ", ")
        let queue = str2Que(codes)
        #expect(queue.count == MAXSIZE)
        #expect(queue.peek() == "0006")
        #expect(queue.ar.last == "0025")

        let emptyQueue = str2Que("")
        #expect(emptyQueue.ar == ["0000"])
    }

    @Test("Double.formatNumber formats finite and non-finite numbers safely")
    func numberFormatting() {
        #expect(1.234.formatNumber == "1.2")
        #expect(2.04.formatNumber == "2")
        #expect(3000.0.formatNumber == "3,000")
        #expect(Double.nan.formatNumber == "-")
        #expect(Double.infinity.formatNumber == "-")
    }

    @Test("AppState provides O(1) lookup for ticker info and index")
    @MainActor
    func appStateLookup() {
        let state = AppState()
        state.codes = [
            ["0000", "日経225", "---", "---", "---", "指数"],
            ["1301", "極洋", "東証PRM", "100億", "水産", "水産・農林業"],
        ]
        #expect(state.index(for: "1301") == 1)
        #expect(state.info(for: "1301").count == 6)
        #expect(state.info(for: "9999") == ["Not Found"])
        #expect(state.index(for: "9999") == nil)
    }

    @Test("TALib SMA, EMA and deviation rate calculation")
    func talibMaAndDeviation() {
        let closes = [100.0, 110.0, 120.0, 130.0, 140.0]
        let sma3 = TALibIndicator.sma(values: closes, period: 3)
        #expect(sma3.count == 5)
        #expect(sma3[0] == nil)
        #expect(sma3[1] == nil)
        #expect(abs((sma3[2] ?? 0) - 110.0) < 1e-9)
        #expect(abs((sma3[3] ?? 0) - 120.0) < 1e-9)
        #expect(abs((sma3[4] ?? 0) - 130.0) < 1e-9)

        let ema3 = TALibIndicator.ema(values: closes, period: 3)
        #expect(ema3.count == 5)
        #expect(ema3[0] == nil)
        #expect(ema3[1] == nil)
        #expect(abs((ema3[2] ?? 0) - 110.0) < 1e-9)
        #expect(abs((ema3[3] ?? 0) - 120.0) < 1e-9)
        #expect(abs((ema3[4] ?? 0) - 130.0) < 1e-9)

        let dev = TALibIndicator.deviationRate(closes: closes, ma: sma3)
        #expect(dev[0] == nil)
        #expect(dev[1] == nil)
        #expect(abs((dev[2] ?? 0) - ((120.0 - 110.0) / 110.0 * 100.0)) < 1e-9)

        // Zero and edge cases
        let devZero = TALibIndicator.deviationRate(closes: [100.0, 100.0], ma: [0.0, 100.0])
        #expect(devZero[0] == nil)
        #expect(devZero[1] == 0.0)

        let shortInput = TALibIndicator.sma(values: [100.0, 110.0], period: 5)
        #expect(shortInput == [nil, nil])
    }

    @Test("VM computes MA on full history before slicing to display limit")
    @MainActor
    func vmFullHistoryMaAlignment() {
        let full: [candle] = (0..<100).map { i in
            let price = 1000.0 + Double(i) * 10.0
            let dayOffset = i
            let month = 1 + (dayOffset / 28)
            let day = 1 + (dayOffset % 28)
            let dateStr = String(format: "2025/%02d/%02d", month, day)
            return (dateStr, price, price + 5.0, price - 5.0, price, 1000.0)
        }
        let vm = VM(ar: full, ticker: "1301")
        vm.limit = 30

        #expect(vm.ar.count == 30)
        #expect(vm.maPeriods == [5, 25, 75])
        #expect(vm.deviationPeriod == 25)
        #expect(vm.maLines[25]?.count == 30)
        #expect(vm.maLines[75]?.count == 30)
        #expect(vm.deviationSeries.count == 30)
        // Because MA is calculated on all 100 bars before slicing, index 0 (bar 70) already has valid 25-day MA
        #expect(vm.maLines[25]?.first ?? nil != nil)
        #expect(vm.deviationSeries.first ?? nil != nil)
        // Bar 70 has index 70 (0-based), so 75-day MA starts at index 74 (slice index 4)
        #expect((vm.maLines[75]?[3]) == nil)
        #expect((vm.maLines[75]?[4]) != nil)
    }

    @Test("MAPreset returns expected periods for daily, weekly, and monthly timeframes")
    func maPresetsByTimeframe() {
        #expect(MAPreset.forTyp(.dy).periods == [5, 25, 75])
        #expect(MAPreset.forTyp(.dy).deviationPeriod == 25)
        #expect(MAPreset.forTyp(.wk).periods == [13, 26, 52])
        #expect(MAPreset.forTyp(.wk).deviationPeriod == 26)
        #expect(MAPreset.forTyp(.mn).periods == [6, 12, 24])
        #expect(MAPreset.forTyp(.mn).deviationPeriod == 12)
    }
}
