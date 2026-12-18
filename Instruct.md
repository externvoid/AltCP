- このworkspaceにはAltCP.xcodeprojが格納されておりXcodeで開くことが出来ます。
- AltCP.xcodeprojはmacOS用アプリです。
- アプリは東京証券取引所で取引される銘柄の株価チャートを表示します
- アプリはNWer Frameworkに依存しておりこのFrameworkは/Users/tanaka/Documents/SwiftUI_app/NWerにあります

- 次の4つの関数のいずれか1つを呼ぶことでStockViewの4つの表示モードが切り替わります。

multiPlot(): BookMark
fullCodesPlot(): 銘柄コード順に3800銘柄をScrollViewに表示
singlePlot(): Windowに1銘柄のみを大きく表示
dwmPlot(): 1銘柄を日足、週足、月足表示する

# fullCodesPlotが呼ばれた時にのみタイトルバーにGoToボタンを配置して銘柄を選択するpopUpを起動できる様にして下さい。選択した銘柄がScrollView内のLazyVGridのどこかに現れる様にスクロールさせて下さい。
