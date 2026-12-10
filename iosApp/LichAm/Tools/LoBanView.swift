import SwiftUI
import LichAmCore

/// Thước Lỗ Ban (LoBanPage Android, docs/design/lo-ban-v1): chọn theo vật cần đo, thước kéo được như cuộn thước thật
/// (cung tốt đỏ son, cung xấu đen, chữ Hán tên cung), con dấu "Cung đỏ / Cung đen", gợi ý số đẹp gần nhất.
/// Màu đỏ trên thước là quy ước truyền thống (đỏ = tốt); nút bấm theo màu nhóm Phong thủy, thẻ Bàn thờ theo nâu đồng.
/// Lời và phép tính ở LoBanUi (core), dùng chung với Android.
struct LoBanView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var tabIndex: Int
    @State private var values: [Double]
    @State private var dim: Int
    @State private var doorDim: Int
    @State private var solidDim: Int
    @State private var mm: Bool
    @State private var frameT: Double
    // Khung cửa đã mang sang thẻ đồ đạc: số lọt lòng và bề dày lúc mang (0 = chưa mang).
    @State private var carryW = 0.0
    @State private var carryH = 0.0
    @State private var carryT = 0.0
    @State private var table = false
    @State private var how = false
    @FocusState private var typing: Bool

    private let ui = LoBanUi.shared
    private static let d = UserDefaults.standard

    init() {
        let d = Self.d
        func i(_ k: String) -> Int { d.integer(forKey: "loban." + k) }
        _tabIndex = State(initialValue: min(2, max(0, i("tab"))))
        _dim = State(initialValue: min(2, max(0, i("dim"))))
        _doorDim = State(initialValue: min(1, max(0, i("doorDim"))))
        _solidDim = State(initialValue: min(2, max(0, i("solidDim"))))
        _mm = State(initialValue: d.bool(forKey: "loban.mm"))
        let ft = d.double(forKey: "loban.frameT")
        _frameT = State(initialValue: ft > 0 ? ft : LoBan.shared.FRAME_DEFAULT)
        let keys = LoBanUi.shared.KEYS
        let defs = LoBanUi.shared.DEFAULTS.map { $0.doubleValue }
        _values = State(initialValue: keys.enumerated().map { n, k in
            let v = d.double(forKey: "loban." + k)
            return v > 0 ? v : defs[n]
        })
    }

    private var tab: LoBanUi.Tab { ui.TABS[tabIndex] }
    private var ruler: LoBan.Ruler { tab.ruler }
    private var altar: Bool { ruler == .amPhan }
    private var slot: Int {
        switch tabIndex {
        case 0: return doorDim == 0 ? 0 : 5
        case 1: return [1, 6, 7][solidDim]
        default: return 2 + dim
        }
    }
    private var cm: Double { values[slot] }

    // Điểm nhấn theo thẻ: Bàn thờ nâu đồng (LunarTone), còn lại màu nhóm Phong thủy.
    private var acc: Color { altar ? LAColor.lunar : HubTone.phongThuy.ink }
    private var accLine: Color { altar ? LAColor.dyn(0x926A31, 0xC09F62) : HubTone.phongThuy.accLine }
    private var accContainer: Color { altar ? LAColor.dyn(0xF5EAD3, 0x473B23) : HubTone.phongThuy.container }
    private var ptAcc: Color { HubTone.phongThuy.ink }
    private var ptLine: Color { HubTone.phongThuy.accLine }
    private var faint: Color { scheme == .dark ? LAColor.ink2 : LAColor.ink3 }

    private func len(_ v: Double) -> String { ui.len(v: v, mm: mm) }
    private func num(_ v: Double) -> String { ui.num(v: v, mm: mm) }
    private func setCm(_ v: Double) { values[slot] = (min(999, max(0.5, v)) * 10).rounded() / 10 }

    var body: some View {
        let reading = ui.read(cm: cm, r: ruler)
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in ScrollView {
                VStack(spacing: 16) {
                    tabs
                    measureCard
                    resultCard(reading)
                    if tabIndex == 0 { frameCard }
                    if !reading.good || reading.nearEdge { nearestBlock }
                    commonBlock.id("qa-common")
                    tableBlock
                    howBlock
                    Text("Thước Lỗ Ban là kinh nghiệm dân gian khi làm nhà; nên kết hợp với công năng và thẩm mỹ.")
                        .font(LAType.label).foregroundColor(faint).padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                // CI: qa_loban_at cuộn tới một phần (common).
                if let at = Self.d.string(forKey: "qa_loban_at"), !at.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo("qa-" + at, anchor: .top) }
                }
            } }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, HubTone.phongThuy.tone)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Xong") { typing = false } }
        }
        .onChange(of: tabIndex) { _ in typing = false; save() }
        .onChange(of: dim) { _ in typing = false; save() }
        .onChange(of: doorDim) { _ in typing = false; save() }
        .onChange(of: solidDim) { _ in typing = false; save() }
        .onChange(of: mm) { _ in typing = false; save() }
        .onChange(of: frameT) { _ in save() }
        .onChange(of: values) { _ in save() }
    }

    private func save() {
        let d = Self.d
        d.set(tabIndex, forKey: "loban.tab"); d.set(dim, forKey: "loban.dim")
        d.set(doorDim, forKey: "loban.doorDim"); d.set(solidDim, forKey: "loban.solidDim")
        d.set(mm, forKey: "loban.mm"); d.set(frameT, forKey: "loban.frameT")
        for (n, k) in ui.KEYS.enumerated() { d.set(values[n], forKey: "loban." + k) }
    }

    private var header: some View {
        HStack(spacing: 4) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.ink)
                    .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
            }
            .buttonStyle(.plain).accessibilityLabel("Quay lại")
            Text("Thước Lỗ Ban").font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1)
                .frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8).frame(minHeight: 60)
    }

    // MARK: chọn vật cần đo

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                let t = ui.TABS[i]
                let on = i == tabIndex
                let lunar = t.ruler == .amPhan
                let fill = lunar ? LAColor.lunar : HubTone.phongThuy.fill
                let onInk = lunar ? LAColor.dyn(0xFFFFFF, 0x2A1E06) : Color.white
                Button { tabIndex = i } label: {
                    VStack(spacing: 2) {
                        Text(t.title).font(LAType.labelStrong).foregroundColor(on ? onInk : LAColor.ink)
                        Text(t.sub).font(LAType.chip.weight(.regular)).foregroundColor(on ? onInk.opacity(0.85) : LAColor.ink2)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 4).padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 56, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 14).fill(on ? fill : Color.clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper2))
    }

    // MARK: số đo và thước

    private var measureCard: some View {
        let dims: [(String, Int)] = tabIndex == 0 ? [("Rộng", 0), ("Cao", 5)]
            : tabIndex == 1 ? [("Dài", 1), ("Rộng", 6), ("Cao", 7)] : [("Ngang", 2), ("Sâu", 3), ("Cao", 4)]
        let dimSel = tabIndex == 0 ? doorDim : tabIndex == 1 ? solidDim : dim
        let tone = altar ? LAColor.lunar : HubTone.phongThuy.ink
        let reading = ui.read(cm: cm, r: ruler)
        return VStack(spacing: 12) {
            Text(tab.measure).font(LAType.label).foregroundColor(faint).multilineTextAlignment(.center)
            HStack(spacing: 6) {
                ForEach(Array(dims.enumerated()), id: \.offset) { i, item in
                    let v = values[item.1]
                    let good = ui.read(cm: v, r: ruler).good
                    let on = dimSel == i
                    Button {
                        switch tabIndex { case 0: doorDim = i; case 1: solidDim = i; default: dim = i }
                    } label: {
                        VStack(spacing: 2) {
                            Text(item.0).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                            HStack(spacing: 5) {
                                Circle().fill(good ? Color(hex: 0xA8352A) : LAColor.ink).frame(width: 8, height: 8)
                                Text(len(v)).font(LAType.label).foregroundColor(LAColor.ink2)
                            }
                        }
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
                        .background(RoundedRectangle(cornerRadius: 14).fill(on ? tone.opacity(0.12) : Color.clear))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(on ? tone : LAColor.line, lineWidth: on ? 1.5 : 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(item.0), \(len(v)), \(good ? "cung đỏ" : "cung đen")")
                    .accessibilityAddTraits(on ? [.isSelected] : [])
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            if tabIndex == 1 && carryT > 0, let sum = carrySum {
                Text("Khung cửa phủ bì: \(sum)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center)
            }
            HStack(spacing: 12) {
                LBStepButton(text: "−", label: mm ? "Bớt 5 mm" : "Bớt 0,5 cm", ink: acc, line: accLine) { setCm(values[slot] - 0.5) }
                LBCmField(cm: cm, mm: mm, typing: $typing) { setCm($0) }
                LBStepButton(text: "+", label: mm ? "Thêm 5 mm" : "Thêm 0,5 cm", ink: acc, line: accLine) { setCm(values[slot] + 0.5) }
            }
            HStack(spacing: 2) {
                ForEach([false, true], id: \.self) { u in
                    let on = mm == u
                    Button { mm = u } label: {
                        Text(u ? "mm" : "cm").font(LAType.labelStrong).foregroundColor(on ? LAColor.ink : LAColor.ink2)
                            .frame(minWidth: 56, minHeight: 40)
                            .background(Capsule().fill(on ? LAColor.paper : Color.clear))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? [.isSelected] : [])
                }
            }
            .padding(3).background(Capsule().fill(LAColor.paper2))
            LBTape(cm: cm, ruler: ruler, desc: "Thước Lỗ Ban, đang ở \(len(cm)), cung \(reading.cung.name), \(reading.good ? "tốt" : "nên tránh")") {
                typing = false; setCm($0)
            }
            Text("Chạm số để nhập, kéo thước để đổi").font(LAType.label).foregroundColor(faint).multilineTextAlignment(.center)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .lbCard(scheme)
    }

    private var carrySum: String? {
        switch slot {
        case 6: return abs(values[6] - ui.frame(w: carryW, h: 0, t: carryT).width) < 0.05 ? ui.frameSumW(w: carryW, t: carryT, mm: mm) : nil
        case 7: return abs(values[7] - ui.frame(w: 0, h: carryH, t: carryT).height) < 0.05 ? ui.frameSumH(h: carryH, t: carryT, mm: mm) : nil
        default: return nil
        }
    }

    // MARK: kết luận

    private func resultCard(_ reading: LoBan.Reading) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(reading.good ? "TỐT" : "NÊN TRÁNH").font(LAType.labelStrong).tracking(0.3)
                            .foregroundColor(reading.good ? LAColor.son : LAColor.ink2)
                        HStack(alignment: .lastTextBaseline, spacing: 10) {
                            Text(reading.cung.name).font(LAType.dateField.leading(.tight)).foregroundColor(LAColor.ink)
                            Text(reading.cung.han).font(.system(size: 22, weight: .bold, design: .serif)).foregroundColor(LAColor.lunar)
                                .fixedSize()
                        }
                        Text("Cung nhỏ \(reading.sub.name): \(lowerFirst(reading.sub.meaning))").font(LAType.secondary).foregroundColor(LAColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    LBStamp(good: reading.good)
                }
                if let note = ui.note(cm: cm, r: ruler, mm: mm) {
                    HStack(alignment: .top, spacing: 10) {
                        RoundedRectangle(cornerRadius: 2).fill(reading.good ? LAColor.son : LAColor.ink3).frame(width: 3)
                        Text(note).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cùng số đo trên thước khác").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                    ForEach(ui.others(r: ruler), id: \.self) { r in
                        let x = ui.read(cm: cm, r: r)
                        Text("\(r.label) (\(r.tag)): \(x.cung.name), \(ui.verdict(x: x))").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                    if ruler == .thongThuy {
                        Text("Thước 42,9 cm (khung): xem Khung cửa phủ bì bên dưới").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                }
                if altar {
                    Text("Tùy nhà: nhiều thợ đo bàn thờ bằng thước 38,8 cm, có nơi dùng thước 42,9 cm cho bàn thờ trong nhà ở. Chọn số đẹp trên cả hai thước thì yên tâm hơn.")
                        .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            ShareLink(item: ui.shareText(tabIndex: Int32(tabIndex), v: values.map { KotlinDouble(double: $0) }, mm: mm, frameT: frameT)) {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 16, weight: .semibold))
                    Text("Gửi số đo cho thợ").font(LAType.secondaryStrong)
                }
                .foregroundColor(acc)
                .frame(maxWidth: .infinity, minHeight: 48)
                .overlay(Capsule().strokeBorder(accLine, lineWidth: 1.5))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lbCard(scheme)
    }

    private func lowerFirst(_ s: String) -> String { s.prefix(1).lowercased() + s.dropFirst() }

    // MARK: khung cửa phủ bì

    private var frameCard: some View {
        let frame = ui.frame(w: values[0], h: values[5], t: frameT)
        let rows: [(String, String, Double)] = [
            ("Rộng", ui.frameSumW(w: values[0], t: frameT, mm: mm), frame.width),
            ("Cao", ui.frameSumH(h: values[5], t: frameT, mm: mm), frame.height),
        ]
        return VStack(alignment: .leading, spacing: 10) {
            Text("Khung cửa phủ bì").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Đo bằng thước 42,9 cm, lấy mép ngoài khung. Rộng cộng bề dày hai bên khung, cao cộng bề dày khung trên.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Text("Bề dày khung mỗi bên").font(LAType.secondary).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                LBStepButton(text: "−", label: mm ? "Bớt bề dày khung 5 mm" : "Bớt bề dày khung 0,5 cm", ink: ptAcc, line: ptLine) { frameT = max(0.5, frameT - 0.5) }
                Text(len(frameT)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(minWidth: 56)
                    .accessibilityLabel("Bề dày khung \(len(frameT))")
                LBStepButton(text: "+", label: mm ? "Thêm bề dày khung 5 mm" : "Thêm bề dày khung 0,5 cm", ink: ptAcc, line: ptLine) { frameT = min(30, frameT + 0.5) }
            }
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    let (name, sum, v) = row
                    let x = ui.read(cm: v, r: .duongTrach)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Circle().fill(x.good ? Color(hex: 0xA8352A) : LAColor.ink).frame(width: 8, height: 8)
                        Text("\(name): \(sum), \(x.cung.name), \(ui.verdict(x: x))").font(LAType.secondary).foregroundColor(LAColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text("Cửa có ngưỡng thì cộng thêm bề dày ngưỡng vào chiều cao.").font(LAType.label).foregroundColor(LAColor.ink2)
            }
            .accessibilityElement(children: .combine)
            Button {
                values[6] = frame.width; values[7] = frame.height
                carryW = values[0]; carryH = values[5]; carryT = frameT
                solidDim = doorDim == 0 ? 1 : 2; tabIndex = 1
            } label: {
                HStack {
                    Text("Đo tiếp khung \(len(frame.width)) × \(len(frame.height)) trên thước 42,9 cm").font(LAType.secondaryStrong)
                        .foregroundColor(ptAcc).frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(ptAcc)
                }
                .frame(minHeight: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lbCard(scheme)
    }

    // MARK: số đẹp gần nhất, cỡ hay dùng

    private var nearestBlock: some View {
        let list = ui.nearest(cm: cm, r: ruler, altar: altar).map { $0.doubleValue }
        return VStack(alignment: .leading, spacing: 10) {
            Text("Số đẹp gần nhất").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if altar { Text("Ưu tiên số đẹp trên cả thước 38,8 cm và 42,9 cm.").font(LAType.label).foregroundColor(LAColor.ink2) }
            HStack(spacing: 10) {
                ForEach(list, id: \.self) { v in
                    let r = ui.read(cm: v, r: ruler)
                    Button { typing = false; setCm(v) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(len(v)).font(LAType.greeting).foregroundColor(LAColor.ink)
                            Text("\(r.cung.name) · \(r.sub.name)").font(LAType.label).foregroundColor(LAColor.ink2)
                            if altar {
                                if ui.read(cm: v, r: .duongTrach).safe {
                                    Text("Đẹp cả thước 42,9").font(LAType.labelStrong).foregroundColor(acc)
                                } else {
                                    Text("Chỉ đẹp trên thước 38,8").font(LAType.label).foregroundColor(faint)
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper))
                        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(accLine, lineWidth: 1.5))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Dùng \(len(v))")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var commonBlock: some View {
        let dimName = tabIndex == 0 ? ["rộng", "cao"][doorDim] : tabIndex == 1 ? ["dài", "rộng", "cao"][solidDim] : ["ngang", "sâu", "cao"][dim]
        let common = ui.commonGood(slot: Int32(slot)).map { $0.doubleValue }
        let both = altar ? common.filter { ui.read(cm: $0, r: .duongTrach).safe } : []
        return VStack(alignment: .leading, spacing: 10) {
            Text("Cỡ đẹp hay dùng · \(dimName)").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            LBFlow(spacing: 8) {
                ForEach(common, id: \.self) { v in
                    let on = abs(v - cm) < 0.05
                    Button { typing = false; setCm(v) } label: {
                        Text(len(v)).font(LAType.secondaryStrong).foregroundColor(on ? acc : LAColor.ink)
                            .padding(.horizontal, 16).frame(minHeight: 48)
                            .background(Capsule().fill(on ? accContainer : Color.clear))
                            .overlay(Capsule().strokeBorder(on ? accLine : LAColor.control, lineWidth: 1.5))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? [.isSelected] : [])
                }
            }
            if !both.isEmpty {
                Text("Đẹp trên cả thước 42,9 cm: \(both.map { num($0) }.joined(separator: ", ")) \(mm ? "mm" : "cm").")
                    .font(LAType.label).foregroundColor(LAColor.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: bảng cung, cách đo

    private func toggleRow(_ title: String, open: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(LAType.secondaryStrong).foregroundColor(acc).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 15, weight: .semibold)).foregroundColor(acc)
            }
            .frame(minHeight: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(open ? "Đang mở" : "Đang đóng")
    }

    private var tableBlock: some View {
        let u = mm ? "mm" : "cm"
        return VStack(alignment: .leading, spacing: 8) {
            toggleRow("Bảng cung đỏ, \(lowerFirst(ruler.label))", open: table) { table.toggle() }
            if table {
                Text("Số đo từ \(len(60)) đến \(len(250)) rơi vào cung đỏ. Mỗi đầu đã chừa 5 mm cách mép cung. Mỗi cung lặp lại sau \(len(ruler.length)).")
                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                ForEach(Array(ui.goodRanges(r: ruler).enumerated()), id: \.offset) { _, row in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Circle().fill(Color(hex: 0xA8352A)).frame(width: 8, height: 8)
                            Text("\(row.cung.name) \(row.cung.han)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        }
                        Text(row.spans.map { "\(num($0.from))–\(num($0.to))" }.joined(separator: " · ") + " \(u)")
                            .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Cung \(row.cung.name): " + row.spans.map { "\(num($0.from)) đến \(num($0.to)) \(u)" }.joined(separator: "; "))
                }
            }
        }
    }

    private var howBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            toggleRow("Đo thế nào cho đúng?", open: how) { how.toggle() }
            if how {
                Group {
                    Text(tab.how).foregroundColor(LAColor.ink)
                    Text("Đo bằng thước thép, ghi cả phần lẻ (mm). Nên để số đo cách mép cung ít nhất 5 mm, vì thước của mỗi hãng có thể lệch đôi chút. Các số app gợi ý đều cách mép từ 1 cm.")
                        .foregroundColor(LAColor.ink2)
                    Text("\(ruler.label): \(ui.cungs(r: ruler).count) cung, cung đỏ là tốt, cung đen nên tránh. Dài hơn một thước thì tính vòng lại.")
                        .foregroundColor(LAColor.ink2)
                }
                .font(LAType.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private extension View {
    /// Thẻ bo 24, nền giấy, bóng nhẹ (cardShadow Android).
    func lbCard(_ scheme: ColorScheme) -> some View {
        background(RoundedRectangle(cornerRadius: 24).fill(LAColor.paper))
            .shadow(color: Color(hex: 0x5A4632).opacity(scheme == .dark ? 0 : 0.08), radius: 10, x: 0, y: 3)
    }
}

/// Nút − / +: bấm một lần đổi một bước; nhấn giữ thì đổi liên tục (sau 0,4 giây, mỗi 0,08 giây).
private struct LBStepButton: View {
    let text: String
    let label: String
    let ink: Color
    let line: Color
    let action: () -> Void
    @State private var pressing = false
    @State private var timer: Timer?
    @State private var delay: DispatchWorkItem?

    var body: some View {
        Text(text).font(LAType.greeting).foregroundColor(ink)
            .frame(width: 48, height: 48)
            .overlay(Circle().strokeBorder(line, lineWidth: 1.5))
            .background(Circle().fill(pressing ? line.opacity(0.15) : Color.clear))
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressing else { return }
                    pressing = true
                    action()
                    let w = DispatchWorkItem {
                        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in action() }
                    }
                    delay = w
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
                }
                .onEnded { _ in stop() })
            .onDisappear { stop() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }

    private func stop() {
        pressing = false
        delay?.cancel(); delay = nil
        timer?.invalidate(); timer = nil
    }
}

/// Ô số đo: chạm để gõ (bàn phím số), nhận dấu phẩy hoặc chấm.
private struct LBCmField: View {
    let cm: Double
    let mm: Bool
    var typing: FocusState<Bool>.Binding
    let onChange: (Double) -> Void
    @State private var text = ""

    private func shown() -> String { LoBanUi.shared.num(v: cm, mm: mm) }

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 0) {
            TextField("", text: $text)
                .font(LAType.dateField)
                .foregroundColor(LAColor.ink)
                .multilineTextAlignment(.trailing)
                .keyboardType(mm ? .numberPad : .decimalPad)
                .focused(typing)
                .fixedSize()
                .frame(minWidth: 64, alignment: .trailing)
                .accessibilityLabel(mm ? "Số đo, đơn vị mi-li-mét" : "Số đo, đơn vị xăng-ti-mét")
                .onChange(of: text) { v in
                    let clean = String(v.filter { $0.isNumber || (!mm && ($0 == "," || $0 == ".")) }.prefix(6))
                    if clean != v { text = clean; return }
                    guard typing.wrappedValue, let x = Double(clean.replacingOccurrences(of: ",", with: ".")) else { return }
                    let c = mm ? x / 10 : x
                    if c >= 0.5 && c <= 999 { onChange(c) }
                }
            Text(mm ? " mm" : " cm").font(LAType.bodyStrong).foregroundColor(LAColor.ink2)
        }
        .frame(minWidth: 120)
        .onAppear { text = shown() }
        .onChange(of: cm) { _ in if !typing.wrappedValue { text = shown() } }
        .onChange(of: mm) { _ in text = shown() }
        .onChange(of: typing.wrappedValue) { on in if !on { text = shown() } }
    }
}

/// Thước kéo được: vạch cm, cung đỏ son (tốt) / đen (xấu) có chữ Hán và tên, kim chỉ giữa.
private struct LBTape: View {
    let cm: Double
    let ruler: LoBan.Ruler
    let desc: String
    let onChange: (Double) -> Void
    @Environment(\.colorScheme) private var scheme
    @State private var start: Double?

    private func dim(_ hex: UInt32) -> Color {
        let k: CGFloat = scheme == .dark ? 0.82 : 1
        func ch(_ s: UInt32) -> CGFloat { CGFloat((hex >> s) & 0xFF) / 255 * k }
        return Color(red: ch(16), green: ch(8), blue: ch(0))
    }

    var body: some View {
        let ui = LoBanUi.shared
        let cungs = ui.cungs(r: ruler)
        let cw = ui.cungWidth(r: ruler)
        let subs = cungs.first?.subs.count ?? 1
        let ppc = ui.pxPerCm(r: ruler)
        let good = dim(0xA8352A), bad = dim(0x2A2620), tick = dim(0x6B6255), numInk = dim(0x3E453F)
        let needle = Color(hex: 0x1B6A3E)
        Canvas { ctx, size in
            let mid = size.width / 2
            let lo = cm - Double(mid) / ppc
            let hi = cm + Double(mid) / ppc
            // Vạch cm
            var t = Int(lo.rounded(.down))
            while Double(t) <= hi + 1 {
                let x = mid + CGFloat((Double(t) - cm) * ppc)
                let big = t % 5 == 0
                var p = Path(); p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: big ? 14 : 8))
                ctx.stroke(p, with: .color(tick), lineWidth: 1)
                if big && t >= 0 {
                    ctx.draw(Text("\(t)").font(.system(size: 12, weight: .bold)).foregroundColor(numInk), at: CGPoint(x: x, y: 15), anchor: .top)
                }
                t += 1
            }
            // Cung
            let top: CGFloat = 36, h: CGFloat = 76
            var k = Int((lo / cw).rounded(.down)) - 1
            while Double(k) * cw <= hi + cw {
                let n = cungs.count
                let cung = cungs[((k % n) + n) % n]
                let x0 = mid + CGFloat((Double(k) * cw - cm) * ppc)
                let w = CGFloat(cw * ppc)
                ctx.fill(Path(roundedRect: CGRect(x: x0 + 1, y: top, width: w - 2, height: h), cornerRadius: 6), with: .color(cung.good ? good : bad))
                let cx = x0 + w / 2
                let han = ctx.resolve(Text(cung.han).font(.system(size: cung.han.count == 1 ? 18 : 15, weight: .bold, design: .serif)).foregroundColor(.white))
                ctx.draw(han, at: CGPoint(x: cx, y: top + h / 2 + 2), anchor: .bottom)
                let name = ctx.resolve(Text(cung.name).font(.system(size: 12, weight: .bold)).foregroundColor(.white))
                if name.measure(in: CGSize(width: 400, height: 40)).width < w - 4 {
                    ctx.draw(name, at: CGPoint(x: cx, y: top + h / 2 + 4), anchor: .top)
                }
                for s in 1..<max(subs, 1) where subs > 1 {
                    let sx = x0 + w * CGFloat(s) / CGFloat(subs)
                    var p = Path(); p.move(to: CGPoint(x: sx, y: top + h - 8)); p.addLine(to: CGPoint(x: sx, y: top + h))
                    ctx.stroke(p, with: .color(.white.opacity(0.55)), lineWidth: 1)
                }
                k += 1
            }
            // Kim chỉ giữa: mũi tên trên và dưới; nét qua cung chỉ ở dải vạch cung nhỏ, không gạch qua chữ.
            var l1 = Path(); l1.move(to: CGPoint(x: mid, y: top + h - 10)); l1.addLine(to: CGPoint(x: mid, y: top + h))
            ctx.stroke(l1, with: .color(needle.opacity(0.7)), lineWidth: 1.5)
            var l2 = Path(); l2.move(to: CGPoint(x: mid, y: top + h)); l2.addLine(to: CGPoint(x: mid, y: 124))
            ctx.stroke(l2, with: .color(needle), lineWidth: 3)
            var a1 = Path()
            a1.move(to: CGPoint(x: mid, y: top + 6)); a1.addLine(to: CGPoint(x: mid - 7, y: top - 5)); a1.addLine(to: CGPoint(x: mid + 7, y: top - 5)); a1.closeSubpath()
            ctx.fill(a1, with: .color(needle))
            var a2 = Path()
            a2.move(to: CGPoint(x: mid, y: 122)); a2.addLine(to: CGPoint(x: mid - 8, y: 134)); a2.addLine(to: CGPoint(x: mid + 8, y: 134)); a2.closeSubpath()
            ctx.fill(a2, with: .color(needle))
        }
        .frame(height: 150)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [dim(0xF1E4C4), dim(0xF6ECD6)], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(LAColor.dyn(0xDABA7F, 0x7D6838), lineWidth: 1.5))
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 2)
            .onChanged { g in
                let s = start ?? cm
                if start == nil { start = cm }
                let v = min(999, max(0.5, s - Double(g.translation.width) / ppc))
                onChange((v * 10).rounded() / 10)
            }
            .onEnded { _ in start = nil })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(desc)
        .accessibilityAdjustableAction { dir in
            switch dir {
            case .increment: onChange(min(999, cm + 0.5))
            case .decrement: onChange(max(0.5, cm - 0.5))
            @unknown default: break
            }
        }
    }
}

/// Con dấu: đỏ son "Cung đỏ" (tốt) / mực "Cung đen" (nên tránh); khung đôi, nghiêng nhẹ như dấu đóng tay.
private struct LBStamp: View {
    let good: Bool
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let col = Color(hex: good ? 0xA8352A : 0x2A2620)
        ZStack {
            if scheme == .dark { RoundedRectangle(cornerRadius: 16).fill(Color(hex: 0xEDE3CF)) }
            ZStack {
                RoundedRectangle(cornerRadius: 12).strokeBorder(col, lineWidth: 2)
                RoundedRectangle(cornerRadius: 9).strokeBorder(col.opacity(0.6), lineWidth: 1).padding(4)
                VStack(spacing: 0) {
                    Text("Cung").font(LAType.bodyStrong)
                    Text(good ? "đỏ" : "đen").font(LAType.bodyStrong)
                }
                .foregroundColor(col)
                .minimumScaleFactor(0.6).lineLimit(1)
            }
            .frame(width: 72, height: 72)
            .rotationEffect(.degrees(-6))
        }
        .frame(width: 80, height: 80)
        .accessibilityHidden(true)
    }
}

/// Dàn chip xuống dòng (FlowRow).
private struct LBFlow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0 && x + sz.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            x += sz.width + spacing; rowH = max(rowH, sz.height); maxX = max(maxX, x - spacing)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + sz.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing; rowH = max(rowH, sz.height)
        }
    }
}
