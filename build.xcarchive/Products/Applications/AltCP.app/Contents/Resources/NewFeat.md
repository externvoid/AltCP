# 移動平均（MA）・MA乖離率 実装方針

- **作成日**: 2026-12-21
- **対象**: `AltCP` (macOS アプリ)
- **前提**: `VM.swift` が全期間の足データ（`dy` / `wk` / `mn`）を保持し、末尾 `limit` 本（90 / 120 / 150）を表示用 `ar` として切り出す現在のアーキテクチャを前提とします。

---

## 1. 計算エンジンの選定（`TALib` vs 純 Swift）

プロジェクトには `BASE/libta_lib.xcframework`（`module TALib`）が含まれています。用途に応じた選択肢は以下の通りです。

| 選択肢 | メリット | 注意点・導入コスト |
| --- | --- | --- |
| **A. `TALib` (`TA_SMA` / `TA_EMA`) を利用** | 将来 RSI・MACD・ボリンジャーバンド・一目均衡表等のテクニカル指標へ拡張しやすい | ・アプリ起動時に 1度 `TA_Initialize()`（終了時 `TA_Shutdown()`）の呼び出しが必要（`ta_common.h` 準拠）<br>・`libta_lib.0.dylib` の Embed & Sign 設定やアーカイブ時のランタイムパス確認が必要 |
| **B. 純 Swift（スライディングウィンドウ）で計算** | 外部 dylib 依存・初期化不要、$O(N)$ で高速、Swift Testing での単体テストが容易 | ・他指標を増やす際に都度アルゴリズムを実装する必要がある |

### 推奨アプローチ
- **Protocol / ヘルパーで計算層を抽象化**し、`TALib` を使う場合でも呼び出し元（`VM`）が C API のポインタ操作を意識しない構成にします。
- MA と MA乖離率のみをまず最速・安定実装する場合は純 Swift の $O(N)$ スライディングウィンドウで開始し、今後テクニカル指標を拡充する段階で `TALib` バックエンドへ差し替えられるようにしておくと安全です。
- `TALib` を直接採用する場合は、`AltCPApp` 起動時に `TA_Initialize()` を 1回実行し、`TA_SMA` / `TA_EMA` の出力配列（`outBegIdx`, `outNBElement`）を入力配列長に合わせて先頭を `nil` パディングした `[Double?]` へ変換するラッパーを用意します。

---

## 2. データ設計（`VM` / `AppState`）

### 2.1 全期間データで計算してから `suffix(limit)` で切り出す
表示用配列 `ar`（例: 90本）に対して 75日移動平均を計算すると、左端の74本が欠損します。現在の `VM` はすでに全期間配列 `dy` / `wk` / `mn` を保持しているため、**切り出し前の全期間配列に対して MA・乖離率を計算し、最後に `suffix(count)` で `ar` と揃える**のが最適です。

### 2.2 時間足ごとのデフォルト期間プリセット

| 時間足 (`Typ`) | 短期 | 中期 | 長期 | 乖離率の基準線（例） |
| --- | --- | --- | --- | --- |
| 日足 (`.dy`) | 5日 | 25日 | 75日 | 25日MA 乖離率（＋任意で5日/75日切替） |
| 週足 (`.wk`) | 13週 | 26週 | 52週 | 26週MA 乖離率 |
| 月足 (`.mn`) | 6ヶ月 | 12ヶ月 | 24ヶ月 | 12ヶ月MA 乖離率 |

### 2.3 `VM` に持たせるプロパティ案
- 計算結果（表示ウィンドウ `ar` と同じ長さ・同じインデックス対応）:
  - `public var maLines: [Int: [Double?]] = [:]`（キー: 期間、値: `[Double?]`）
  - `public var deviationSeries: [Double?] = []`（基準期間の MA 乖離率 `%`）
- 計算式（`ma > 0` のガード付き）:
  $$\text{MA乖離率(\%)} = \frac{\text{close}_i - \text{MA}_i}{\text{MA}_i} \times 100$$
- **Y軸レンジ（`VM.min` / `VM.max`）の調整**:
  - `showMA == true` のときは、表示中の MA 値（非 `nil` 要素）も `min` / `max` の算出対象に含めることで、MA 線がチャート上下端で見切れるのを防ぎます。

### 2.4 `AppState` の表示設定
全チャートで一括切替できるよう、`AppState` に表示設定を追加します（`TitleBarMnu2` からトグル）。
- `var showMA: Bool = true`
- `var showDeviation: Bool = false`（またはサブパネル表示モード: 出来高 / 乖離率 / 両方）
- `var deviationPeriod: Int? = nil`（`nil` 時は時間足デフォルトの中期 MA を使用）

---

## 3. UI・描画設計（`ext_Content.swift` / `StockView.swift`）

### 3.1 移動平均線（MA）の重ね描き（`ext_Content.swift`）
- `candlestick(_ ctx: GraphicsContext, _ size: CGSize)` と**同じ座標変換**（`mt0` + `mtx`）で `Path` を構築・描画します。
- 先頭など `nil` の区間はスキップし、連続した非 `nil` 区間ごとに `move(to:)` / `addLine(to:)` します。
- X座標は各ローソク足の中央 `(CGFloat(i) + 0.5) * w` に合わせると、ヒゲ・実体の中心を滑らかに通ります。
- 推奨カラー（例）:
  - 短期: `.green`（または `.cyan`）
  - 中期: `.orange`
  - 長期: `.purple`

### 3.2 MA乖離率のサブパネル描画（`ext_Content.swift`）
現在の `candle(fsize:)` は縦方向に「上 3/4: ローソク足」「下 1/4: 出来高」で構成されています。次のいずれか（または切替式）を推奨します。
- **案1（3段分割）**: ローソク足 `60%` / 出来高 `20%` / MA乖離率 `20%`（`showDeviation == false` のときは現行 `75% / 25%` を維持）
- **案2（下段切替）**: 下段 `25%` をツールバー設定で「出来高」⇔「MA乖離率」に切り替え

乖離率パネルの描画内容：
- Y軸範囲: `maxAbs = max(abs(minDev), abs(maxDev), 1.0)` として `[-maxAbs, +maxAbs]` を対称に取る（または上側・下側の最大値に合わせる）。
- `0%` ラインを水平破線で描画。
- 各バーの描画: 折れ線（`.yellow` / `.mint`）または `0%` 基準の正（赤/青）・負（青/赤）バーグラフ。
- 左上に現在値や最大最小 `%`（例: `±12.4%`）の薄いラベルを表示。

### 3.3 ホバー HUD への表示（`StockView.swift` - `CursorOverlayView`）
`CursorOverlayView` はすでにローソク足 `Canvas` から分離されているため、ホバー時の数値を低コストで追加できます。
- `CursorOverlayView` に `maLines` と `deviationSeries` を渡し、`hoveredIndex` 位置の値を 1行追加表示します。
  - 表示例: `MA25: 2,450.5  乖離: +3.21%`
- 約4,000銘柄グリッドの小さなカードでも、カーソルを合わせるだけで正確な MA 値と乖離率を確認できます。

---

## 4. パフォーマンス・テスト観点

### パフォーマンス
- **計算タイミング**: MA・乖離率は `VM.dy` / `wk` / `mn` 更新時および `typ` / `limit` 変更時にのみ計算し、`Canvas` の描画クロージャ内では計算しません。
- **4,000銘柄スクロール時**: `fullCodesPlot()` で表示範囲内チャンクのみ `VM` が生成される設計のため、純 Swift または `TA_SMA` による $O(N)$ 計算（1銘柄あたり数千本でもマイクロ秒〜サブミリ秒単位）は実用上十分な速度で動作します。

### ユニットテスト（`AltCPTests` へ追加）
1. **SMA 計算の正確性**: 手計算できる小規模データ（期間3・5等）で先頭 `period - 1` 個が `nil`、以降が正確な平均値になること。
2. **切り出し境界の欠損防止**: 全期間 100本・表示 `limit = 30`・期間 `25` のとき、`ar` 先頭要素にも有効な MA 値が入ること。
3. **MA乖離率計算とゼロガード**: `close == ma` で `0%`、`close = 110, ma = 100` で `+10%`、`ma == 0` 時は `nil` となり `NaN`/`Inf` が混入しないこと。
4. **時間足切替**: `.dy` / `.wk` / `.mn` それぞれで正しい期間セットが適用されること。

---

## 5. 実装ステップ（推奨順）

1. **計算モジュール追加**: `Indicator.swift`（仮称）を作成し、`sma(closes:period:)`・`deviationRate(closes:ma:)` を純 Swift（または `TALib` ラッパー）で実装＋`AltCPTests` で単体検証。
2. **`VM` / `AppState` 拡張**: `VM` に `maLines`・`deviationSeries`・Y軸レンジ反映を追加し、`AppState` に `showMA` / `showDeviation` を追加。
3. **`Canvas` 描画実装**: `ext_Content.swift` に `movingAverages(_:_:)` と `deviationChart(_:_:)` を実装し、`candle(fsize:)` へ組み込み。
4. **HUD・UI 接続**: `CursorOverlayView` への MA・乖離率数値表示と、`TitleBarMnu2` への表示トグル追加。
