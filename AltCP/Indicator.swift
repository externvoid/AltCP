//  Created by Tanaka Hiroshi on 2026/12/27.
import Foundation
import TALib

public enum MovingAverageKind: String, CaseIterable, Sendable {
    case sma = "SMA"
    case ema = "EMA"
}

public struct MAPreset: Sendable {
    public let periods: [Int]
    public let deviationPeriod: Int

    public static func forTyp(_ typ: Typ) -> MAPreset {
        switch typ {
        case .dy:
            MAPreset(periods: [5, 25, 75], deviationPeriod: 25)
        case .wk:
            MAPreset(periods: [13, 26, 52], deviationPeriod: 26)
        case .mn:
            MAPreset(periods: [6, 12, 24], deviationPeriod: 12)
        case .all:
            MAPreset(periods: [5, 25, 75], deviationPeriod: 25)
        }
    }
}

public enum TALibIndicator {
    private static let isInitialized: Bool = {
        TA_Initialize() == TA_SUCCESS
    }()

    @discardableResult
    public static func ensureInitialized() -> Bool {
        isInitialized
    }

    public static func movingAverage(
        values: [Double],
        period: Int,
        kind: MovingAverageKind = .sma
    ) -> [Double?] {
        guard period >= 1, !values.isEmpty else {
            return Array(repeating: nil, count: values.count)
        }
        if period == 1 {
            return values.map { $0.isFinite ? $0 : nil }
        }
        guard values.count >= period, ensureInitialized() else {
            return Array(repeating: nil, count: values.count)
        }

        let maType: TA_MAType
        switch kind {
        case .sma:
            maType = TA_MAType_SMA
        case .ema:
            maType = TA_MAType_EMA
        }

        let lookback = Int(TA_MA_Lookback(Int32(period), maType))
        guard lookback >= 0, values.count > lookback else {
            return Array(repeating: nil, count: values.count)
        }

        var outBegIdx: Int32 = 0
        var outNBElement: Int32 = 0
        var outReal = [Double](repeating: 0.0, count: values.count)

        let status = values.withUnsafeBufferPointer { inputPtr -> TA_RetCode in
            guard let baseAddress = inputPtr.baseAddress else { return TA_BAD_PARAM }
            return TA_MA(
                0,
                Int32(values.count - 1),
                baseAddress,
                Int32(period),
                maType,
                &outBegIdx,
                &outNBElement,
                &outReal
            )
        }

        guard status == TA_SUCCESS, outBegIdx >= 0, outNBElement > 0 else {
            return Array(repeating: nil, count: values.count)
        }

        var result = [Double?](repeating: nil, count: values.count)
        let begin = Int(outBegIdx)
        let count = Int(outNBElement)
        for i in 0..<count {
            let targetIndex = begin + i
            guard targetIndex < result.count else { break }
            let val = outReal[i]
            result[targetIndex] = val.isFinite ? val : nil
        }
        return result
    }

    public static func sma(values: [Double], period: Int) -> [Double?] {
        movingAverage(values: values, period: period, kind: .sma)
    }

    public static func ema(values: [Double], period: Int) -> [Double?] {
        movingAverage(values: values, period: period, kind: .ema)
    }

    public static func deviationRate(closes: [Double], ma: [Double?]) -> [Double?] {
        let count = min(closes.count, ma.count)
        var result = [Double?](repeating: nil, count: count)
        for i in 0..<count {
            let close = closes[i]
            guard let maValue = ma[i],
                  close.isFinite,
                  maValue.isFinite,
                  maValue > 0 else {
                continue
            }
            let rate = (close - maValue) / maValue * 100.0
            result[i] = rate.isFinite ? rate : nil
        }
        return result
    }
}
