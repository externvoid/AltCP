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
}
