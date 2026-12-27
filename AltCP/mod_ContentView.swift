//  Created by Tanaka Hiroshi on 2024/11/23.
import SwiftUI

// MARK: - OnHover
struct OnHover: ViewModifier {
    @Binding var hoLoc: CGPoint
    @Binding var oldLoc: CGPoint
    let fsize: CGSize

    func body(content: Content) -> some View {
        content.onContinuousHover { isHovered in
            switch isHovered {
            case .active(let loc):
                hoLoc = loc
                oldLoc = loc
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

// MARK: - OnKeyPress
struct OnKeyPress: ViewModifier {
    var c: VM
    let codes: [[String]]
    let off: Int = 100

    func body(content: Content) -> some View {
        content
            .focusable()
            .onKeyPress(
                keys: [.leftArrow, .rightArrow, .upArrow, .downArrow],
                phases: [.down, .repeat]
            ) { press in
                guard !codes.isEmpty else { return .ignored }
                let rawPos = codes.binarySearch { ($0.first ?? "") < c.ticker }
                let pos = min(rawPos, codes.count - 1)

                let delta: Int
                switch press.key {
                case .rightArrow:
                    delta = 1
                case .leftArrow:
                    delta = -1
                case .upArrow:
                    delta = off
                case .downArrow:
                    delta = -off
                default:
                    return .ignored
                }

                let nextIndex = ((pos + delta) % codes.count + codes.count) % codes.count
                if let nextTicker = codes[nextIndex].first, !nextTicker.isEmpty {
                    c.ticker = nextTicker
                }
                return .handled
            }
    }
}

// MARK: - TitleBarBtn2
struct TitleBarBtn2: ViewModifier {
    @Environment(AppState.self) var env

    func body(content: Content) -> some View {
        content
            .toolbar {
                HStack(spacing: 0) {
                    Button {
                        env.typ = .dy
                    } label: {
                        if env.typ == .dy {
                            Image(systemName: "d.square.fill")
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.red, .yellow)
                        } else {
                            Image(systemName: "d.square.fill")
                        }
                    }
                    .disabled(env.typ == .dy)

                    Button {
                        env.typ = .wk
                    } label: {
                        if env.typ == .wk {
                            Image(systemName: "w.square.fill")
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.blue, .pink)
                        } else {
                            Image(systemName: "w.square.fill")
                        }
                    }
                    .disabled(env.typ == .wk)

                    Button {
                        env.typ = .mn
                    } label: {
                        if env.typ == .mn {
                            Image(systemName: "m.square.fill")
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.red, .green)
                        } else {
                            Image(systemName: "m.square.fill")
                        }
                    }
                    .disabled(env.typ == .mn)

                    if env.selection != nil {
                        Button {
                            env.typ = .all
                        } label: {
                            if env.typ == .all {
                                Image(systemName: "star.square.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.yellow, .blue)
                            } else {
                                Image(systemName: "star.square.fill")
                            }
                        }
                        .disabled(env.typ == .all)
                    }
                }
            }
    }
}

// MARK: - TitleBarMnu2
struct TitleBarMnu2: ViewModifier {
    @Environment(AppState.self) var env

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu("Menu") {
                        Button {
                            env.limit = CANNUMSMA
                        } label: {
                            Text(String(CANNUMSMA))
                            if env.limit == CANNUMSMA {
                                Image(systemName: "1.circle.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.red, .green)
                            } else {
                                Image(systemName: "1.circle.fill")
                            }
                        }
                        Button {
                            env.limit = CANNUMMID
                        } label: {
                            Text(String(CANNUMMID))
                            if env.limit == CANNUMMID {
                                Image(systemName: "2.circle.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.red, .yellow)
                            } else {
                                Image(systemName: "2.circle.fill")
                            }
                        }
                        Button {
                            env.limit = CANNUMLAR
                        } label: {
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

                        Button {
                            env.mode = .hist
                        } label: {
                            Text("Hist")
                            if env.mode == .hist {
                                Image(systemName: "h.circle.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.indigo, .orange)
                            } else {
                                Image(systemName: "h.circle.fill")
                            }
                        }
                        Button {
                            env.mode = .full
                        } label: {
                            Text("Full")
                            if env.mode == .full {
                                Image(systemName: "f.circle.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.indigo, .orange)
                            } else {
                                Image(systemName: "f.circle.fill")
                            }
                        }

                        Divider()

                        Button {
                            env.showMA.toggle()
                        } label: {
                            Text("MA")
                            Image(systemName: env.showMA ? "checkmark.circle.fill" : "circle")
                        }

                        Button {
                            env.showDeviation.toggle()
                        } label: {
                            Text("MA乖離率")
                            Image(systemName: env.showDeviation ? "checkmark.circle.fill" : "circle")
                        }

                        Divider()

                        ForEach(MovingAverageKind.allCases, id: \.self) { kind in
                            Button {
                                env.maKind = kind
                            } label: {
                                Text(kind.rawValue)
                                Image(systemName: env.maKind == kind ? "checkmark.circle.fill" : "circle")
                            }
                        }
                    }
                }
            }
    }
}

// MARK: - TitleBarSelectBtn
struct TitleBarSelectBtn: ViewModifier {
    @Environment(AppState.self) private var env
    @AppStorage("foo") private var selStr: String = "0000,6952,9432,1301,130A"
    @State private var isShown: Bool = false
    @State private var scrollPosition: Int? = 0
    @State private var txt: String = ""
    @FocusState private var isTextFieldFocused: Bool

    private struct SelectItem: Identifiable {
        let id: Int
        let code: String
        let text: String
    }

    private var sels: Queue<String> { str2Que(selStr) }

    private var allItems: [SelectItem] {
        env.codes.enumerated().map { index, e in
            SelectItem(
                id: index,
                code: e.first ?? "",
                text: e.prefix(3).joined(separator: ": ")
            )
        }
    }

    private var items: [SelectItem] {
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
    private var popUp: some View {
        VStack {
            textBox(txt: $txt)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in
                            Button {
                                scrollPosition = item.id
                                selectTicker(item.code)
                            } label: {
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
                        selectTicker(firstItem.code)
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

    private func selectTicker(_ ticker: String) {
        guard !ticker.isEmpty else { return }
        if let updated = makeSelStr(sels.ar, ticker) {
            selStr = updated
        }
        if env.selection != nil {
            env.selection = ticker
            env.titleBar = ticker
        }
        isShown = false
    }

    private func makeSelStr(_ ar: [String], _ choice: String) -> String? {
        guard !ar.contains(choice) else { return nil }
        var updated = ar
        if updated.count >= MAXSIZE {
            updated.removeFirst(updated.count - MAXSIZE + 1)
        }
        updated.append(choice)
        return updated.joined(separator: ",")
    }
}

// MARK: - TitleBarGoToBtn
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
                            Button {
                                scrollPosition = item.id
                                selectItem(at: item.id)
                            } label: {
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
