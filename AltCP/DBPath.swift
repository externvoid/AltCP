//
//  DBPath.swift
//  AltCP
//
//  Created by Tanaka Hiroshi on 2024/10/01.
//


import Foundation

enum DBPath {
    private static var dbDirectory: URL {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)
        return appSupport.appendingPathComponent("ChartPlot", isDirectory: true)
    }

    static func dbPath(_ num: Int) -> String {
        let fileName: String
        switch num {
        case 1: fileName = "yatoday.db"
        case 2: fileName = "n225Hist.db"
        default: fileName = "crawling.db"
        }
        return dbDirectory.appendingPathComponent(fileName).path
    }
}
