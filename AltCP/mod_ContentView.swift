//  Created by Tanaka Hiroshi on 2024/11/23.
import SwiftUI

// MARK: ViewModifier 1
struct OnHover: ViewModifier {
  //  var hoLoc: CGPoint  // = .zero
  //  var oldLoc: CGPoint  // = .zero
  @Binding var hoLoc: CGPoint  // = .zero
  @Binding var oldLoc: CGPoint  // = .zero
  let fsize: CGSize
  func body(content: Content) -> some View {
    content.onContinuousHover { isHovered in
      switch isHovered {
        case .active(let loc):
          hoLoc = loc
          oldLoc = loc
          //        print("loc: \(loc)")
        case .ended:
          if oldLoc.x < fsize.width / 2.0 {
            hoLoc = .zero
          } else {
            hoLoc = CGPoint(x: fsize.width, y: 0.0)
          }
      }
    }
  }
}

// MARK: ViewModifier 2, see Function-Key Unicode Values
// https://www.hackingwithswift.com/quick-start/swiftui/how-to-detect-and-respond-to-key-press-events
struct OnKeyPress: ViewModifier {
  var c: VM // inout
  //  @Binding var c: VM  //
  let codes: [[String]]
  let off: Int = 100
  func body(content: Content) -> some View {
    content
      .focusable()
      .onKeyPress { press in
        // 押されたキーが矢印キーかどうかを判定
        let keyEquivalent = press.characters.first!
        let pos = codes.binarySearch { $0[0] < c.ticker }
        if keyEquivalent == Character(UnicodeScalar(NSRightArrowFunctionKey)!) {
          print("right pressed")
          Task {
            if pos == codes.count - 1 {
              c.ticker = codes.first!.first!
            } else {
              c.ticker = codes[pos + 1].first!
            }
          }
          return .handled
        } else if keyEquivalent == Character(UnicodeScalar(NSUpArrowFunctionKey)!) {
          print("up pressed")
          Task {
            if pos >= codes.count - off {
              c.ticker = codes[pos + off - codes.count].first!
            } else {
              c.ticker = codes[pos + off].first!
            }
          }
          return .handled
        } else if keyEquivalent == Character(UnicodeScalar(NSDownArrowFunctionKey)!) {
          print("down pressed")
          Task {
            if pos <= off {
              c.ticker = codes[pos - off + codes.count].first!
            } else {
              c.ticker = codes[pos - off].first!
            }
          }
          return .handled
        } else if keyEquivalent == Character(UnicodeScalar(NSLeftArrowFunctionKey)!) {
          print("left pressed")
          Task {
            if pos == 0 {
              c.ticker = codes.last!.first!
            } else {
              c.ticker = codes[pos - 1].first!
            }
          }
          return .handled
        }
        print(press.characters)
        return .handled
      }
  }
}

// MARK: ViewModifier 3
struct TitleBarBtn: ViewModifier {
  @Binding var typ: Typ
  func body(content: Content) -> some View {
    content
      .toolbar {
        HStack(spacing:0) {
          //          Spacer()

          Button(action: {
            debugPrint("Daily tapped")
            typ = .dy
          }) {
            if typ == .dy {
              Image(systemName: "d.square.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.red, .yellow)

            } else {
              Image(systemName: "d.square.fill")
            }
          }
          .disabled(typ == .dy)

          Button(action: {
            print("Weekly tapped")
            typ = .wk
          }) {
            if typ == .wk {
              Image(systemName: "w.square.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.blue, .pink)
            } else { // not trapped
              Image(systemName: "w.square.fill")
            }
          }
          .disabled(typ == .wk)

          Button(action: {
            print("Monthly selected")
            typ = .mn
          }) {
            if typ == .mn {
              Image(systemName: "m.square.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.red, .green)
            } else {
              Image(systemName: "m.square.fill")
            }
          }
          .disabled(typ == .mn)
        }
      } // toolbar
  }
}

// MARK: ViewModifier 4
struct TitleBarMnu: ViewModifier {
  @Binding var limit: Int
  @State var txt: String = "Input Num"
  @State var isShown: Bool = false
  func body(content: Content) -> some View {
    content
      .toolbar { // toolbarTitleMenu
        ToolbarItem(placement: .primaryAction) {
          Menu("Num") {
            Button(action: {
              limit = CANNUMSMA
              print("1 tapped")
            }) {
              Text(String(CANNUMSMA))
              if limit == CANNUMSMA {
                Image(systemName: "1.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.red, .green)
              } else {
                Image(systemName: "1.circle.fill")
              }
            }
            Button(action: {
              limit = CANNUMMID
              print("2 tapped")
            }) {
              Text(String(CANNUMMID))
              if limit == CANNUMMID {
                Image(systemName: "2.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.red, .yellow)
              } else {
                Image(systemName: "2.circle.fill")
              }
            }
            Button(action: {
              limit = CANNUMLAR
              print("3 tapped")
            }) {
              Text(String(CANNUMLAR))
              if limit == CANNUMLAR {
                Image(systemName: "3.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.blue, .pink)
              } else {
                Image(systemName: "3.circle.fill")
              }
            }
          }
        } // toolbar
      }
  }
}
//[swift - SwiftUI Add TextField to Menu - Stack Overflow](https://stackoverflow.com/questions/74061120/swiftui-add-textfield-to-menu)
// MARK: ViewModifier 5
struct TitleBarBtn2: ViewModifier {
  @Environment(AppState.self) var env
//  @Bindable private var env: AppState
  func body(content: Content) -> some View {
    content
      .toolbar {
        HStack(spacing:0) {
          Button { debugPrint("Daily tapped"); env.typ = .dy }
          label: {
            if env.typ == .dy { Image(systemName: "d.square.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.red, .yellow)
            } else { Image(systemName: "d.square.fill") }
          }.disabled(env.typ == .dy) // true: noninteractive

          Button { print("Weekly tapped"); env.typ = .wk }
          label: {
            if env.typ == .wk { Image(systemName: "w.square.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.blue, .pink)
            } else { Image(systemName: "w.square.fill") }
          }.disabled(env.typ == .wk)

          Button { print("Monthly selected"); env.typ = .mn }
          label: {
            if env.typ == .mn { Image(systemName: "m.square.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.red, .green)
            } else { Image(systemName: "m.square.fill") }
          }.disabled(env.typ == .mn)
          if env.selection != nil {
            Button { print("DWM candle selected"); env.typ = .all }
            label: {
              if env.typ == .all { Image(systemName: "star.square.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.yellow, .blue)
              } else { Image(systemName: "star.square.fill") }
            }.disabled(env.typ == .all)
          }
        }
      } // toolbar
  }
}

// MARK: ViewModifier 6
struct TitleBarMnu2: ViewModifier {
  @Environment(AppState.self) var env
  @State var txt: String = "Input Num"
  @State var isShown: Bool = false
  func body(content: Content) -> some View {
    content
      .toolbar { // toolbarTitleMenu
        ToolbarItem(placement: .primaryAction) {
          Menu("Menu") {
            Button(action: {
              env.limit = CANNUMSMA
              print("1 tapped")
            }) {
              Text(String(CANNUMSMA))
              if env.limit == CANNUMSMA {
                Image(systemName: "1.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.red, .green)
              } else {
                Image(systemName: "1.circle.fill")
              }
            }
            Button(action: {
              env.limit = CANNUMMID
              print("2 tapped")
            }) {
              Text(String(CANNUMMID))
              if env.limit == CANNUMMID {
                Image(systemName: "2.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.red, .yellow)
              } else {
                Image(systemName: "2.circle.fill")
              }
            }
            Button(action: {
              env.limit = CANNUMLAR
              print("3 tapped")
            }) {
              Text(String(CANNUMLAR))
              if env.limit == CANNUMLAR {
                Image(systemName: "3.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.blue, .pink)
              } else {
                Image(systemName: "3.circle.fill")
              }
            }

            Divider()

            Button(action: {
              env.mode = .hist
              print("hist tapped")
            }) {
              Text(String("Hist"))
              if env.mode == .hist {
                Image(systemName: "h.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.indigo, .orange)
              } else {
                Image(systemName: "h.circle.fill")
              }
            }
            Button(action: {
              env.mode = .full
              print("full tapped")
            }) {
              Text(String("Full"))
              if env.mode == .full {
                Image(systemName: "f.circle.fill")
                  .symbolRenderingMode(.palette)
                  .foregroundStyle(.indigo, .orange)
              } else {
                Image(systemName: "f.circle.fill")
              }
            }
          } // Menu
        } // toolbar
      }
  }
}

// MARK: ViewModifier 7 - TitleBarSelectBtn
struct TitleBarSelectBtn: ViewModifier {
  @Environment(AppState.self) var env
  @AppStorage("foo") var selStr: String = "0000,6952,9432,1301,130A"
  @State var isShown: Bool = false
  @State var scrollPosition: Int? = 0
  @State var txt: String = ""

  var sels: Queue<String> { str2Que(selStr) }
  var allItems: [String] {
    env.codes.map { e in e[0] + ": " + e[1] + ": " + e[2] }
  }
  var items: [String] {
    txt.isEmpty ? allItems : allItems.filter { $0.contains(txt) }
  }

  func body(content: Content) -> some View {
    content
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            isShown = true
          } label: {
            HStack(spacing: 4) {
              Image(systemName: "plus.circle")
              Text("Select")
            }
          }
          .popover(isPresented: $isShown) {
            popUp
              .frame(width: 300, height: 300)
          }
        }
      }
  }

  @ViewBuilder
  var popUp: some View {
    VStack {
      textBox(txt: $txt)
      ScrollViewReader { proxy in
        ScrollView {
          LazyVStack(spacing: 0) {
            ForEach(0..<items.count, id: \.self) { number in
              Button(action: {
                scrollPosition = number
                let t = items[number].components(separatedBy: ":").first ?? ""
                selectTicker(t)
                print("tapped \(scrollPosition!)")
                print("tapped \(items[number])")
              }) {
                Text(items[number])
                  .fontDesign(.monospaced)
                  .frame(width: 260, height: 20, alignment: .topLeading)
                  .lineLimit(1)
                  .foregroundColor(.blue)
              }
              .background(Color.black.opacity(0.7))
              .id(number)
            }
            .scrollTargetLayout()
          }
        }
        .scrollPosition(id: $scrollPosition)
        .onAppear {
          proxy.scrollTo(scrollPosition, anchor: .leading)
        }
      }
    }
    .padding()
    .onChange(of: txt) {
      scrollPosition = 0
    }
  }

  func textBox(txt: Binding<String>) -> some View {
    HStack {
      Spacer()
      TextField("code or name", text: txt).font(.title3)
        .onSubmit {
          print("press Enter: \(txt.wrappedValue)")
          if !items.isEmpty {
            let t = items[0].components(separatedBy: ":").first ?? ""
            selectTicker(t)
          } else {
            isShown = false
          }
        }
      Spacer()
      Button {
        self.txt = ""
      } label: {
        Image(systemName: "xmark.circle").resizable()
          .frame(width: 25, height: 25)
          .scaledToFit()
      }
    }
  }

  private func selectTicker(_ t: String) {
    guard !t.isEmpty else { return }
    if let a = makeSelStr(sels.ar, t) {
      selStr = a
    }
    if env.selection != nil {
      env.selection = t
      env.titleBar = t
    }
    isShown = false
  }

  private func makeSelStr(_ ar: [String], _ choice: String) -> String? {
    let selStr: String
    var br: [String] = Array(ar)
    let t = ar.joined(separator: ",")
    if !ar.contains(choice) {
      if ar.count >= MAXSIZE {
        br.remove(at: 0)
        selStr = br.joined(separator: ",") + "," + choice
      } else {
        selStr = t.isEmpty ? choice : t + "," + choice
      }
      UserDefaults.standard.set(selStr, forKey: "foo")
      return selStr
    }
    return nil
  }
}

// MARK: ViewModifier 8 - TitleBarGoToBtn
struct TitleBarGoToBtn: ViewModifier {
  @Environment(AppState.self) private var env
  @State private var isShown: Bool = false
  @State private var scrollPosition: Int? = 0
  @State private var txt: String = ""
  @FocusState private var isTextFieldFocused: Bool

  let onSelect: (Int) -> Void

  private struct GoToItem: Identifiable {
    let id: Int
    let text: String
  }

  private var allItems: [GoToItem] {
    env.codes.enumerated().map { index, e in
      GoToItem(id: index, text: e.prefix(3).joined(separator: ": "))
    }
  }

  private var items: [GoToItem] {
    txt.isEmpty ? allItems : allItems.filter { $0.text.localizedCaseInsensitiveContains(txt) }
  }

  func body(content: Content) -> some View {
    content
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            isShown = true
          } label: {
            HStack(spacing: 4) {
              Image(systemName: "arrow.right.circle")
              Text("GoTo")
            }
          }
          .popover(isPresented: $isShown) {
            popUp
              .frame(width: 300, height: 300)
          }
        }
      }
  }

  @ViewBuilder
  private var popUp: some View {
    VStack {
      textBox(txt: $txt)
      ScrollViewReader { proxy in
        ScrollView {
          LazyVStack(spacing: 0) {
            ForEach(items) { item in
              Button(action: {
                scrollPosition = item.id
                selectItem(at: item.id)
              }) {
                Text(item.text)
                  .fontDesign(.monospaced)
                  .frame(width: 260, height: 20, alignment: .topLeading)
                  .lineLimit(1)
                  .foregroundColor(.blue)
              }
              .background(Color.black.opacity(0.7))
              .id(item.id)
            }
            .scrollTargetLayout()
          }
        }
        .scrollPosition(id: $scrollPosition)
        .onAppear {
          isTextFieldFocused = true
          let targetID = items.contains(where: { $0.id == scrollPosition })
            ? scrollPosition
            : items.first?.id
          if let targetID {
            proxy.scrollTo(targetID, anchor: .top)
          }
        }
        .onChange(of: txt) {
          let firstID = items.first?.id
          scrollPosition = firstID
          if let firstID {
            proxy.scrollTo(firstID, anchor: .top)
          }
        }
      }
    }
    .padding()
  }

  private func textBox(txt: Binding<String>) -> some View {
    HStack {
      Spacer()
      TextField("code or name", text: txt)
        .font(.title3)
        .focused($isTextFieldFocused)
        .onSubmit {
          if let firstItem = items.first {
            selectItem(at: firstItem.id)
          } else {
            isShown = false
          }
        }
      Spacer()
      Button {
        self.txt = ""
      } label: {
        Image(systemName: "xmark.circle")
          .resizable()
          .frame(width: 25, height: 25)
          .scaledToFit()
      }
    }
  }

  private func selectItem(at index: Int) {
    guard env.codes.indices.contains(index) else { return }
    isShown = false
    onSelect(index)
  }
}
