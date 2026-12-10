import SwiftUI
import LichAmCore

/// Lịch tháng mở từ dải tuần (MonthView, CalendarStrip.kt Android): tiêu đề chạm để chọn tháng, dòng tháng âm, 6 hàng tuần,
/// chú thích chấm, dải tóm tắt ngày đang chọn kèm nút "Xem tờ lịch". Chạm ngày chỉ chọn, không thu lưới.
struct MonthGridView: View {
    let year: Int32
    let month: Int32
    let selected: Int32
    let today: Int32
    let onSelect: (Int32) -> Void
    let onMonth: (Int32, Int32) -> Void
    let onClose: () -> Void
    var birthYear: Int? = nil
    /// "Xem danh sách" của hàng Tô ngày tốt: mở Xem ngày cho việc đó (tháng và ngày đã tô gửi qua PickFromMonth).
    var onPick: ((String) -> Void)? = nil
    @Environment(\.tone) private var tone
    @State private var picker = false
    @State private var legendInfo = false
    @AppStorage("month.highlight") private var highlight = ""

    var body: some View {
        let page = MonthPages.shared.of(year: year, month: month)
        let sel = LunarCalendar.shared.jdToDate(jd: selected)
        let selInMonth = sel.year == year && sel.month == month
        let H = MonthHighlight.shared
        let hl = H.PURPOSES.first { $0[1] == highlight }
        let marks = hl.map { MonthMarksCache.of(year: year, month: month, code: $0[1], birthYear: Int32(birthYear ?? 0), today: today) }
        let markLunar = hl.map { H.isWorship(code: $0[1]) } ?? false
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                navButton("chevron.left", "Tháng trước") { shift(-1) }
                Button { picker = true } label: {
                    VStack(spacing: 2) {
                        HStack(spacing: 4) {
                            Text(page.title).font(LAType.emphasis).foregroundColor(LAColor.ink)
                            Image(systemName: "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundColor(tone.acc)
                        }
                        Text(page.subtitle).font(LAType.meta).foregroundColor(LAColor.ink3).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Chọn tháng, năm")
                navButton("chevron.right", "Tháng sau") { shift(1) }
            }
            DowRow(selectedCol: selInMonth ? Int(selected - WeekCells.shared.weekStart(jd: selected)) : -1)
            VStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { w in
                    HStack(spacing: 4) {
                        ForEach(w * 7..<w * 7 + 7, id: \.self) { i in
                            let mc = page.cells[i]
                            DayCell(cell: mc.cell, selected: mc.cell.jd == selected, today: mc.cell.jd == today, inMonth: mc.inMonth,
                                    marked: mc.inMonth && marks.map { H.has(m: $0, jd: mc.cell.jd) } == true, markLunar: markLunar) {
                                onSelect(mc.cell.jd)
                            }
                        }
                    }
                    // Vạch liền mảnh giữa các hàng tuần, không kẻ trên hàng toàn ngày ngoài tháng.
                    .overlay(alignment: .top) {
                        if page.ruleAbove[w].boolValue {
                            Rectangle().fill(LAColor.gridRule).frame(height: 1).padding(.horizontal, 6).offset(y: -4)
                        }
                    }
                }
            }
            .gesture(DragGesture(minimumDistance: 30).onEnded { v in
                if v.translation.width < -60 { shift(1) } else if v.translation.width > 60 { shift(-1) }
            })
            .accessibilityElement(children: .contain)
            .accessibilityAction(named: "Tháng trước") { shift(-1) }
            .accessibilityAction(named: "Tháng sau") { shift(1) }
            legend
            if selInMonth {
                SummaryStrip(summary: MonthPages.shared.summary(jd: selected), onClose: onClose,
                             line: H.summaryLine(jd: selected, birthYear: Int32(birthYear ?? 0),
                                                 markLabel: marks.map { H.has(m: $0, jd: selected) } == true ? hl?[0] : nil))
            }
            highlightBar(hl: hl, marks: marks)
        }
        .sheet(isPresented: $picker) {
            MonthYearSheet(year0: year, month0: month, today: today,
                           onMonth: { y, m in picker = false; onMonth(y, m) },
                           onTet: { jd in
                               picker = false
                               let s = LunarCalendar.shared.jdToDate(jd: jd)
                               onMonth(s.year, s.month)
                               onSelect(jd)
                           })
        }
        .alert("Chấm trên lịch tháng", isPresented: $legendInfo) {
            Button("Đã hiểu", role: .cancel) {}
        } message: {
            Text("""
            Chấm vàng: ngày Hoàng đạo (Thanh Long, Minh Đường, Kim Đường, Ngọc Đường). Việc lớn hay chọn ngày này.

            Vòng rỗng: ngày Hắc đạo (Chu Tước, Bạch Hổ, Huyền Vũ, Câu Trận). Việc lớn nên xem kỹ hơn.

            Không chấm: ngày thường (Kim Quỹ, Tư Mệnh, Thiên Hình, Thiên Lao). Sách cổ xếp Kim Quỹ, Tư Mệnh vào hoàng đạo, Thiên Hình, Thiên Lao vào hắc đạo; lịch phổ thông không tính, tùy nhà.

            Tra theo tháng âm như lịch phổ thông. Sách tính theo tiết khí có thể khác vài ngày đầu tháng, tùy nhà.

            Đi chợ, cúng hằng ngày, việc nhà không cần xem chấm.
            """)
        }
    }

    /// Hàng "Tô ngày tốt": ba việc, chạm để tô (chạm lại để bỏ), kèm một dòng kết quả và lối sang Xem ngày.
    @ViewBuilder private func highlightBar(hl: [String]?, marks: MonthMarks?) -> some View {
        let H = MonthHighlight.shared
        VStack(alignment: .leading, spacing: 6) {
            FlowLayout(hSpacing: 8, vSpacing: 6) {
                Text("Tô ngày tốt:").font(LAType.secondary).foregroundColor(LAColor.ink2).frame(minHeight: 44)
                ForEach(H.PURPOSES, id: \.self) { p in
                    let on = p[1] == highlight
                    let lunar = H.isWorship(code: p[1])
                    let acc = lunar ? LAColor.lunar : tone.acc
                    Button { highlight = on ? "" : p[1] } label: {
                        Text(p[0]).font(LAType.secondaryStrong).foregroundColor(acc)
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(Capsule().fill(on ? (lunar ? LAColor.gold.opacity(0.2) : tone.accContainer) : LAColor.paper))
                            .overlay(Capsule().strokeBorder(on ? acc : (lunar ? LAColor.lunar.opacity(0.6) : LAColor.accLine), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(on ? "Đang tô" : "Chưa tô")
                }
            }
            if let hl, let marks {
                HStack(spacing: 4) {
                    Text(H.message(m: marks, label: hl[0], code: hl[1], birthYear: Int32(birthYear ?? 0)))
                        .font(LAType.label).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                    if let onPick {
                        Button {
                            PickFromMonth.pending = PickFromMonth.Request(code: hl[1], year: year, month: month, days: H.sortedDays(m: marks).map { $0.int32Value },
                                                                          label: hl[0], birthYear: Int32(birthYear ?? 0))
                            onPick(hl[1])
                        } label: {
                            Text("Xem danh sách").font(LAType.secondaryStrong).foregroundColor(tone.acc).lineLimit(1).padding(.horizontal, 8).frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    private func shift(_ by: Int32) {
        let ym = year * 12 + (month - 1) + by
        onMonth(Int32(floor(Double(ym) / 12)), ((ym % 12) + 12) % 12 + 1)
    }

    private func navButton(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundColor(tone.acc)
                .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper2))
        }
        .accessibilityLabel(label)
    }

    private var legend: some View {
        FlowLayout(hSpacing: 14, vSpacing: 6) { legendItems }
            .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var legendItems: some View {
        LegendItem(label: "Hoàng đạo") {
            Circle().fill(LAColor.gold).overlay(Circle().strokeBorder(LAColor.goldEdge, lineWidth: 1.4)).frame(width: 8, height: 8)
        }
        LegendItem(label: "Hắc đạo") { Circle().strokeBorder(LAColor.hac, lineWidth: 1.5).frame(width: 8, height: 8) }
        LegendItem(label: "Không chấm: ngày thường") { Color.clear.frame(width: 0, height: 8) }
        LegendItem(label: "Lễ, sự kiện") { Capsule().fill(LAColor.son).frame(width: 14, height: 3) }
        Button { legendInfo = true } label: {
            Image(systemName: "info.circle").foregroundColor(LAColor.ink3).frame(width: 44, height: 32)
        }
        .accessibilityLabel("Giải thích các chấm")
    }
}

struct LegendItem<Mark: View>: View {
    let label: String
    @ViewBuilder let mark: () -> Mark
    var body: some View {
        HStack(spacing: 6) {
            mark()
            Text(label).font(LAType.meta).foregroundColor(LAColor.ink3)
        }
    }
}

/// Hàng thứ (T2 … CN): Chủ nhật đỏ, cột ngày đang chọn tô màu nhấn.
struct DowRow: View {
    let selectedCol: Int
    @Environment(\.tone) private var tone
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(["T2", "T3", "T4", "T5", "T6", "T7", "CN"].enumerated()), id: \.offset) { i, d in
                Text(d).font(i == selectedCol ? LAType.metaStrong : LAType.meta)
                    .foregroundColor(i == selectedCol ? tone.acc : (d == "CN" ? LAColor.red : LAColor.ink3))
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Dải tóm tắt ngày đang chọn dưới lưới tháng; "Xem tờ lịch" thu lưới về tờ lịch ngày đó.
struct SummaryStrip: View {
    let summary: DaySummaryText
    let onClose: () -> Void
    /// Dòng đủ (mức chung, theo tuổi, lễ, ngày tô); nil thì dòng chung của lõi.
    var line: String? = nil
    @Environment(\.tone) private var tone
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let info = VStack(alignment: .leading, spacing: 1) {
            Text("\(summary.title) · \(summary.lunar)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            Text(line ?? summary.line).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        let button = Button(action: onClose) {
            Text("Xem tờ lịch").font(LAType.secondaryStrong).foregroundColor(tone.acc)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .overlay(Capsule().strokeBorder(tone.acc.opacity(0.6), lineWidth: 1))
        }
        Group {
            if dts >= .xxxLarge {
                VStack(alignment: .leading, spacing: 6) { info; button }
            } else {
                HStack(spacing: 8) { info.frame(maxWidth: .infinity, alignment: .leading); button }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
    }
}

/// Bảng chọn tháng (MonthYearSheet Android): "Tháng này", "Tết năm nay", đổi năm, 12 tháng.
struct MonthYearSheet: View {
    let year0: Int32
    let month0: Int32
    let today: Int32
    let onMonth: (Int32, Int32) -> Void
    let onTet: (Int32) -> Void
    @State private var year: Int32
    @Environment(\.tone) private var tone
    @Environment(\.dynamicTypeSize) private var dts

    init(year0: Int32, month0: Int32, today: Int32, onMonth: @escaping (Int32, Int32) -> Void, onTet: @escaping (Int32) -> Void) {
        self.year0 = year0
        self.month0 = month0
        self.today = today
        self.onMonth = onMonth
        self.onTet = onTet
        _year = State(initialValue: year0)
    }

    var body: some View {
        let t = LunarCalendar.shared.jdToDate(jd: today)
        let tet = MonthText.shared.tetNear(todayJd: today)
        let ts = LunarCalendar.shared.jdToDate(jd: tet)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Chọn tháng").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { quick(t, tet, ts) }
                    VStack(alignment: .leading, spacing: 8) { quick(t, tet, ts) }
                }
                HStack {
                    yearButton("chevron.left", "Năm trước") { year -= 1 }
                    Text("Năm \(String(year))").font(LAType.emphasis).foregroundColor(LAColor.ink).frame(maxWidth: .infinity)
                    yearButton("chevron.right", "Năm sau") { year += 1 }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: dts >= .xxxLarge ? 3 : 4), spacing: 8) {
                    ForEach(1...12, id: \.self) { m in
                        let on = year == year0 && Int32(m) == month0
                        let now = year == t.year && Int32(m) == t.month
                        Button { onMonth(year, Int32(m)) } label: {
                            Text("Tháng \(m)").font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(RoundedRectangle(cornerRadius: 12).fill(on ? tone.accFill : LAColor.paper2))
                                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(now && !on ? tone.acc : .clear, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? AccessibilityTraits.isSelected : AccessibilityTraits())
                    }
                }
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private func quick(_ t: SolarDate, _ tet: Int32, _ ts: SolarDate) -> some View {
        pill("Tháng này") { onMonth(t.year, t.month) }
        pill("Tết năm nay · \(ts.day)/\(ts.month)/\(ts.year)") { onTet(tet) }
    }

    private func pill(_ text: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(LAType.secondaryStrong).foregroundColor(tone.acc)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .overlay(Capsule().strokeBorder(tone.acc.opacity(0.6), lineWidth: 1))
        }
    }

    private func yearButton(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundColor(tone.acc)
                .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper2))
        }
        .accessibilityLabel(label)
    }
}

/// Tay nắm mở, thu lịch tháng (Handle Android); thu gọn thì hai bên ghi chú Hoàng đạo, Hắc đạo.
struct GridHandle: View {
    let open: Bool
    let toggle: () -> Void
    var body: some View {
        Button(action: toggle) {
            ZStack {
                if !open {
                    HStack {
                        LegendItem(label: "Hoàng đạo") {
                            Circle().fill(LAColor.gold).overlay(Circle().strokeBorder(LAColor.goldEdge, lineWidth: 1.4)).frame(width: 7, height: 7)
                        }
                        Spacer()
                        LegendItem(label: "Hắc đạo") { Circle().strokeBorder(LAColor.hac, lineWidth: 1.5).frame(width: 7, height: 7) }
                    }
                    .padding(.horizontal, 6)
                    .accessibilityHidden(true)
                }
                Image(systemName: open ? "chevron.up" : "chevron.down")
                    .font(.system(size: 12, weight: .semibold)).foregroundColor(LAColor.ink3)
                    .frame(width: 40, height: 20)
                    .background(RoundedRectangle(cornerRadius: 10).fill(LAColor.paper2))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(LAColor.line, lineWidth: 1))
            }
            .frame(maxWidth: .infinity, minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(open ? "Thu gọn lịch tháng" : "Mở lịch tháng")
    }
}

/// Xếp các mục thành hàng, hết chỗ thì xuống dòng, mỗi hàng căn giữa (như FlowRow của Compose).
struct FlowLayout: Layout {
    var hSpacing: CGFloat = 8
    var vSpacing: CGFloat = 6
    /// Căn giữa mỗi hàng (chú thích, chip tờ lịch); false thì căn trái (danh sách giờ, người nhận).
    var center = true

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(width: proposal.width ?? .infinity, subviews: subviews)
        let w = rows.map(\.width).max() ?? 0
        let h = rows.map(\.height).reduce(0, +) + vSpacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: proposal.width ?? w, height: h)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(width: bounds.width, subviews: subviews) {
            var x = bounds.minX + (center ? (bounds.width - row.width) / 2 : 0)
            for i in row.items {
                let size = subviews[i].sizeThatFits(.unspecified)
                subviews[i].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: ProposedViewSize(size))
                x += size.width + hSpacing
            }
            y += row.height + vSpacing
        }
    }

    private struct Row { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func rows(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var cur = Row()
        for (i, v) in subviews.enumerated() {
            let size = v.sizeThatFits(.unspecified)
            let add = cur.items.isEmpty ? size.width : cur.width + hSpacing + size.width
            if !cur.items.isEmpty && add > width {
                rows.append(cur)
                cur = Row()
            }
            cur.width = cur.items.isEmpty ? size.width : cur.width + hSpacing + size.width
            cur.height = max(cur.height, size.height)
            cur.items.append(i)
        }
        if !cur.items.isEmpty { rows.append(cur) }
        return rows
    }
}

/// Ngày tô của mỗi tháng tính một lần (chấm cả tháng bằng bộ chấm của Xem ngày).
enum MonthMarksCache {
    private static var cache: [String: MonthMarks] = [:]
    static func of(year: Int32, month: Int32, code: String, birthYear: Int32, today: Int32) -> MonthMarks {
        let k = "\(year)-\(month)-\(code)-\(birthYear)-\(today)"
        if let m = cache[k] { return m }
        let m = MonthHighlight.shared.marks(year: year, month: month, code: code, birthYear: birthYear, today: today)
        if cache.count > 40 { cache.removeAll() }
        cache[k] = m
        return m
    }
}

/// Lời gửi một lần từ "Tô ngày tốt" của lịch tháng sang màn Xem ngày của đúng việc đó (PickFromMonth Android).
enum PickFromMonth {
    struct Request { let code: String; let year: Int32; let month: Int32; let days: [Int32]; let label: String; let birthYear: Int32 }
    static var pending: Request?
    /// Lấy lời gửi cho việc [code] (rồi xóa); nil khi màn không mở từ lịch tháng.
    static func take(_ code: String) -> Request? {
        guard let r = pending, r.code == code else { return nil }
        pending = nil
        return r
    }
}
