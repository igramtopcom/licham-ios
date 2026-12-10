import SwiftUI
import LichAmCore

/// Đổi ngày âm dương (ConvertScreen Android, convert v2): thẻ "Từ" (nhập) và "Sang" (kết quả) chồng dọc, nút đổi chiều giữ
/// nguyên ngày đang xem. Ô Ngày, Tháng, Năm bấm là chọn (lưới ngày, lưới tháng âm có tháng nhuận, gõ năm có xem trước).
/// Đổi từ âm thì liệt kê ngày ấy các năm tới (giỗ, sinh nhật âm) và gửi cả danh sách. Quy ước màu: dương xanh, âm nâu đồng.
struct ConvertView: View {
    private let today = AppZone.todayJd()
    @State private var jd: Int32 = AppZone.todayJd()
    @State private var lunarFrom = UserDefaults.standard.bool(forKey: "convert.lunarFrom")
    @State private var note = ""
    @State private var picking: Pick?
    @State private var moreYears = false
    @State private var recent: [String] = UserDefaults.standard.stringArray(forKey: "convert.recent") ?? []
    @State private var adding: AddRequest?
    @ObservedObject private var events = EventStore.shared
    @Environment(\.dynamicTypeSize) private var dts

    enum Pick: String, Identifiable { case day, month, year; var id: String { rawValue } }

    private var dc: DateConvert { DateConvert.shared }

    var body: some View {
        let rows = lunarFrom ? dc.upcoming(jd: jd, today: today, count: moreYears ? 10 : 3) : []
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                savedStrip
                fromCard
                swapButton.frame(maxWidth: .infinity).padding(.vertical, -26).zIndex(1)
                resultCard
                if lunarFrom && !rows.isEmpty { yearsCard(rows) }
                recentStrip
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle("Đổi ngày âm dương")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LAColor.bg, for: .navigationBar)
        .toolbar {
            ShareLink(item: dc.shareText(jd: jd, lunarFrom: lunarFrom, rows: rows) + "\n\nTừ app Lịch Âm") {
                Image(systemName: "square.and.arrow.up")
            }
            .accessibilityLabel("Chia sẻ ngày đã đổi")
        }
        .tint(lunarFrom ? LAColor.lunar : LAColor.acc)
        .sheet(item: $picking) { p in
            switch p {
            case .day: DayGrid(jd: jd, lunarFrom: lunarFrom) { set(dc.withDay(jd: jd, lunarFrom: lunarFrom, day: Int32($0))) }
            case .month: MonthGrid(jd: jd, lunarFrom: lunarFrom) { m, leap in set(dc.withMonth(jd: jd, lunarFrom: lunarFrom, month: Int32(m), leap: leap)) }
            case .year: YearInput(jd: jd, lunarFrom: lunarFrom) { set(dc.withYear(jd: jd, lunarFrom: lunarFrom, year: Int32($0))) }
            }
        }
        .sheet(item: $adding) { a in
            EventEditSheet(initial: nil, preset: a.type, presetJd: jd) { events.save($0) }
        }
        .onDisappear {
            UserDefaults.standard.set(lunarFrom, forKey: "convert.lunarFrom")
            if jd != today {
                let item = (lunarFrom ? "l:" : "s:") + String(jd)
                let list = ([item] + recent.filter { $0.dropFirst(2) != item.dropFirst(2) }).prefix(3)
                UserDefaults.standard.set(Array(list), forKey: "convert.recent")
            }
        }
    }

    private var ink: Color { lunarFrom ? LAColor.lunar : LAColor.acc }
    private var resultInk: Color { lunarFrom ? LAColor.acc : LAColor.lunar }

    private func set(_ p: DateConvert.Picked) {
        jd = p.jd
        note = p.note ?? ""
        picking = nil
    }

    // MARK: ngày đã lưu

    @ViewBuilder private var savedStrip: some View {
        let saved = dc.savedDays(events: events.events, today: today, max: 8)
        if !saved.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Ngày đã lưu").font(LAType.secondaryStrong).foregroundColor(LAColor.ink3).padding(.horizontal, 4)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(saved.enumerated()), id: \.offset) { _, sd in
                            let on = lunarFrom && jd == sd.jd
                            Button { lunarFrom = true; jd = sd.jd; note = "" } label: {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(sd.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).lineLimit(1)
                                    Text(sd.dayText).font(LAType.label).foregroundColor(LAColor.ink3).lineLimit(1)
                                }
                                .frame(maxWidth: 220, minHeight: 44, alignment: .leading)
                                .padding(.horizontal, 14).padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(on ? LAColor.lunar : .clear, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
    }

    // MARK: thẻ Từ

    private var fromCard: some View {
        let s = LunarCalendar.shared.jdToDate(jd: jd)
        let l = EventText.shared.lunarOf(jd: jd)
        let wd = HomeTextKt.WEEKDAY_NAMES[Int(HomeTextKt.weekdayIndex(jd: jd))]
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(lunarFrom ? "Từ âm lịch" : "Từ dương lịch").font(LAType.bodyStrong).foregroundColor(ink)
                Spacer()
                if jd != today {
                    Button("Về hôm nay") { jd = today; note = "" }.font(LAType.secondaryStrong).foregroundColor(ink).frame(minHeight: 44)
                }
            }
            .frame(minHeight: 32)
            if dts >= .xxxLarge {
                VStack(spacing: 8) { fields(s, l) }
            } else {
                HStack(alignment: .top, spacing: 8) { fields(s, l) }
            }
            if !note.isEmpty { Text(note).font(LAType.label).foregroundColor(LAColor.ink2) }
            HStack {
                navButton("Ngày trước", "chevron.left") { jd -= 1; note = "" }
                Spacer()
                Text(wd).font(LAType.secondary).foregroundColor(LAColor.ink2)
                Spacer()
                navButton("Ngày sau", "chevron.right", trailing: true) { jd += 1; note = "" }
            }
        }
        .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 26)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(lunarFrom ? LAColor.gold.opacity(0.14) : LAColor.paper))
        .shadow(color: .black.opacity(lunarFrom ? 0 : 0.05), radius: 6, y: 2)
    }

    @ViewBuilder private func fields(_ s: SolarDate, _ l: LunarDate) -> some View {
        field("Ngày", "\(lunarFrom ? l.day : s.day)", nil, .day)
        if lunarFrom {
            field("Tháng", "\(l.month)", "tháng " + HomeTextKt.lunarMonthName(m: l.month) + (l.isLeap ? " nhuận" : ""), .month)
            field("Năm", "\(l.year)", CanChiCalculator.shared.year(lunarYear: l.year).label, .year)
        } else {
            field("Tháng", "\(s.month)", nil, .month)
            field("Năm", "\(s.year)", nil, .year)
        }
    }

    private func field(_ label: String, _ value: String, _ sub: String?, _ p: Pick) -> some View {
        Button { picking = p } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(LAType.label).foregroundColor(LAColor.ink3)
                Text(value).font(LAType.dateField).foregroundColor(ink).monospacedDigit()
                if let sub { Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
            }
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(lunarFrom ? LAColor.paper : LAColor.accContainer.opacity(0.55)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label) \(value)\(sub.map { ", \($0)" } ?? "")")
        .accessibilityHint("Bấm để chọn")
    }

    private func navButton(_ title: String, _ icon: String, trailing: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if !trailing { Image(systemName: icon).font(.system(size: 12, weight: .bold)) }
                Text(title).font(LAType.secondaryStrong)
                if trailing { Image(systemName: icon).font(.system(size: 12, weight: .bold)) }
            }
            .foregroundColor(ink).frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    private var swapButton: some View {
        Button { withAnimation(.easeInOut(duration: 0.2)) { lunarFrom.toggle(); note = "" } } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.arrow.down").font(.system(size: 14, weight: .bold))
                Text("Đổi chiều").font(LAType.secondaryStrong)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 18).frame(minHeight: 44)
            .background(Capsule().fill(lunarFrom ? LeInk.button : LAColor.accFill))
            .overlay(Capsule().stroke(LAColor.bg, lineWidth: 3))
        }
        .buttonStyle(.plain)
        .accessibilityHint(lunarFrom ? "Nhập theo dương lịch" : "Nhập theo âm lịch")
    }

    // MARK: thẻ Sang

    private var resultCard: some View {
        let r = dc.result(jd: jd, today: today, lunarFrom: lunarFrom)
        return VStack(alignment: .leading, spacing: 10) {
            Text(lunarFrom ? "Sang dương lịch" : "Sang âm lịch").font(LAType.bodyStrong).foregroundColor(resultInk)
            VStack(alignment: .leading, spacing: 2) {
                Text(r.title).font(LAType.greeting).foregroundColor(resultInk).fixedSize(horizontal: false, vertical: true)
                Text(r.sub).font(LAType.body).foregroundColor(LAColor.ink2)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(r.festival).font(LAType.secondary).foregroundColor(LAColor.ink2)
                Text(r.canChi).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                if !r.deityNote.isEmpty { Text(r.deityNote).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
            }
            ForEach(r.notices, id: \.self) { n in
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 2).fill(LAColor.gold).frame(width: 3)
                    Text(n).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 16) {
                NavigationLink(value: "day:\(jd)") {
                    Label("Chi tiết ngày", systemImage: "calendar").font(LAType.secondaryStrong).foregroundColor(resultInk).frame(minHeight: 44)
                }
                Button { adding = AddRequest(type: EventType.companion.of(code: dc.savePresetType(jd: jd, today: today, lunarFrom: lunarFrom))) } label: {
                    Label("Lưu sự kiện", systemImage: "plus").font(LAType.secondaryStrong).foregroundColor(resultInk).frame(minHeight: 44)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16).padding(.top, 26).padding(.bottom, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(lunarFrom ? LAColor.accContainer.opacity(0.6) : LAColor.gold.opacity(0.14)))
    }

    // MARK: các năm tới

    private func yearsCard(_ rows: [DateConvert.YearRow]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(dc.yearsHead(jd: jd, today: today, rows: rows)).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if dc.isLeapDay(jd: jd) {
                Text("Ngày trong tháng nhuận: các năm sau tính theo tháng thường (tùy nhà).").font(LAType.label).foregroundColor(LAColor.ink3)
            }
            ForEach(rows, id: \.jd) { r in
                NavigationLink(value: "day:\(r.jd)") {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(String(r.year)).font(LAType.bodyStrong).foregroundColor(LAColor.ink3).frame(width: 52, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 10) {
                                Text(dc.rowDay(jd: r.jd)).font(LAType.body).foregroundColor(LAColor.ink)
                                Text(dc.relative(jd: r.jd, today: today)).font(LAType.label).foregroundColor(LAColor.ink3)
                            }
                            if let n = r.note { Text(n).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 16) {
                Button { moreYears.toggle() } label: {
                    Label(moreYears ? "Thu gọn" : "Xem thêm năm", systemImage: moreYears ? "chevron.up" : "chevron.down")
                }
                ShareLink(item: dc.shareText(jd: jd, lunarFrom: true, rows: rows) + "\n\nTừ app Lịch Âm") {
                    Label("Gửi danh sách", systemImage: "square.and.arrow.up")
                }
            }
            .font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).frame(minHeight: 44)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
    }

    // MARK: vừa đổi

    @ViewBuilder private var recentStrip: some View {
        let items: [(Bool, Int32)] = recent.compactMap { t in Int32(t.dropFirst(2)).map { (t.hasPrefix("l:"), $0) } }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Vừa đổi").font(LAType.secondaryStrong).foregroundColor(LAColor.ink3)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                        Button { lunarFrom = it.0; jd = it.1; note = "" } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(dc.recentTop(jd: it.1, lunar: it.0)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                Text(dc.recentSub(jd: it.1, lunar: it.0)).font(LAType.label).foregroundColor(LAColor.ink3)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 8).frame(minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Hộp chọn

/// Lưới chọn ngày: ô quá số ngày của tháng thì mờ, kèm lời "tháng thiếu".
private struct DayGrid: View {
    let jd: Int32
    let lunarFrom: Bool
    let onPick: (Int) -> Void
    var body: some View {
        let cap = lunarFrom ? 30 : 31
        let max = Int(DateConvert.shared.dayMax(jd: jd, lunarFrom: lunarFrom))
        let cur = lunarFrom ? Int(EventText.shared.lunarOf(jd: jd).day) : Int(LunarCalendar.shared.jdToDate(jd: jd).day)
        let hint = DateConvert.shared.dayHint(jd: jd, lunarFrom: lunarFrom)
        PickSheet(title: "Chọn ngày", lunar: lunarFrom, hint: hint) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                ForEach(1...cap, id: \.self) { d in
                    PickCell(text: "\(d)", sub: nil, on: d == cur, lunar: lunarFrom, enabled: d <= max) { onPick(d) }
                }
            }
        }
    }
}

/// Lưới chọn tháng: âm lịch hiện tên tháng kèm số (năm nhuận có 13 tháng).
private struct MonthGrid: View {
    let jd: Int32
    let lunarFrom: Bool
    let onPick: (Int, Bool) -> Void
    var body: some View {
        if lunarFrom {
            let l = EventText.shared.lunarOf(jd: jd)
            let ms = DateConvert.shared.lunarMonthNumbers(y: l.year).map { Int($0.int32Value) }
            let leaps = DateConvert.shared.lunarMonthLeaps(y: l.year).map { $0.boolValue }
            let leapMonth = leaps.firstIndex(of: true).map { ms[$0] }
            PickSheet(title: "Tháng âm lịch năm \(l.year) (\(CanChiCalculator.shared.year(lunarYear: l.year).label))", lunar: true,
                      hint: leapMonth.map { "Năm này có tháng \($0) nhuận nên có 13 tháng." } ?? "") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(ms.indices, id: \.self) { i in
                        PickCell(text: HomeTextKt.lunarMonthName(m: Int32(ms[i])), sub: leaps[i] ? "\(ms[i]) nhuận" : "\(ms[i])",
                                 on: ms[i] == Int(l.month) && leaps[i] == l.isLeap, lunar: true, enabled: true) { onPick(ms[i], leaps[i]) }
                    }
                }
            }
        } else {
            let cur = Int(LunarCalendar.shared.jdToDate(jd: jd).month)
            PickSheet(title: "Chọn tháng", lunar: false, hint: "") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(1...12, id: \.self) { m in
                        PickCell(text: "Tháng \(m)", sub: nil, on: m == cur, lunar: false, enabled: true) { onPick(m, false) }
                    }
                }
            }
        }
    }
}

/// Gõ năm (1900 đến 2100), xem trước ngày sẽ ra; nút trừ, cộng một năm.
private struct YearInput: View {
    let jd: Int32
    let lunarFrom: Bool
    let onPick: (Int) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        let y = Int(text) ?? 0
        let ok = y >= 1900 && y <= 2100
        PickSheet(title: "Chọn năm", lunar: lunarFrom, hint: "") {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    step("minus") { if ok { text = String(y - 1) } }
                    TextField("Năm", text: $text)
                        .keyboardType(.numberPad).multilineTextAlignment(.center)
                        .font(LAType.dateField).focused($focused)
                        .frame(minHeight: 56)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                    step("plus") { if ok { text = String(y + 1) } }
                }
                Text(DateConvert.shared.yearPreview(jd: jd, lunarFrom: lunarFrom, y: Int32(y)))
                    .font(LAType.secondary).foregroundColor(ok ? LAColor.ink : LAColor.ink3).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).fixedSize(horizontal: false, vertical: true)
                Button { if ok { onPick(y) } } label: {
                    Text("Chọn năm \(ok ? String(y) : "")").font(LAType.bodyStrong).foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Capsule().fill(lunarFrom ? LeInk.button : LAColor.accFill).opacity(ok ? 1 : 0.4))
                }
                .buttonStyle(.plain).disabled(!ok)
            }
        }
        .onAppear {
            let l = EventText.shared.lunarOf(jd: jd)
            text = String(lunarFrom ? l.year : LunarCalendar.shared.jdToDate(jd: jd).year)
            focused = true
        }
    }

    private func step(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(lunarFrom ? LAColor.lunar : LAColor.acc)
                .frame(width: 56, height: 56).background(Circle().fill(LAColor.paper2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(icon == "minus" ? "Lùi một năm" : "Thêm một năm")
    }
}

private struct PickSheet<Content: View>: View {
    let title: String
    let lunar: Bool
    let hint: String
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    content()
                    if !hint.isEmpty { Text(hint).font(LAType.label).foregroundColor(LAColor.ink2) }
                }
                .padding(16)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
            .tint(lunar ? LAColor.lunar : LAColor.acc)
        }
        .presentationDetents([.medium, .large])
    }
}

private struct PickCell: View {
    let text: String
    let sub: String?
    let on: Bool
    let lunar: Bool
    let enabled: Bool
    let action: () -> Void
    var body: some View {
        let ink = lunar ? LAColor.lunar : LAColor.acc
        Button(action: action) {
            VStack(spacing: 0) {
                Text(text).font(LAType.secondaryStrong).foregroundColor(on ? .white : (enabled ? LAColor.ink : LAColor.ink3.opacity(0.5)))
                    .lineLimit(1).minimumScaleFactor(0.8)
                if let sub { Text(sub).font(LAType.label).foregroundColor(on ? .white.opacity(0.85) : LAColor.ink3) }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(on ? (lunar ? LeInk.button : LAColor.accFill) : LAColor.paper2))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(on ? .clear : ink.opacity(0.0), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
