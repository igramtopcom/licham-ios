import SwiftUI
import LichAmCore

/// Thân bảng chọn ngày (DatePickerSheet Android): "Dương lịch" là lưới tháng có ngày âm (có việc thì chấm xanh / đỏ theo việc),
/// "Âm lịch" là nhập ngày, tháng, năm âm bằng nút −/+ kèm tháng nhuận. Đang chọn âm lịch thì cả bảng tông nâu đồng.
struct DayPickBody: View {
    @Binding var sel: Int32
    var purposeCode: String? = nil
    var markYear: Int? = nil
    @State private var lunarMode = false
    @State private var ym = 0
    @State private var marks: [Int32: Int] = [:]
    // Nhập âm
    @State private var ld = 1
    @State private var lm = 1
    @State private var ly = 2026
    @State private var leap = false
    @State private var quick: String?
    @Environment(\.dynamicTypeSize) private var dts

    private static let heads = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
    private var ui: DayPickUi { DayPickUi.shared }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DetailSegmented(options: ["Dương lịch", "Âm lịch"], selected: Binding(get: { lunarMode ? 1 : 0 }, set: { v in
                lunarMode = v == 1
                if lunarMode { loadLunar() } else { loadMonth() }
            }))
            if lunarMode { lunarInput } else { solarGrid }
        }
        .environment(\.tone, lunarMode ? .lunarPick : .normal)
        .tint(lunarMode ? LAColor.lunar : LAColor.acc)
        .onAppear { loadMonth(); loadLunar() }
        .sheet(item: Binding(get: { quick.map { QuickPick(id: $0) } }, set: { quick = $0?.id })) { q in quickSheet(q.id) }
    }

    // MARK: Dương lịch

    private var year: Int { Int(floor(Double(ym) / 12)) }
    private var month: Int { ((ym % 12) + 12) % 12 + 1 }

    private func loadMonth() {
        let s = LunarCalendar.shared.jdToDate(jd: sel)
        ym = Int(s.year) * 12 + Int(s.month) - 1
    }

    private var solarGrid: some View {
        let start = ui.gridStart(year: Int32(year), month: Int32(month))
        let acc = lunarMode ? LAColor.lunar : LAColor.acc
        return VStack(spacing: 6) {
            HStack {
                navButton("chevron.left", "Tháng trước") { ym -= 1 }
                VStack(spacing: 0) {
                    Text(ui.monthTitle(year: Int32(year), month: Int32(month))).font(LAType.emphasis).foregroundColor(LAColor.ink)
                    Text(ui.monthLunar(year: Int32(year), month: Int32(month))).font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .frame(maxWidth: .infinity)
                navButton("chevron.right", "Tháng sau") { ym += 1 }
            }
            HStack(spacing: 0) {
                ForEach(Self.heads, id: \.self) { t in
                    Text(t).font(LAType.label).foregroundColor(t == "CN" ? LAColor.red : LAColor.ink3).frame(maxWidth: .infinity)
                }
            }
            ForEach(0..<6, id: \.self) { w in
                HStack(spacing: 2) {
                    ForEach(0..<7, id: \.self) { i in
                        let day = start + Int32(w * 7 + i)
                        let s = LunarCalendar.shared.jdToDate(jd: day)
                        let on = day == sel
                        let inMonth = Int(s.month) == month
                        Button { sel = day } label: {
                            VStack(spacing: 0) {
                                Text("\(s.day)").font(LAType.bodyStrong).foregroundColor(on ? .white : i == 6 ? LAColor.red : LAColor.ink)
                                Text(ui.lunarCell(jd: day)).font(LAType.meta).foregroundColor(on ? .white : LAColor.ink3)
                                if purposeCode != nil {
                                    let m = marks[day] ?? 0
                                    Circle().fill(m == 0 ? Color.clear : on ? Color.white : m > 0 ? acc : LAColor.red)
                                        .frame(width: 6, height: 6).padding(.top, 2)
                                }
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 12).fill(on ? (lunarMode ? LAColor.lunar : LAColor.accFill) : Color.clear))
                            .opacity(inMonth || on ? 1 : 0.35)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(s.day) tháng \(s.month), âm \(ui.lunarCell(jd: day))")
                        .accessibilityAddTraits(on ? [.isSelected] : [])
                    }
                }
            }
            if let code = purposeCode {
                Text(ui.marksNote(purposeCode: code, year: markYear.map { KotlinInt(int: Int32($0)) }))
                    .font(LAType.label).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .task(id: "\(ym)|\(purposeCode ?? "")|\(markYear ?? 0)") { await loadMarks(start: start) }
    }

    private func loadMarks(start: Int32) async {
        guard let code = purposeCode else { marks = [:]; return }
        let y = markYear
        let today = AppZone.todayJd()
        let list = await Task.detached(priority: .userInitiated) {
            DayPickUi.shared.marks(purposeCode: code, year: y.map { KotlinInt(int: Int32($0)) }, from: start, count: 42, today: today)
        }.value
        var m: [Int32: Int] = [:]
        for (i, v) in list.enumerated() { m[start + Int32(i)] = Int(truncating: v) }
        marks = m
    }

    private func navButton(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(lunarMode ? LAColor.lunar : LAColor.acc)
                .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper2))
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }

    // MARK: Âm lịch

    private func loadLunar() {
        let l = LunarCalendar.shared.jdToLunar(dayNumber: sel, timeZone: 7.0)
        ld = Int(l.day); lm = Int(l.month); ly = Int(l.year); leap = l.isLeap
    }

    private func applyLunar() {
        if let j = ui.lunarJd(year: Int32(ly), month: Int32(lm), day: Int32(ld), leap: leap) { sel = Int32(truncating: j) }
    }

    private var lunarInput: some View {
        let canLeap = Int(ui.leapMonth(year: Int32(ly))) == lm
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                stepper("Ngày", "\(ld)", { ld = ld <= 1 ? 30 : ld - 1 }, { ld = ld >= 30 ? 1 : ld + 1 }) { quick = "day" }
                stepper("Tháng", lm == 12 ? "Chạp" : lm == 1 ? "Giêng" : "\(lm)", { lm = lm <= 1 ? 12 : lm - 1; leap = false }, { lm = lm >= 12 ? 1 : lm + 1; leap = false }) { quick = "month" }
            }
            stepper("Năm", String(ui.yearLabel(year: Int32(ly))), { ly -= 1 }, { ly += 1 }) { quick = "year" }
            Text("Chạm vào số để chọn nhanh").font(LAType.label).foregroundColor(LAColor.ink3)
            if canLeap {
                Button { leap.toggle(); applyLunar() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: leap ? "checkmark.square.fill" : "square").font(.system(size: 20)).foregroundColor(leap ? LAColor.lunar : LAColor.control)
                        Text("Tháng \(lm) nhuận").font(LAType.secondary).foregroundColor(LAColor.ink)
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(leap ? [.isSelected] : [])
            }
            let ok = ui.lunarJd(year: Int32(ly), month: Int32(lm), day: Int32(ld), leap: leap) != nil
            Text(ui.lunarLine(year: Int32(ly), month: Int32(lm), day: Int32(ld), leap: leap)).font(LAType.secondary).foregroundColor(ok ? LAColor.ink2 : LAColor.red)
        }
        .onChange(of: ld) { _ in applyLunar() }
        .onChange(of: lm) { _ in applyLunar() }
        .onChange(of: ly) { _ in applyLunar() }
    }

    private func stepper(_ label: String, _ value: String, _ minus: @escaping () -> Void, _ plus: @escaping () -> Void, _ tap: @escaping () -> Void) -> some View {
        VStack(spacing: 4) {
            Text(label).font(LAType.label).foregroundColor(LAColor.ink3)
            HStack(spacing: 4) {
                stepButton("minus", "Giảm \(label.lowercased())", minus)
                Button(action: tap) {
                    Text(value).font(LAType.title).foregroundColor(LAColor.ink).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(label) \(value), chạm để chọn nhanh")
                stepButton("plus", "Tăng \(label.lowercased())", plus)
            }
        }
        .padding(8).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
    }

    private func stepButton(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundColor(LAColor.lunar)
                .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }

    @ViewBuilder private func quickSheet(_ k: String) -> some View {
        NavigationStack {
            ScrollView {
                if k == "year" {
                    let base = ly - 60
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                        ForEach(base...(ly + 30), id: \.self) { y in
                            quickCell(String(y), on: y == ly) { ly = y; quick = nil }
                        }
                    }
                    .padding(16)
                } else if k == "month" {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                        ForEach(1...12, id: \.self) { m in
                            quickCell(m == 1 ? "Giêng" : m == 12 ? "Chạp" : "\(m)", on: m == lm) { lm = m; leap = false; quick = nil }
                        }
                    }
                    .padding(16)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                        ForEach(1...30, id: \.self) { d in
                            quickCell("\(d)", on: d == ld) { ld = d; quick = nil }
                        }
                    }
                    .padding(16)
                }
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle(k == "year" ? "Chọn năm âm" : k == "month" ? "Chọn tháng âm" : "Chọn ngày âm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { quick = nil } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func quickCell(_ t: String, on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(t).font(LAType.bodyStrong).foregroundColor(on ? .white : LAColor.ink)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 12).fill(on ? LAColor.lunar : LAColor.paper2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

private struct QuickPick: Identifiable { let id: String }

extension Tone {
    /// Tông nâu đồng khi chọn theo âm lịch (quy ước: xanh là dương lịch, nâu đồng là âm lịch).
    static let lunarPick = Tone(acc: LAColor.lunar, accFill: LAColor.lunar, accContainer: LAColor.dyn(0xF3E6CF, 0x3A3022), solar: LAColor.lunar,
                                bind: LAColor.lunar, thread: nil)
}
