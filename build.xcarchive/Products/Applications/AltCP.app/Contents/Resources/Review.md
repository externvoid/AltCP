# AltCP プロジェクトレビュー

- **レビュー日**: 2026-12-21
- **対象**: `AltCP` (macOS アプリ) およびローカル依存パッケージ `NWer`
- **ビルド確認**: `AltCP` スキームでビルド成功（警告・課題あり）

---

## 良い点

- **軽量なチャート描画**: `StockView` / `candle(fsize:)` で SwiftUI `Canvas` と `CGAffineTransform` を採用しており、大量の銘柄を並べるグリッド表示に向いた構造になっています。
- **全銘柄スクロール表示の工夫**: `ContentView.fullCodesPlot()` で表示領域周辺のチャンクのみを生成し、`TitleBarGoToBtn` から任意銘柄へジャンプできる仕組みを備えています。
- **モダンな状態管理**: `Observation`（`@Observable`）を採用して `AppState` と `VM` を分離しています。

---

## 1. バグ・クラッシュリスク（最優先）

| 対象 | 問題内容 | 推奨対応 |
| --- | --- | --- |
| `AltCP/mod_ContentView.swift` (`OnKeyPress`) | `press.characters.first!` と `codes.first!.first!` が強制アンラップです。さらに下矢印押下時の `if pos <= off { ... codes[pos - off + codes.count] }` で、**`pos == off` のときに `codes[codes.count]` となり必ず範囲外クラッシュ**します。 | `.onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow])` とし、`guard !codes.isEmpty, pos < codes.count` を入れて `(pos + offset + codes.count) % codes.count` で循環させてください。 |
| `AltCP/StockView.swift` (`dateOHLCV`) | `Int(hoLoc.x / fsize.width * Double(cnt))` に対し上限のみクランプしているため、`hoLoc.x < 0` のとき `i < 0` で `c.ar[i]` がクラッシュします。`fsize.width == 0` でもゼロ除算になります。 | `guard fsize.width > 0, !c.ar.isEmpty` を入れ、`min(max(n, 0), cnt - 1)` で上下限をクランプしてください。 |
| `AltCP/StockView.swift` (`init(selection:typ:)`) | `selection.wrappedValue!` を強制アンラップしているため、`nil` が渡されるとクラッシュします。 | `selection.wrappedValue ?? ""` のように安全に取り出すか、表示専用用途では `String` を渡す設計にしてください。 |
| `AltCP/VM.swift` (`yticks`) / `AltCP/ext_Content.swift` (`candlestick`, `volumes`) | `c.ar` が空、または高値＝安値（`qheight <= 0`）のとき `log10(qheight)` が `NaN`/`-inf` となり、`Int(min / interval)` でクラッシュ、さらに `h / c.qheight` でゼロ除算が発生します。`volumes` の `c.vmax == 0` も同様です。 | `guard !ar.isEmpty, qheight > 0`（または最小値幅のフォールバック）と `vmax > 0` のガードを追加してください。 |
| `AltCP/VM.swift` (`xticks`) / `AltCP/ext_Content.swift` (`xaxisDateTick`) | `ar[0]`, `ret[0]`, `e.date!`, `extractMonth(...)!`, `extractYear(...)!`, `c.xticks[0].date!` が強制アンラップ・境界チェック無しです。 | `guard !ar.isEmpty` と `if let` バインディングに置き換えてください。 |
| `AltCP/VM.swift` (`ticker.didSet`) | `.dy` 分岐のみ `do-catch` し、`.wk` / `.mn` 分岐は `try! await` のため、DB エラーやテーブル未存在時に即クラッシュします。 | 3分岐共通の `do-catch` に統合してください。 |
| `AltCP/ext_VM.swift` (`convertToWeeklyData`, `convertToMonthlyData`) | 月足は `month` のみ（`year` 無視）、週足は `weekOfYear` のみ（`yearForWeekOfYear` 無視）で比較しているため、年を跨いで同月・同週番号が連続すると別年のデータが結合されます。また `dateFormatter.date(from:)!` も強制アンラップです。 | `calendar.dateComponents([.year, .month], from:)` / `calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from:)` のペアで判定し、`guard let` で日付変換してください。 |
| `NWer/Sources/NWer/NWer.swift` (`queryHist`) | `let r = $0.6 / $0.4`（`adj / close`）および `$0.5 / r` で `close == 0` や `adj == 0` のときに `inf`/`NaN` が混入します。 | `close > 0 && adj > 0` を確認し、該当しない場合は `r = 1.0` 等にフォールバックしてください。 |
| `AltCP/ContentView.swift` (`fullCodesPlot`) | `LazyVGrid`（複数列）で表示範囲外チャンクのプレースホルダー高さを `CGFloat(endIndex - startIndex) * (CHARTWIDTH*0.75 + 10)` と **1列前提（アイテム数×高さ）** で計算しているため、列数が多いほどスクロール総高さとジャンプ位置が大きくズレます。 | 列数に応じた行数ベースで高さを算出するか、スクロール位置計算と齟齬が出ない方式に見直してください。 |

---

## 2. 並行処理・Swift Concurrency

- **起動時のメインスレッドブロッキング（デッドロックリスク）**:
  - `AltCP/AppState.swift` (`init()`) で `AltCP/glob_.swift` の `Task.sync`（`DispatchSemaphore.wait()`）を用いて `Networker.queryCodeTbl` を同期呼び出ししています。Swift Concurrency のスレッドプール枯渇や起動時ハングの原因になり得ます。
  - **推奨**: `AppState` に `@MainActor` を付与し、`ContentView` の `.task` 等から非同期（`async/await`）で `codes` を読み込む構成に変更してください。
- **`VM` 初期化時の二重ロードと競合状態（Race Condition）**:
  - `AltCP/VM.swift` (`init(ticker:typ:)`) で `self.ticker = ticker` の直後に `self.typ = typ` を代入しているため、それぞれの `didSet` から非同期 `Task` が2つ走ります。さらに連続変更時に前の `Task` をキャンセルしていないため、古いクエリ結果が後から上書きする恐れがあります。
  - **推奨**: `didSet` 内での暗黙 `Task` 起動をやめ、ロード中の `Task` を保持して新規ロード前に `cancel()` する明示的な `load()` メソッド（または `StockView` 側の `.task(id:)`）へ統一してください。
- **共有 `DateFormatter` の破壊的書き換え**:
  - `AltCP/glob_.swift` (`Date.formatter`) の `.dateFormat` を `Date.init?(dateString:dateFormat:)` や `AltCP/ext_VM.swift` で都度上書きしています。
  - **推奨**: フォーマットごとに独立した `static let`（またはスレッド安全な `Date.ParseStrategy`）へ分離してください。

---

## 3. パフォーマンス（約4,000銘柄表示・ホバー描画）

- **ホバー時の不要な再描画と線形探索**:
  - `AltCP/StockView.swift` (`chart`) では `@State var hoLoc` が更新されるたびに `body` が再評価され、同じ階層にある `candle(fsize:)` や `gridlinesNcompanyInfo` まで再描画されやすい構造です。
  - さらに `AltCP/ext_Content.swift` (`gridlinesNcompanyInfo`) 内で毎回 `codes.binarySearch` に加えて `AltCP/ext_StockView.swift` の `findInfo(c.ticker)`（`codes.first(where:)` による $O(N)$ 線形探索）を呼んでいます。
  - **推奨**:
    1. `CursorLine` と `dateOHLCV` を独立したサブビューへ切り出し、マウス移動でローソク足 `Canvas` が再描画されないようにする。
    2. `AppState` に `[String: [String]]` の辞書キャッシュを持たせて企業情報を $O(1)$ で取得できるようにする。
- **`NumberFormatter` の都度生成**:
  - `AltCP/glob_.swift` (`Double.formatNumber`) が呼ばれるたびに `NumberFormatter()` を生成しており、描画・ホバー時の負荷が高いです。静的インスタンス（または `.formatted(.number.precision(.fractionLength(0...1)))`）に置き換えてください。
- **SQLite 接続の毎回オープン**:
  - `NWer/Sources/NWer/NWer.swift` (`queryHist`) は1銘柄ごとに `Connection(dbPath, readonly: true)` を新規作成・破棄し、`serialQueue` 1本で直列化しています。大量スクロール時の体感速度向上のため、読み取り専用コネクションの再利用を検討してください。また `queryCodeTbl` にも `readonly: true` を付与するのが安全です。

---

## 4. プロジェクト構成・設計・保守性

- **Xcode プロジェクトの重複登録と欠損ファイル参照**:
  - Compile Sources に同じファイル（`ContentView.swift`, `VM.swift`, `glob_.swift` 等）が重複登録されていた警告履歴（`Skipping duplicate build file in Compile Sources build phase`）が出ており、プロジェクト構造上も重複が見られます。
  - `CodeOrName.swift`、`PlotWrapper2.swift`、`AltCP/AltCP/AltCP.entitlements` など実体の無い参照がプロジェクトに残っているため整理してください。
- **未使用インポート・未使用コードの整理**:
  - `AltCP/VM.swift`: `import Combine` は未使用、`import TALib`（`libta_lib.xcframework`）も移動平均線等の実装前のため現状未使用です（現在ターゲット設定上の `FRAMEWORK_SEARCH_PATHS` 等が空のため、実際に `TALib` API を呼び出す段階でリンク・モジュール設定を確認してください）。
  - `AltCP/ListItemView.swift` は他から参照されていません。
  - `AltCP/mod_ContentView.swift` の `TitleBarBtn` / `TitleBarMnu`、`NWer/Sources/NWer/NWer.swift` の `queryHist_old`、`AltCP/glob_.swift` の `makeLimitedCodesContaingStr` など旧コードやコメントアウトを削除すると見通しが良くなります。
- **ポップオーバー検索の実装統一**:
  - `AltCP/mod_ContentView.swift` の `TitleBarSelectBtn` は `ForEach(0..<items.count, id: \.self)`、大文字小文字区別の `contains(txt)`、`@AppStorage` と `UserDefaults.standard.set` の二重書き込みを行っています。同ファイルの `TitleBarGoToBtn` と同様に `Identifiable` モデルと `localizedCaseInsensitiveContains` に統一してください。
- **型の命名規約**:
  - `candle`, `xtick`, `Typ`（`AltCP/VM.swift`）は PascalCase（例: `Candle`, `XTick`, `Timeframe`）への統一を推奨します。また `ContentView.swift` で変更しない値に `.constant(...)` で `Binding` を渡している箇所は値渡しに整理できます。

---

## 5. 環境依存・セキュリティ・テスト

- **ローカル絶対パスのハードコード**:
  - `AltCP/DBPath.swift`、 `NWer/Sources/NWer/NWer.swift` (`queryCodeTbl2`)、 `AltCP/BASE/build.sh` 等に `/Users/tanaka/...` や `/Volumes/...` の絶対パスが埋め込まれています。アプリ側は `FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)` を使用してください。
- **SQL の文字列補間**:
  - `NWer/Sources/NWer/ext_NWer.swift`（`planeUpdate`, `planeUpdate2`）で `"SELECT name FROM sqlite_master WHERE type='table' AND name='\(e.code)';"` と直接文字列補間しているため、バインド変数または `SQLite.swift` のクエリビルダへ置き換えてください。
- **テストの整備**:
  - `AltCP` ターゲット自体にテストターゲットがありません。週足/月足変換（`ext_VM.swift`）、目盛り計算（`VM.yticks` / `VM.xticks`）、キュー変換（`str2Que`）などは外部 DB 不要で検証できるため、Swift Testing（`import Testing`）を使ったユニットテストの追加を推奨します。
  - `NWer/Tests/NWerTests/NWerTests.swift` はローカル DB・本番 URL・`RunLoop.current.run` 待ちに依存しているため、インメモリ SQLite（`:memory:`）と `async` テストへの移行が望ましいです。

---

## 推奨対応ステップ

1. **クラッシュ防止**: `OnKeyPress` の境界バグ・強制アンラップ、`VM` / `StockView` の空配列・ゼロ除算ガード、`VM.ticker.didSet` の `try!` 解消
2. **並行処理の整理**: `AppState` の非同期ロード化（`Task.sync` 廃止）と `VM` の `didSet` 二重ロード・競合解消
3. **描画パフォーマンス改善**: `CursorLine` / `dateOHLCV` のビュー分離、`codes` の辞書キャッシュ化、`Double.formatNumber` / `DateFormatter` の共有化
4. **プロジェクト整理とテスト追加**: 重複・欠損ファイル参照の整理と `AltCP` ユニットテスト導入
