# AltCP 修正・リファクタリング実施レポート

- **実施日**: 2026-12-21
- **対象**: `AltCP` (macOS アプリ) および新規追加ターゲット `AltCPTests`
- **関連レビュー**: `Review.md`

---

## 1. バグ・クラッシュ防止

### 1.1 キーボードナビゲーション修正 (`AltCP/mod_ContentView.swift` - `OnKeyPress`)
- `press.characters.first!`・`codes.first!.first!` の強制アンラップを排除しました。
- 下矢印押下時に `pos == off` となると `codes[codes.count]` で必ず範囲外クラッシュしていたバグを修正しました。
- `.onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow], phases: [.down, .repeat])` を使用し、空配列ガードとモジュロ演算 `((pos + delta) % codes.count + codes.count) % codes.count` による安全な循環インデックス計算へ置き換えました。未処理キーは `.ignored` を返します。

### 1.2 ホバーカーソル・初期化の安全化 (`AltCP/StockView.swift`)
- `StockView.init(selection:typ:)` の `selection.wrappedValue!` 強制アンラップを `selection.wrappedValue ?? ""` へ変更しました。
- ホバー位置のインデックス計算で `fsize.width > 0`・`!candles.isEmpty` を確認し、`min(max(raw, 0), candles.count - 1)` で上下限クランプを追加しました。
- 前日終値比の算出時に `prevClose != 0` のゼロ除算ガードを入れました。

### 1.3 描画・目盛り計算の空配列・ゼロ除算ガード (`AltCP/VM.swift`, `AltCP/ext_Content.swift`)
- `VM.max` / `VM.min` / `VM.vmax` / `VM.qheight`: 空配列や非有限値（`NaN`/`Inf`）に対するガードを追加しました。
- `VM.yticks`: `!ar.isEmpty && qheight > 0 && qheight.isFinite` および `interval > 0` のガードとループ上限（最大64回）を追加し、価格変動ゼロの銘柄でクラッシュ・無限ループしないようにしました。
- `VM.xticks` / `extractMonth` / `extractYear`: 空配列と文字列分割数の境界チェックを追加し、強制アンラップを排除しました。
- `ext_Content.swift` (`volumes`, `candlestick`, `gridlinesNcompanyInfo`, `xaxisDateTick`): 空配列・幅/高さ0・`vmax == 0`・`qheight == 0` に対する早期リターンと安全なアンラップを実装しました。また `c.xticks` の重複計算を1回にまとめました。

### 1.4 週足・月足変換の年跨ぎバグ修正 (`AltCP/ext_VM.swift`)
- 週足変換（`convertToWeeklyData`）を `(yearForWeekOfYear, weekOfYear)` のペア比較に、月足変換（`convertToMonthlyData`）を `(year, month)` のペア比較に修正し、年を跨いで同週・同月が連続した場合に別年のデータが結合される不具合を解消しました。
- `dateFormatter.date(from:)!` や `.first!` / `.max()!` などの強制アンラップを排除し、集計ヘルパー `aggregatePeriod(_:)` に共通化しました。

### 1.5 全銘柄グリッドのプレースホルダー高さ・D&D並び替え修正 (`AltCP/ContentView.swift`)
- `fullCodesPlot()` を `GeometryReader` で囲み、ウィンドウ幅から算出される実カラム数に基づいて行数ベースのプレースホルダー高さを計算するよう修正しました（1列前提によるスクロール高さ・`GoTo` 位置ズレの解消）。
- `multiPlot()` の `reorderTicker(_:before:)` で、要素削除後に `insertionIndex != sourceIndex` を比較していたため隣接要素の並び替えが失敗していたバグを修正しました。

---

## 2. 並行処理・Swift Concurrency の改善

### 2.1 起動時メインスレッドブロッキングの解消 (`AltCP/AppState.swift`, `AltCP/ContentView.swift`, `AltCP/glob_.swift`)
- `AppState.init()` で `Task.sync`（`DispatchSemaphore.wait()`）を用いて同期実行していた銘柄テーブル取得を廃止しました。
- `AppState` に `@MainActor` を付与し、非同期メソッド `loadCodes() async` を追加して `ContentView` の `.task` モディファイアから読み込む構成へ変更しました。
- 不要になった `Task.sync`（および `import Dispatch`）を `glob_.swift` から削除しました。

### 2.2 `VM` の二重ロード・競合状態解消 (`AltCP/VM.swift`)
- `init(ticker:typ:)` 実行時に `typ` と `ticker` の `didSet` から非同期 `Task` が2つ走っていた問題を、`isConfigured` フラグにより初期化完了後に1回だけロードする構成へ修正しました。
- ロード中の `Task` を `loadTask` に保持し、新規取得前に `loadTask?.cancel()` を行う `scheduleFetch()` に統合しました。
- `.wk` / `.mn` 分岐の `try! await` を廃止し、3分岐共通の `do-catch` と `isFinite` サニタイズへ統一しました。
- 未使用だった `import Combine` を削除しました。

---

## 3. パフォーマンス改善

### 3.1 ホバー時の再描画範囲を限定 (`AltCP/StockView.swift`)
- マウス位置 `@State`（`hoLoc` / `oldLoc`）および `CursorLine`・OHLCV テキスト表示を独立したサブビュー `CursorOverlayView` へ切り出しました。
- マウスホバー時の状態更新が `StockView` 本体やローソク足 `Canvas` の再描画を誘発しない構造になりました。

### 3.2 銘柄情報参照の $O(1)$ 化 (`AltCP/AppState.swift`, `AltCP/ext_Content.swift`, `AltCP/ext_StockView.swift`)
- `AppState` に `[String: [String]]`（`codeMap`）と `[String: Int]`（`codeIndexMap`）のキャッシュを追加し、`info(for:)` / `index(for:)` を $O(1)$ で取得できるよう改善しました。
- `gridlinesNcompanyInfo` および `StockView.findInfo` が毎回 `binarySearch` や `first(where:)` で線形探索していた負荷を解消しました。

### 3.3 フォーマッタの共有・不変化 (`AltCP/glob_.swift`)
- `Double.formatNumber` 呼び出しごとに `NumberFormatter` を生成していた処理を、`NumberFormatting.decimal` の静的共有インスタンスに変更し、非有限値ガードと安全なフォールバックを追加しました。
- `Date.formatter` の `.dateFormat` を都度書き換えていた処理を解消し、`"yyyy/MM/dd"`（`en_US_POSIX`・`gregorian`）固定の不変フォーマッタとしました。

---

## 4. 保守性・環境依存の改善

### 4.1 データベースパスの環境非依存化 (`AltCP/DBPath.swift`)
- `/Users/tanaka/Library/Application Support/ChartPlot/` のハードコードを廃止し、`FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)` を基準にパスを解決するよう変更しました。

### 4.2 モディファイア・ポップオーバー・不要コードの整理 (`AltCP/mod_ContentView.swift`, `AltCP/glob_.swift`, `AltCP/ext_StockView.swift`)
- 未使用だった `TitleBarBtn`・`TitleBarMnu`・`Array.revert`・`makeLimitedCodesContaingStr` を削除しました。
- `TitleBarSelectBtn` を `TitleBarGoToBtn` と同様に `Identifiable` モデル（`SelectItem`）・大文字小文字を区別しない `localizedCaseInsensitiveContains`・`@FocusState` へ統一し、`@AppStorage` と重複していた `UserDefaults.standard.set` を削除しました。
- `ext_StockView.swift` の `findNext` / `codeInfo` から強制アンラップを排除しました。

---

## 5. テストの追加と検証結果

### 5.1 Swift Testing ターゲット追加 (`AltCPTests/AltCPTests.swift`)
以下の7ケースを実装し、外部データベースに依存せずコアロジックを自動検証できるようにしました。
- `emptyCandlesSafety()`: 空配列時の `VM` プロパティ安全確認
- `flatPriceSafety()`: 価格変動ゼロ（`qheight == 0`）時の安全確認
- `monthlyConversionAcrossYears()`: 年を跨ぐ同月の月足集計分離確認
- `weeklyConversionAcrossYears()`: 年を跨ぐ同週番号の週足集計分離確認
- `queueConversion()`: `str2Que` の重複排除・空白トリム・上限（`MAXSIZE`）維持確認
- `numberFormatting()`: `Double.formatNumber` のフォーマットおよび `NaN` / `Infinity` 安全性確認
- `appStateLookup()`: `AppState.info(for:)` / `index(for:)` の $O(1)$ ルックアップ確認

### 5.2 ビルド・テスト実行結果
- **ビルド (`BuildProject`)**: 成功（エラー 0件・警告 0件）
- **テスト (`RunAllTests`)**: `AltCPTests` **7件中7件パス**（失敗 0件・スキップ 0件）

---

## 6. 変更ファイル一覧

| ファイル | 主な変更内容 |
| --- | --- |
| `AltCP/AppState.swift` | `@MainActor` 化、`loadCodes() async` 追加、`Task.sync` 廃止、辞書キャッシュ追加 |
| `AltCP/ContentView.swift` | `.task` での非同期ロード、実カラム数に基づくプレースホルダー高さ計算、`reorderTicker` バグ修正 |
| `AltCP/DBPath.swift` | `FileManager` を用いた Application Support ディレクトリ動的解決 |
| `AltCP/StockView.swift` | `CursorOverlayView` 分離、初期化強制アンラップ廃止、ホバー範囲・ゼロ除算ガード |
| `AltCP/VM.swift` | `scheduleFetch()` による単一非同期ロードとキャンセル制御、`yticks`/`xticks` 安全化 |
| `AltCP/ext_Content.swift` | 各 `Canvas` 描画の空配列・ゼロ除算ガード、$O(1)$ 銘柄情報参照 |
| `AltCP/ext_StockView.swift` | `env.info(for:)` 利用、強制アンラップ除去 |
| `AltCP/ext_VM.swift` | 年＋週／年＋月による週足・月足集計バグ修正、強制アンラップ除去 |
| `AltCP/glob_.swift` | 不変 `Date.formatter`、共有 `NumberFormatter`、未使用コード削除 |
| `AltCP/mod_ContentView.swift` | `OnKeyPress` 境界バグ・強制アンラップ修正、`TitleBarSelectBtn` 統一、旧コード削除 |
| `AltCPTests/AltCPTests.swift` | Swift Testing によるユニットテスト新規追加 |
