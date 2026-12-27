//  Created by Tanaka Hiroshi on 2024/10/01.
import Foundation
import SwiftUI

public enum Mode: Int {
    case hist = 0, full
    var id: Int { rawValue }
}

extension Date {
    public static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeZone = NSTimeZone.system
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }()

    public func string(format: String = "yyyy-MM-dd'T'HH:mm:ssZ") -> String {
        if format == "yyyy/MM/dd" {
            return Date.formatter.string(from: self)
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = format
        return formatter.string(from: self)
    }

    public init?(dateString: String, dateFormat: String = "yyyy/MM/dd") {
        let date: Date?
        if dateFormat == "yyyy/MM/dd" {
            date = Date.formatter.date(from: dateString)
        } else {
            let formatter = DateFormatter()
            formatter.timeZone = NSTimeZone.system
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.dateFormat = dateFormat
            date = formatter.date(from: dateString)
        }
        guard let date else { return nil }
        self = date
    }
}

extension RandomAccessCollection {
    func binarySearch(predicate: (Element) -> Bool) -> Index {
        var low = startIndex
        var high = endIndex
        while low != high {
            let mid = index(low, offsetBy: distance(from: low, to: high) / 2)
            if predicate(self[mid]) {
                low = index(after: mid)
            } else {
                high = mid
            }
        }
        return low
    }
}

private enum NumberFormatting {
    static let decimal: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 1
        formatter.minimumFractionDigits = 0
        formatter.roundingMode = .halfUp
        return formatter
    }()
}

extension Double {
    var formatNumber: String {
        guard isFinite else { return "-" }
        let rounded = (self * 10).rounded() / 10
        return NumberFormatting.decimal.string(from: NSNumber(value: rounded))
            ?? String(format: "%.1f", rounded)
    }
}

// Adaptive GridItem
let columns: [GridItem] = [
    GridItem(.adaptive(minimum: CHARTWIDTH, maximum: .infinity), spacing: 5)
]

struct Queue<T: Equatable> {
    var ar: [T]
    var maxSize: Int

    mutating func append(_ element: T) {
        if let n = ar.firstIndex(of: element) {
            ar.remove(at: n)
        }
        if ar.count >= maxSize, !ar.isEmpty {
            ar.removeFirst()
        }
        ar.append(element)
    }

    mutating func removeFirst() -> T? {
        ar.isEmpty ? nil : ar.removeFirst()
    }

    func peek() -> T? {
        ar.first
    }

    var count: Int { ar.count }
    var isEmpty: Bool { ar.isEmpty }
}

// MARK: - Global Constants & Helpers
let CHARTWIDTH: Double = 400
let MAXSIZE: Int = 20
let CANNUMSMA: Int = 90
let CANNUMMID: Int = 120
let CANNUMLAR: Int = 150

func str2Que(_ str: String) -> Queue<String> {
    var queue = Queue<String>(ar: [], maxSize: MAXSIZE)
    if str.isEmpty {
        queue.append("0000")
        return queue
    }
    str.components(separatedBy: ",")
        .map { $0.trimmingCharacters(in: .whitespaces) }
        .filter { !$0.isEmpty }
        .forEach { queue.append($0) }
    if queue.isEmpty {
        queue.append("0000")
    }
    return queue
}
