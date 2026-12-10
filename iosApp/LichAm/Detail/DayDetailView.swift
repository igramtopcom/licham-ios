import SwiftUI
import LichAmCore

/// Chi tiết ngày (DayDetailScreen Android), phần chung: thẻ ngày, Tóm tắt ngày, Điểm theo việc, Giờ trong ngày, Xuất hành,
/// Tra cứu chi tiết. Số liệu và chữ dựng ở lõi (`DayDetails`, `DayDetailText`), cùng nội dung với Android (IosDayDetailParityTest).
struct DayDetailView: View {
    @State var jd: Int32
    let todayJd: Int32
    /// Mở từ "Xem một ngày" có chọn việc: thẻ đầu trả lời việc đó (mã Purpose); "Xem chung" thì bỏ.
    @State var askCode: String? = nil
    @State private var picking = false
    /// Thẻ ngày đã cuộn khuất: thanh trên đổi sang dạng gọn (ngày, can chi, mức đánh giá).
    @State private var compact = false
    @State private var reading: PrayerOpen?
    @Environment(\.dynamicTypeSize) private var dts
    @ObservedObject private var profile = ProfileStore.shared
    /// Chế độ Theo tuổi (có năm sinh thì mở sẵn, như Android).
    @State private var mine = true
    /// Tuổi đang xem tạm (không ghi đè năm sinh); nil là tuổi của mình.
    @State private var viewYear: Int? = nil
    /// Mở theo tuổi người thân (màn Người thân): chip tuổi chọn sẵn tuổi đó.
    var forYear: Int? = nil
    @State private var recentYears: [Int] = []
    @State private var otherAge = false
    @State private var editBirth = false
    @State private var adding = false
    @State private var thayQ: String? = nil
    @ObservedObject private var events = EventStore.shared

    private static let weekdays = ["Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy", "Chủ nhật"]
    private static let weekdaysShort = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

    var body: some View {
        let d = DayDetails.shared.of(jd: jd, todayJd: todayJd, hour: AppZone.hour(), minute: AppZone.minute())
        let shownYear: Int? = profile.birthYear.map { viewYear ?? $0 }
        let p: DayDetailPersonal? = shownYear.map { DayDetailPersonals.shared.of(jd: jd, todayJd: todayJd, birthYear: Int32($0)) }
        let mp: DayDetailPersonal? = mine ? p : nil
        let tone: Tone = d.tetMode ? .tet : .normal
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    DetailDateCard(d: d, onDay: { jd = $0 }, today: todayJd)
                        .background(GeometryReader { g in
                            Color.clear.preference(key: DateCardBottom.self, value: g.frame(in: .named("detail")).maxY)
                        })
                    if let code = askCode {
                        DetailPurposeCard(c: PurposeCardUi.shared.of(purpose: Purpose.companion.ofCode(code: code), year: (mine ? shownYear : nil).map { KotlinInt(int: Int32($0)) },
                                                                       jd: jd, today: todayJd),
                                          purposeCode: code, onDay: { jd = $0 }, onClose: { withAnimation { askCode = nil } })
                    }
                    DetailSummaryCard(d: d, p: p, mine: $mine,
                                      ages: profile.birthYear.map { by in
                                          AnyView(DetailAgeChips(mine: by, shown: shownYear ?? by, recents: recentYears,
                                                                 onPick: { pickYear($0) }, onOther: { otherAge = true }))
                                      },
                                      onHours: { withAnimation { proxy.scrollTo("hours", anchor: .top) } },
                                      onTravel: { withAnimation { proxy.scrollTo("travel", anchor: .top) } })
                    if let pp = mp { DetailCompatCard(p: pp, onOther: { otherAge = true }).id("compat") }
                    if let p = DayDetailText.shared.prayers(jd: jd) {
                        DetailPrayerCard(p: p) { reading = PrayerOpen(id: $0, tab: 0) }
                    }
                    DetailTasksCard(d: d, p: mp)
                    DetailHoursCard(d: d).id("hours")
                    DetailTravelCard(d: d, p: mp, today: todayJd, onDay: { jd = $0 }).id("travel")
                    DetailLookupCard(d: d, p: p, mine: mine).id("lookup")
                    HomeAskCard(sheet: HomeSheets.shared.of(jd: jd, todayJd: todayJd, hour: AppZone.hour()), showQuote: false) { thayQ = $0 }.id("ask")
                    Text("Thông tin mang tính tham khảo theo lịch truyền thống.")
                        .font(LAType.label).foregroundColor(LAColor.ink3)
                        .frame(maxWidth: .infinity).padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
                .id(jd)
            }
            .coordinateSpace(name: "detail")
            .onPreferenceChange(DateCardBottom.self) { y in
                let c = y < 8
                if c != compact { withAnimation(.easeInOut(duration: 0.18)) { compact = c } }
            }
            .onAppear {
                if let y = forYear, viewYear == nil, y != profile.birthYear { viewYear = y }
                if let target = UserDefaults.standard.string(forKey: "qa_detail_scroll"), !target.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo(target, anchor: .top) }
                }
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .thayFloat("Chi tiết ngày", suggestions: jd == todayJd ? [] : ["Ngày này làm việc lớn được không?", "Giờ nào tốt trong ngày này?", "Ngày này nên kiêng gì?"],
                   extra: { "Đang xem chi tiết ngày:\n" + ThayCore.shared.dayText(jd: jd, today: todayJd) })
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Button { picking = true } label: {
                    if compact {
                        VStack(spacing: 0) {
                            HStack(spacing: 3) {
                                Text("\(d.info.solar.day)/\(d.info.solar.month) · \(d.info.canChiDay.label)").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).foregroundColor(tone.acc)
                            }
                            (Text("\(d.info.lunar.day)/\(d.info.lunar.month)\(d.info.lunar.isLeap ? " nhuận" : "") âm · ")
                                + Text("● ").foregroundColor(LAColor.grade(d.grade.ordinal))
                                + Text(d.grade.label).foregroundColor(LAColor.ink2))
                                .font(LAType.meta).foregroundColor(LAColor.ink3).lineLimit(1)
                        }
                        .transition(.opacity)
                    } else {
                    VStack(spacing: 0) {
                        Text("Chi tiết ngày").font(LAType.meta).foregroundColor(LAColor.ink3)
                        HStack(spacing: 3) {
                            let s = d.info.solar
                            let wd = (dts >= .xxLarge ? Self.weekdaysShort : Self.weekdays)[Int(HomeTextKt.weekdayIndex(jd: jd))]
                            Text("\(wd), \(s.day)/\(s.month)/\(String(s.year))").font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1)
                            Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold)).foregroundColor(tone.acc)
                        }
                    }
                    .transition(.opacity)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Chọn ngày, đang xem \(d.info.solar.day) tháng \(d.info.solar.month)")
            }
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button { adding = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Thêm sự kiện vào ngày này")
                ShareLink(item: shareText(d)) { Image(systemName: "square.and.arrow.up") }
                    .accessibilityLabel("Chia sẻ ngày này")
            }
        }
        .sheet(isPresented: $picking) { DetailDatePicker(jd: jd) { jd = $0 } }
        .sheet(isPresented: $otherAge) {
            OtherAgeSheet(initial: shownYear ?? 1990, recents: recentYears, onPick: { pickYear($0) },
                          onOwnYear: { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { editBirth = true } })
        }
        .sheet(isPresented: $editBirth) { EditProfileSheet() }
        .sheet(item: $reading) { r in PrayerSheet(id: r.id, jd: jd, tab: r.tab) }
        .sheet(isPresented: $adding) { EventEditSheet(initial: nil, preset: nil, presetJd: jd) { events.save($0) } }
        .navigationDestination(isPresented: Binding(get: { thayQ != nil }, set: { if !$0 { thayQ = nil } })) {
            ThayView(initial: thayQ, screen: "Chi tiết ngày", extra: { [jd, todayJd] in "Đang xem chi tiết ngày:\n" + ThayCore.shared.dayText(jd: jd, today: todayJd) })
        }
        .environment(\.tone, tone)
        .tint(tone.acc)
    }

    /// Chọn tuổi xem tạm: tuổi của mình thì bỏ xem tạm; tuổi khác ghi vào "vừa xem" (tối đa 3, trong phiên này).
    private func pickYear(_ y: Int) {
        viewYear = y == profile.birthYear ? nil : y
        if y != profile.birthYear { recentYears = Array(([y] + recentYears.filter { $0 != y }).prefix(3)) }
        mine = true
    }

    private func shareText(_ d: DayDetailGeneral) -> String {
        let s = d.info.solar, l = d.info.lunar
        let good = d.hours.filter { $0.good }.map { $0.chi.label }.joined(separator: ", ")
        return """
        \(Self.weekdays[Int(HomeTextKt.weekdayIndex(jd: jd))]), \(s.day)/\(s.month)/\(String(s.year))
        Âm lịch: \(l.day)/\(l.month)\(l.isLeap ? " nhuận" : ""), ngày \(d.info.canChiDay.label), tháng \(d.info.canChiMonth.label), năm \(d.info.canChiYear.label)
        \(d.deity.chip) · \(d.grade.label)
        Giờ hoàng đạo: \(good)
        Tuổi xung: \(d.info.ageConflict)
        Xem trên Lịch Âm
        """
    }
}

/// Mép dưới thẻ ngày trong vùng cuộn: khuất thì thanh trên thu gọn.
private struct DateCardBottom: PreferenceKey {
    static var defaultValue: CGFloat = 1000
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

// MARK: - màu, khối dùng chung

/// Màu theo [tone] của lõi: 1 tốt, -1 hơi xấu, -2 xấu, 2 âm lịch, 0 trung tính.
func detailTone(_ t: Int32) -> Color {
    switch t {
    case 1: return LAColor.acc
    case -1: return LAColor.scoreBad
    case -2: return LAColor.red
    case 2: return LAColor.lunar
    default: return LAColor.ink2
    }
}

struct Hairline: View {
    var body: some View { Rectangle().fill(LAColor.line).frame(height: 1).padding(.vertical, 2) }
}

/// Nút chọn kiểu trong thẻ (Segmented Android): rãnh giấy, ô chọn nền giấy sáng có bóng nhẹ; [subs] dòng phụ dưới tên.
struct DetailSegmented: View {
    let options: [String]
    @Binding var selected: Int
    var subs: [String]? = nil
    @Environment(\.tone) private var tone
    var body: some View {
        HStack(spacing: 4) {
            ForEach(options.indices, id: \.self) { i in
                let on = i == selected
                Button { withAnimation(.easeInOut(duration: 0.18)) { selected = i } } label: {
                    VStack(spacing: 0) {
                        Text(options[i]).font(on ? LAType.secondaryStrong : LAType.secondary)
                            .foregroundColor(on ? tone.acc : LAColor.ink2)
                        if let s = subs?[i] { Text(s).font(LAType.meta).foregroundColor(LAColor.ink3) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(on ? LAColor.paper : Color.clear)
                            .shadow(color: on ? Color.black.opacity(0.08) : .clear, radius: 2, y: 1)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(LAColor.paper2))
    }
}

/// Nút chữ mở / thu một phần: chữ màu nhấn và mũi tên.
struct ExpandButton: View {
    let text: String
    let open: Bool
    var strong = true
    let action: () -> Void
    @Environment(\.tone) private var tone
    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Text(text).font(strong ? LAType.secondaryStrong : LAType.labelStrong)
                Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 12, weight: .bold))
            }
            .foregroundColor(tone.acc)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - thẻ ngày

struct DetailDateCard: View {
    let d: DayDetailGeneral
    let onDay: (Int32) -> Void
    let today: Int32
    @Environment(\.tone) private var tone
    @Environment(\.dynamicTypeSize) private var dts
    /// Số ngày Playfair 38 (cỡ chữ hệ thống tự phóng theo .largeTitle).
    private let num: CGFloat = 38

    var body: some View {
        let s = d.info.solar, l = d.info.lunar
        let lunarLine = "Tháng \(HomeTextKt.lunarMonthName(m: l.month))\(l.isLeap ? " nhuận" : "") (\(d.info.lunarMonthLength == 30 ? "đủ" : "thiếu"))"
        let solarCol = Holidays.shared.isDayOff(jd: d.info.jd) ? LAColor.red : tone.solar
        VStack(spacing: 8) {
            HStack(spacing: 0) {
                arrow(back: true)
                if dts >= .xxxLarge {
                    VStack(alignment: .leading, spacing: 6) {
                        line("\(s.day)", solarCol, "Tháng \(s.month)/\(String(s.year))")
                        line("\(l.day)", LAColor.lunar, lunarLine.replacingOccurrences(of: " (", with: " âm ("))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 8)
                } else {
                    half("DƯƠNG LỊCH", "\(s.day)", solarCol, "Tháng \(s.month), \(String(s.year))")
                    Rectangle().fill(LAColor.line).frame(width: 1).padding(.vertical, 6)
                    half("ÂM LỊCH", "\(l.day)", LAColor.lunar, lunarLine)
                }
                arrow(back: false)
            }
            .fixedSize(horizontal: false, vertical: true)
            Text("Ngày \(d.info.canChiDay.label) · Tháng \(d.info.canChiMonth.label) · Năm \(d.info.canChiYear.label)")
                .font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            FlowLayout(hSpacing: 6, vSpacing: 6, center: true) {
                HStack(spacing: 6) {
                    if d.deity.label != nil { DeityMark(hoangDao: d.deity.isHoangDao) }
                    Text(d.deity.chip).font(LAType.label).foregroundColor(LAColor.ink2)
                }
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 8).fill(LAColor.chip))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(LAColor.chipBorder, lineWidth: 1))
                if !d.isToday {
                    Button { onDay(today) } label: {
                        Text("Về hôm nay").font(LAType.labelStrong).foregroundColor(tone.acc)
                            .padding(.horizontal, 12).padding(.vertical, 5)
                            .background(Capsule().fill(LAColor.paper))
                            .overlay(Capsule().strokeBorder(LAColor.accLine, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let n = d.deity.note {
                Text(n).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(d.holidayLabels, id: \.self) { h in
                HStack(spacing: 10) {
                    Circle().fill(LAColor.son).frame(width: 8, height: 8)
                    Text(h).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 8).fill(LAColor.paper2))
            }
        }
        .card()
    }

    private func arrow(back: Bool) -> some View {
        Button { onDay(d.info.jd + (back ? -1 : 1)) } label: {
            Image(systemName: back ? "chevron.left" : "chevron.right").font(.system(size: 15, weight: .semibold))
                .foregroundColor(tone.acc).frame(width: 36, height: 36).background(Circle().fill(LAColor.paper2))
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(back ? "Ngày trước" : "Ngày kế")
    }

    private func half(_ cap: String, _ n: String, _ col: Color, _ line: String) -> some View {
        VStack(spacing: 0) {
            Text(cap).font(LAType.caps).kerning(0.3).foregroundColor(LAColor.ink3)
            Text(n).font(LAType.dayNumber(num)).monospacedDigit().foregroundColor(col)
            Text(line).font(LAType.secondaryStrong).foregroundColor(col).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private func line(_ n: String, _ col: Color, _ text: String) -> some View {
        HStack(spacing: 10) {
            Text(n).font(LAType.dayNumber(num)).monospacedDigit().foregroundColor(col)
            Text(text).font(LAType.secondaryStrong).foregroundColor(col).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Chấm Hoàng đạo (tròn vàng viền đồng) / Hắc đạo (vòng rỗng xám), như dải tuần.
struct DeityMark: View {
    let hoangDao: Bool
    var size: CGFloat = 8
    var body: some View {
        if hoangDao {
            Circle().fill(LAColor.gold).overlay(Circle().strokeBorder(LAColor.goldEdge, lineWidth: 1)).frame(width: size, height: size)
        } else {
            Circle().strokeBorder(LAColor.hac, lineWidth: 1.5).frame(width: size, height: size)
        }
    }
}

// MARK: - Tóm tắt ngày

struct DetailSummaryCard: View {
    let d: DayDetailGeneral
    var p: DayDetailPersonal? = nil
    var mine: Binding<Bool> = .constant(false)
    var ages: AnyView? = nil
    let onHours: () -> Void
    let onTravel: () -> Void
    @State private var notesOpen = false
    @State private var howOpen = false
    @State private var gradeInfo = false
    @State private var editBirth = false
    @Environment(\.tone) private var tone
    @ScaledMetric(relativeTo: .body) private var ring: CGFloat = 44

    var body: some View {
        let up: DayDetailPersonal? = mine.wrappedValue ? p : nil
        let g = up?.grade ?? d.grade
        let level = g.ordinal
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 0) {
                Text("Tóm tắt ngày").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Button { gradeInfo = true } label: {
                    Image(systemName: "info.circle").font(.system(size: 16)).foregroundColor(tone.acc).frame(width: 36, height: 36)
                }
                .buttonStyle(.plain).accessibilityLabel("Về đánh giá ngày")
            }
            if let pp = p {
                DetailSegmented(options: ["Chung", "Theo tuổi"], selected: Binding(get: { mine.wrappedValue ? 1 : 0 }, set: { mine.wrappedValue = $0 == 1 }),
                                subs: [d.grade.label, pp.grade.label])
            }
            if up != nil, let a = ages { a }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 12) {
                    GradeRing(segments: Int(level) + 1, level: level, size: min(ring, 64))
                    VStack(alignment: .leading, spacing: 0) {
                        Text("ĐÁNH GIÁ NGÀY").font(LAType.caps).kerning(0.6).foregroundColor(LAColor.ink3)
                        Text(up.map { "\(g.dayTitle) với tuổi \($0.birthLabel)" } ?? g.dayTitle).font(LAType.scoreLabel).foregroundColor(LAColor.ink)
                    }
                }
                Text(up?.reason ?? d.reason).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.top, 2)
                let adv = up?.gradeAdvice ?? d.gradeAdvice
                if !adv.isEmpty {
                    Text(adv).font(LAType.label.italic()).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                }
            }
            Hairline()
            let nen = up.map { DayDetailText.shared.nenFor(p: $0) } ?? DayDetailText.shared.nen(d: d)
            QuickRow(label: nen.a, text: Text(nen.b))
            let avoid = up.map { DayDetailText.shared.avoidLinesFor(p: $0) } ?? DayDetailText.shared.avoidLines(d: d)
            if !avoid.isEmpty {
                QuickRow(label: "Nên tránh", text: avoidText(avoid))
            }
            if !d.issues.isEmpty {
                QuickRow(label: "Ngày kỵ", text: Text(d.issues.map { $0.title }.joined(separator: " · ")).font(LAType.secondaryStrong))
            }
            let meanings = up.map { DayDetailText.shared.meaningsFor(d: d, p: $0) } ?? DayDetailText.shared.meanings(d: d)
            if !meanings.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ExpandButton(text: notesOpen ? "Thu gọn" : "Xem ý nghĩa", open: notesOpen, strong: false) {
                        withAnimation(.easeInOut(duration: 0.2)) { notesOpen.toggle() }
                    }
                    .padding(.vertical, -10)
                    if notesOpen {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Ý nghĩa các lý do trên").font(LAType.labelStrong).foregroundColor(LAColor.ink3)
                            ForEach(meanings, id: \.a) { m in
                                (Text("\(m.a): ").font(LAType.labelStrong).foregroundColor(LAColor.ink) + Text(m.b))
                                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
                        .padding(.top, 10)
                    }
                }
                .padding(.leading, labelWidth + 10)
            }
            QuickRow(label: "Giờ tốt", text: goodHours(), onTap: onHours)
            QuickRow(label: "Hướng tốt", text: goodDirs(), onTap: onTravel)
            QuickRow(label: "Tuổi xung", text: Text(DayDetailText.shared.ageConflict(d: d)))
            Hairline()
            ExpandButton(text: "Vì sao ngày này \(g.label.lowercased())?", open: howOpen) {
                withAnimation(.easeInOut(duration: 0.2)) { howOpen.toggle() }
            }
            .padding(.vertical, -6)
            if howOpen {
                let parts = up?.parts ?? d.parts
                ForEach(parts.indices, id: \.self) { i in
                    PartBar(label: parts[i].label, hint: up.map { DayDetailText.shared.partHintFor(d: d, p: $0, i: Int32(i)) } ?? DayDetailText.shared.partHint(d: d, i: Int32(i)), value: parts[i].value)
                }
                HStack(spacing: 0) {
                    Text("Đánh giá do Lịch Âm tổng hợp, mang tính tham khảo · ").font(LAType.label).foregroundColor(LAColor.ink3)
                    Button("Tìm hiểu thêm") { gradeInfo = true }.font(LAType.labelStrong).foregroundColor(tone.acc).buttonStyle(.plain)
                }
            }
            if p == nil {
                Hairline()
                Button { editBirth = true } label: {
                    HStack(spacing: 4) {
                        Text("Ngày này hợp tuổi bạn không?").font(LAType.secondary).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity, alignment: .leading)
                        Text("Nhập năm sinh").font(LAType.secondaryStrong).foregroundColor(tone.acc).lineLimit(1).fixedSize()
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(tone.acc)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, -6)
            }
        }
        .card()
        .sheet(isPresented: $gradeInfo) { GradeInfoSheet(onExplain: { gradeInfo = false; withAnimation { howOpen = true } }) }
        .sheet(isPresented: $editBirth) { EditProfileSheet() }
    }

    private var labelWidth: CGFloat { 84 }

    private func avoidText(_ items: [TextPair]) -> Text {
        var t = Text("")
        for (i, a) in items.enumerated() {
            if i > 0 { t = t + Text("\n") }
            t = t + Text(a.a).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) + Text(" (\(a.b))").foregroundColor(LAColor.ink2)
        }
        let n = (mine.wrappedValue ? p?.avoid.count : nil) ?? d.avoid.count
        if n > 3 { t = t + Text("\nXem thêm ở Điểm theo việc").foregroundColor(LAColor.ink3) }
        return t
    }

    private func goodHours() -> Text {
        let good = d.hours.filter { $0.good }
        let left = d.isToday ? good.filter { $0.state.ordinal != 0 } : good
        if left.isEmpty { return Text("Đã qua hết hôm nay") }
        var t = Text("")
        for (i, h) in left.enumerated() {
            if i > 0 { t = t + Text(" · ") }
            t = t + (i == 0 && d.isToday ? Text(h.chi.label).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar) : Text(h.chi.label))
            if h.state.ordinal == 1 { t = t + Text(" (hiện tại)").foregroundColor(LAColor.ink3) }
            if h.state.ordinal == 2 { t = t + Text(" (kế tiếp)").foregroundColor(LAColor.ink3) }
        }
        return t
    }

    private func goodDirs() -> Text {
        let dirs = DayDetailText.shared.goodDirs(d: d)
        if dirs.isEmpty { return Text("Thần tốt cùng hướng Hạc Thần, xem phần Xuất hành") }
        var t = Text("")
        for (i, p) in dirs.enumerated() {
            if i > 0 { t = t + Text(" · ") }
            t = t + Text(p.a) + Text(" (\(p.b))").foregroundColor(LAColor.ink3)
        }
        return t
    }
}

/// Dòng trả lời nhanh: nhãn xám cột trái 84pt, chữ bên phải; chữ lớn thì nhãn nằm trên.
struct QuickRow: View {
    let label: String
    let text: Text
    var onTap: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let content = Group {
            if dts >= .xxxLarge {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(label).font(LAType.label).foregroundColor(LAColor.ink3)
                        text.font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    chevron
                }
            } else {
                HStack(alignment: .top, spacing: 10) {
                    Text(label).font(LAType.label).foregroundColor(LAColor.ink3).frame(width: 84, alignment: .leading).padding(.top, 1)
                    text.font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    chevron
                }
            }
        }
        if let onTap {
            Button(action: onTap) { content.contentShape(Rectangle()) }.buttonStyle(.plain)
                .accessibilityHint("Xem chi tiết")
        } else {
            content.accessibilityElement(children: .combine)
        }
    }
    @ViewBuilder private var chevron: some View {
        if onTap != nil { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink3) }
    }
}

/// Thanh lệch tâm [-2, 2]: phần tốt màu nhấn, phần xấu xám ấm, vạch giữa; chữ mức bên phải màu mực.
struct PartBar: View {
    let label: String
    let hint: String
    let value: Double
    @Environment(\.tone) private var tone
    var body: some View {
        let v = min(max(value, -2), 2)
        let word = DayDetailText.shared.partWord(v: v)
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .lastTextBaseline) {
                (Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    + Text(hint.isEmpty ? "" : "  \(hint)").font(LAType.label).foregroundColor(LAColor.ink3))
                Spacer(minLength: 6)
                Text(word).font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            GeometryReader { g in
                let mid = g.size.width / 2
                let w = CGFloat(abs(v) / 2) * mid
                ZStack(alignment: .leading) {
                    Capsule().fill(LAColor.bar)
                    Rectangle().fill(v > 0 ? tone.acc : LAColor.control).frame(width: w).offset(x: v < 0 ? mid - w : mid)
                    Rectangle().fill(LAColor.ink3.opacity(0.5)).frame(width: 2).offset(x: mid - 1)
                }
                .clipShape(Capsule())
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label), \(word)")
    }
}

// MARK: - Văn khấn của ngày

/// Thẻ Văn khấn (VanKhanDayCard Android): tên dịp, chip các bài (chạm mở bài), lời dặn thứ tự khấn. Tông nâu đồng của thờ cúng.
struct DetailPrayerCard: View {
    let p: DayDetailText.DayPrayers
    let onOpen: (String) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "flame").font(.system(size: 17, weight: .semibold)).foregroundColor(LAColor.lunar)
                    .frame(width: 36, height: 36)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(LAColor.gold.opacity(0.18)))
                Text("Văn khấn · \(p.label)").font(LAType.title).foregroundColor(LAColor.ink)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            }
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(p.items, id: \.a) { it in
                    Button { onOpen(it.a) } label: {
                        Text(it.b).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .overlay(Capsule().strokeBorder(LAColor.nextBorder, lineWidth: 1.5))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Mở bài khấn")
                }
            }
            if let n = p.note { Text(n).font(LAType.label).foregroundColor(LAColor.ink3) }
        }
        .card()
    }
}

// MARK: - Điểm theo việc

struct DetailTasksCard: View {
    let d: DayDetailGeneral
    var p: DayDetailPersonal? = nil
    @State private var all = false
    var body: some View {
        let items = p?.purposes ?? d.purposes
        let shown = all ? items : Array(items.filter { !$0.excluded }.sorted { $0.score > $1.score }.prefix(5))
        let grades = items.map { $0.excluded ? nil : HomeTextKt.gradeOf(score: $0.score, hacDao: d.deity.isHacDao) }
        let same = !grades.isEmpty && grades.allSatisfy { $0 != nil && $0 == grades.first! }
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: p.map { "Điểm theo việc · tuổi \($0.birthLabel)" } ?? "Điểm theo việc")
            if same && !all, let g = grades.first ?? nil {
                Text("Cả \(items.count) việc đều ở mức \(g.label.lowercased()). Mở danh sách để tìm ngày tốt hơn cho từng việc.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            if !same || all {
                ForEach(shown, id: \.purpose.name) { item in
                    let g = HomeTextKt.gradeOf(score: item.score, hacDao: d.deity.isHacDao)
                    HStack(spacing: 10) {
                        Text(item.purpose.shortName).font(LAType.secondary).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                        ZStack(alignment: .leading) {
                            Capsule().fill(LAColor.bar)
                            if !item.excluded {
                                Capsule().fill(LAColor.grade(g.ordinal)).frame(width: 96 * CGFloat(item.score) / 100)
                            }
                        }
                        .frame(width: 96, height: 6)
                        Text(item.excluded ? "Kỵ" : g.label)
                            .font(item.excluded ? LAType.secondaryStrong : LAType.secondary)
                            .foregroundColor(item.excluded ? LAColor.red : LAColor.ink2)
                            .lineLimit(1).frame(width: 96, alignment: .trailing)
                    }
                    .frame(minHeight: 36)
                    .accessibilityElement(children: .combine)
                }
            }
            ExpandButton(text: all ? "Thu gọn" : "Xem đủ \(items.count) việc", open: all) {
                withAnimation(.easeInOut(duration: 0.2)) { all.toggle() }
            }
        }
        .card()
    }
}

// MARK: - Việc đã hỏi (PurposeCard Android)

/// Thẻ "<việc> ngày này": kết luận, lý do, giờ, hướng, ngày gần đó tốt hơn, nút tìm ngày khác (lời ở core PurposeCardUi).
struct DetailPurposeCard: View {
    let c: PurposeCardUi.Card
    let purposeCode: String
    let onDay: (Int32) -> Void
    let onClose: () -> Void
    @Environment(\.tone) private var tone
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: c.title)
                Spacer(minLength: 8)
                Button("Xem chung", action: onClose).font(LAType.secondaryStrong).foregroundColor(tone.acc).buttonStyle(.plain).frame(minHeight: 44).fixedSize()
            }
            .padding(.vertical, -8)
            HStack(spacing: 8) {
                Circle().fill(c.avoid ? LAColor.red : LAColor.grade(c.grade.ordinal)).frame(width: 10, height: 10)
                Text(c.verdict).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
            }
            Text(c.headline).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            Text(c.ageLine).font(LAType.label).foregroundColor(LAColor.ink3)
            ForEach(c.lines, id: \.self) { t in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•").font(LAType.secondary).foregroundColor(LAColor.ink3)
                    Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            if let k = c.kimLau { Text(k).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            if let h = c.hours { Text(h).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
            if let d = c.dirs { Text(d).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            if !c.better.isEmpty {
                Text("Ngày gần đó tốt hơn").font(LAType.label).foregroundColor(LAColor.ink3)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(c.better, id: \.jd) { b in
                        Button { onDay(b.jd) } label: {
                            Text(b.label).font(LAType.labelStrong).foregroundColor(tone.acc)
                                .padding(.horizontal, 12).frame(minHeight: 44)
                                .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Xem ngày này")
                    }
                }
                if let bh = c.betterHours { Text(bh).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
            }
            NavigationLink { PickDaysView(purpose: Purpose.companion.ofCode(code: purposeCode)) } label: {
                HStack(spacing: 8) {
                    Image(systemName: "calendar").font(.system(size: 16, weight: .semibold))
                    Text(c.findLabel).font(LAType.secondaryStrong)
                }
                .foregroundColor(tone.acc).frame(maxWidth: .infinity, minHeight: 52)
                .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .card()
    }
}

// MARK: - Ngày này với tuổi (CompatCard Android)

/// Thiên can, địa chi, nạp âm của ngày so với tuổi; màu hợp, màu kỵ theo mệnh.
struct DetailCompatCard: View {
    let p: DayDetailPersonal
    var onOther: () -> Void = {}
    @Environment(\.tone) private var tone
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: "Ngày này với tuổi \(p.birthLabel)")
                Spacer(minLength: 8)
                Button("Xem tuổi khác", action: onOther).font(LAType.secondaryStrong).foregroundColor(tone.acc).buttonStyle(.plain)
                    .frame(minHeight: 44).fixedSize()
            }
            .padding(.vertical, -8)
            ForEach(Array(p.lines.enumerated()), id: \.offset) { i, line in
                if i > 0 { Hairline() }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .top, spacing: 12) {
                        Text(line.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                        Text(line.verdict).font(LAType.labelStrong).foregroundColor(line.tone > 0 ? LAColor.acc : line.tone < 0 ? LAColor.red : LAColor.ink2)
                            .lineLimit(1).fixedSize()
                    }
                    Text(line.body).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
            if !p.goodColors.isEmpty {
                Hairline()
                FlowLayout(hSpacing: 10, vSpacing: 6, center: false) {
                    Text("Màu hợp").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    ForEach(p.goodColors, id: \.self) { name in
                        HStack(spacing: 5) {
                            Circle().fill(Self.swatch(name)).frame(width: 14, height: 14).overlay(Circle().stroke(LAColor.ink.opacity(0.12), lineWidth: 1))
                            Text(name).font(LAType.label).foregroundColor(LAColor.ink2)
                        }
                    }
                }
                if !p.badColors.isEmpty {
                    Text("Kỵ màu \(p.badColors.map { $0.lowercased() }.joined(separator: ", ")).").font(LAType.label).foregroundColor(LAColor.ink3)
                }
            }
        }
        .card()
    }

    static func swatch(_ name: String) -> Color {
        switch name {
        case "Đỏ": return Color(hex: 0xC0392B)
        case "Hồng": return Color(hex: 0xE48AA4)
        case "Tím": return Color(hex: 0x8E44AD)
        case "Vàng": return Color(hex: 0xC9962C)
        case "Nâu": return Color(hex: 0x8D6E4C)
        case "Trắng": return Color(hex: 0xF7F4EC)
        case "Xám": return Color(hex: 0x9A9A96)
        case "Đen": return Color(hex: 0x222222)
        case "Xanh dương": return Color(hex: 0x2F6FB0)
        case "Xanh lá": return Color(hex: 0x3E8E4E)
        default: return .gray
        }
    }
}

// MARK: - Giờ trong ngày

struct DetailHoursCard: View {
    let d: DayDetailGeneral
    @State private var tab = 0
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let good = tab == 0
        let cells = d.hours.filter { $0.good == good }
        let cols = dts >= .xxxLarge ? 2 : 3
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Giờ trong ngày", trailing: DayDetailText.shared.hoursNote(d: d, good: good))
            DetailSegmented(options: ["Hoàng đạo", "Hắc đạo"], selected: $tab)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: cols), spacing: 8) {
                ForEach(cells, id: \.chi.name) { h in
                    DetailHourTile(tag: DayDetailText.shared.hourTag(h: h), name: h.chi.label, range: h.range, sub: "",
                                   state: Int(h.state.ordinal), bad: !good, extra: h.deity)
                }
            }
            if good {
                if d.isToday, let now = d.hours.first(where: { $0.state.ordinal == 1 }), !now.good {
                    Text("Bây giờ là giờ \(now.chi.label), giờ Hắc đạo.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                }
            } else {
                Text("Tránh khởi sự, ký kết, xuất hành xa vào các giờ này; việc thường ngày vẫn làm được.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
    }
}

/// Ô giờ: nhãn trên cùng, tên chi, khung giờ, dòng phụ, thần. [state]: 0 đã qua, 1 hiện tại, 2 kế tiếp, 3 sắp tới.
struct DetailHourTile: View {
    let tag: String
    let name: String
    let range: String
    let sub: String
    let state: Int
    let bad: Bool
    var tagColor: Color? = nil
    var subStrong = false
    var extra: String = ""
    var extraColor: Color? = nil
    var selected = false
    var subWrap = false
    @Environment(\.tone) private var tone

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let past = state == 0
        let subColor: Color = past ? LAColor.ink3 : LAColor.ink2
        VStack(alignment: .leading, spacing: 1) {
            Text(tag).font(LAType.metaStrong).foregroundColor(tagCol).lineLimit(1)
            Text(name).font(LAType.title).foregroundColor(nameColor)
            Text(range).font(LAType.secondary).foregroundColor(subColor).lineLimit(1).minimumScaleFactor(0.8)
            if !sub.isEmpty {
                Text(sub).font(subStrong ? LAType.metaStrong : LAType.meta).foregroundColor(subColor).lineLimit(subWrap ? 2 : 1)
                    .fixedSize(horizontal: false, vertical: subWrap)
            }
            if !extra.isEmpty {
                Text(extra).font(LAType.meta).foregroundColor(past ? LAColor.ink3 : extraColor ?? (bad ? LAColor.ink2 : LAColor.acc))
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(shape.fill(fill))
        .overlay(shape.strokeBorder(borderColor, lineWidth: borderWidth))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Giờ \(name), \(range), \(tag)")
    }

    private var now: Bool { state == 1 }
    private var nowBad: Bool { now && bad }
    private var onFill: Bool { now && !bad }

    private var fill: Color {
        if selected { return LAColor.paper }
        if onFill { return tone.accContainer }
        if nowBad { return LAColor.redContainer }
        if state == 2 { return LAColor.paper }
        return LAColor.paper2
    }

    private var borderColor: Color {
        if selected { return LAColor.accLine }
        if onFill { return tone.acc }
        if nowBad { return LAColor.red }
        if state == 2 { return LAColor.nextBorder }
        if state == 0 { return .clear }
        return LAColor.line
    }

    private var borderWidth: CGFloat {
        if selected || now || state == 2 { return 2 }
        return state == 0 ? 0 : 1
    }

    private var nameColor: Color {
        if onFill { return tone.acc }
        if nowBad { return LAColor.red }
        if state == 0 { return LAColor.ink3 }
        return bad ? LAColor.ink2 : LAColor.lunar
    }

    private var tagCol: Color {
        if let c = tagColor, state != 0, !now { return c }
        if onFill { return tone.acc }
        if nowBad { return LAColor.red }
        if state == 2 { return LAColor.nextBorder }
        return LAColor.ink3
    }
}

// MARK: - Xuất hành

struct DetailTravelCard: View {
    let d: DayDetailGeneral
    var p: DayDetailPersonal? = nil
    let today: Int32
    let onDay: (Int32) -> Void
    @State private var tab = 0
    @State private var picked: Int32? = nil
    @Environment(\.tone) private var tone
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let block = DayDetailText.shared.travel(d: d, p: p)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Xuất hành").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if !d.isToday { textAction("Hôm nay") { onDay(today) } }
                textAction(d.isToday ? "Ngày mai" : "Ngày kế") { onDay(d.info.jd + 1) }
            }
            .padding(.bottom, -8)
            Text("Ngày \(d.info.canChiDay.label) · \(d.info.lunar.day)/\(d.info.lunar.month)\(d.info.lunar.isLeap ? " nhuận" : "") âm")
                .font(LAType.label).foregroundColor(LAColor.ink3)
            VStack(alignment: .leading, spacing: 4) {
                Text(block.label).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                Text(block.text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                ForEach(block.lines.indices, id: \.self) { i in
                    let l = block.lines[i]
                    Text(l.text)
                        .font(l.kind == 1 ? LAType.secondary : LAType.label)
                        .foregroundColor(l.kind == 2 ? LAColor.ink3 : l.kind == 1 ? LAColor.ink : LAColor.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            DetailSegmented(options: ["Hướng đi", "Giờ đi"], selected: $tab)
            if tab == 0 { directions } else { hours }
            // Như Android: lối sang Xem ngày tốt cho việc xuất hành (ngày đi xa, du lịch, công tác).
            NavigationLink { PickDaysView(purpose: Purpose.companion.ofCode(code: "XUAT_HANH")) } label: {
                HStack(spacing: 6) {
                    Image(systemName: "calendar.badge.checkmark").font(.system(size: 15, weight: .semibold))
                    Text("Tìm ngày xuất hành").font(LAType.secondaryStrong)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(tone.acc)
                .padding(.horizontal, 14).frame(minHeight: 48)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(LAColor.accLine, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .card()
        .onChange(of: d.info.jd) { _ in picked = nil }
    }

    private func textAction(_ t: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(t).font(LAType.secondaryStrong).foregroundColor(tone.acc).padding(.horizontal, 4).frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var directions: some View {
        DirRow(god: "Hỷ Thần", dir: d.hyThan, note: "đón may mắn", color: LAColor.lunar, avoid: false)
        DirRow(god: "Tài Thần", dir: d.taiThan, note: "đón tài lộc", color: LAColor.lunar, avoid: false)
        if let hac = d.hacThan {
            DirRow(god: "Hạc Thần", dir: hac, note: "nên tránh", color: LAColor.red, avoid: true)
        } else {
            Text("\(d.isToday ? "Hôm nay" : "Ngày này") Hạc Thần ở trên trời, không phải tránh hướng nào.")
                .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        if let n = d.dirs.note {
            Text(n).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        NavigationLink { CompassView(start: "travel:\(d.info.jd)") } label: {
            HStack(spacing: 8) {
                Image(systemName: "safari").font(.system(size: 18))
                Text("Xem trên la bàn").font(LAType.secondaryStrong)
            }
            .foregroundColor(tone.acc).frame(maxWidth: .infinity, minHeight: 52)
            .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        if let x = d.xuatHanh {
            Hairline()
            VStack(alignment: .leading, spacing: 2) {
                Text("Ngày xuất hành (bảng Khổng Minh)").font(LAType.label).foregroundColor(LAColor.ink3)
                (Text(x.name).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    + Text(" · \(x.rating)").font(LAType.labelStrong).foregroundColor(LAColor.ink2))
                Text(DayDetailText.shared.xuatHanhBody(d: d)).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder private var hours: some View {
        let good = d.travel.filter { $0.good }
        let cols = dts >= .xxxLarge ? 2 : 3
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: cols), spacing: 8) {
            ForEach(good, id: \.chi.name) { t in
                Button { picked = picked == t.chi.ordinal ? nil : t.chi.ordinal } label: {
                    DetailHourTile(tag: t.type, name: t.chi.label, range: t.range, sub: DayDetailText.shared.travelBottom(t: t),
                                   state: Int(t.state.ordinal), bad: false, tagColor: LAColor.nextBorder,
                                   subStrong: t.state.ordinal == 1 || t.state.ordinal == 2,
                                   extra: (t.hoangDao ? "Hoàng đạo · " : "Hắc đạo · ") + t.deity,
                                   extraColor: t.hoangDao ? nil : LAColor.ink2,
                                   selected: picked == t.chi.ordinal, subWrap: !t.hoangDao)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Xem lời giải")
            }
        }
        Text("Nên tránh").font(LAType.secondaryStrong).foregroundColor(LAColor.red)
        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
            ForEach(d.travel.filter { !$0.good }, id: \.chi.name) { t in
                let on = picked == t.chi.ordinal
                Button { picked = on ? nil : t.chi.ordinal } label: {
                    Text("\(t.chi.label) · \(t.type)").font(LAType.label).foregroundColor(LAColor.ink2)
                        .padding(.horizontal, 12).frame(minHeight: 44)
                        .background(Capsule().fill(on ? LAColor.paper : LAColor.paper2))
                        .overlay(Capsule().strokeBorder(on ? LAColor.accLine : LAColor.line, lineWidth: on ? 1.5 : 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        if let p = picked, let t = d.travel.first(where: { $0.chi.ordinal == p }) {
            let ex = DayDetailText.shared.travelExplain(t: t)
            VStack(alignment: .leading, spacing: 4) {
                Text(ex[0]).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(ex[1]).font(LAType.secondary).foregroundColor(LAColor.ink2)
                Text(ex[2]).font(LAType.label).foregroundColor(LAColor.ink3)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
        }
        Text("Giờ đi theo bảng Lý Thuần Phong của lịch Việt, tính theo ngày \(d.info.lunar.day) tháng \(d.info.lunar.month) âm. Chạm vào một giờ để xem lời giải.")
            .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
    }
}

/// Một hướng thần: tên thần một dòng, hướng và chú thích bên phải.
struct DirRow: View {
    let god: String
    let dir: String
    let note: String
    let color: Color
    let avoid: Bool
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        HStack(spacing: 10) {
            Image(systemName: "safari").font(.system(size: 20)).foregroundColor(color)
            Text(god).font(LAType.bodyStrong).foregroundColor(LAColor.ink).lineLimit(1).fixedSize()
            VStack(alignment: .trailing, spacing: 0) {
                Text(dir).font(LAType.bodyStrong).foregroundColor(color).multilineTextAlignment(.trailing)
                Text(note).font(LAType.label).foregroundColor(LAColor.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(shape.fill(LAColor.paper2))
        .overlay(shape.strokeBorder(avoid ? LAColor.red.opacity(0.35) : LAColor.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Tra cứu chi tiết

struct DetailLookupCard: View {
    let d: DayDetailGeneral
    var p: DayDetailPersonal? = nil
    var mine = false
    @State private var open: Set<String> = []
    var body: some View {
        let rows = DayDetailText.shared.lookup(d: d, p: p, mine: mine)
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(text: "Tra cứu chi tiết").padding(.bottom, 4)
            ForEach(rows.indices, id: \.self) { i in
                let r = rows[i]
                if i > 0 { Hairline() }
                LookupRowView(row: r, open: open.contains(r.title)) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        if open.contains(r.title) { open.remove(r.title) } else { open.insert(r.title) }
                    }
                }
            }
        }
        .card()
    }
}

struct LookupRowView: View {
    let row: LookupRow
    let open: Bool
    let toggle: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: toggle) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        if row.tone == 0 {
                            Text(row.sub).font(LAType.label).foregroundColor(LAColor.ink2)
                        } else {
                            (Text("● ").foregroundColor(detailTone(row.tone)) + Text(row.sub)).font(LAType.label).foregroundColor(LAColor.ink2)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 6)
                    Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(open ? "Đang mở" : "Đang đóng")
            if open {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(row.lines.indices, id: \.self) { i in lineView(row.lines[i]) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 4)
            }
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder private func lineView(_ l: LookupLine) -> some View {
        switch l.kind {
        case 1: Text(l.text).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
        case 2: Text(l.text).font(LAType.label).foregroundColor(LAColor.ink3)
        case 3:
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(l.label).font(LAType.secondaryStrong).foregroundColor(detailTone(l.tone)).frame(width: 52, alignment: .leading)
                Text(l.text).font(LAType.secondary).foregroundColor(LAColor.ink)
            }
        case 4:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("•").font(LAType.secondary).foregroundColor(LAColor.ink3)
                Text(l.text).font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
        case 5:
            VStack(alignment: .leading, spacing: 1) {
                Text(l.label).font(LAType.secondaryStrong).foregroundColor(detailTone(l.tone))
                Text(l.text).font(LAType.label).foregroundColor(LAColor.ink2)
            }
        case 6:
            Text(l.text).font(LAType.secondary.italic()).foregroundColor(LAColor.ink2)
                .padding(.leading, 12)
                .overlay(alignment: .leading) { Rectangle().fill(LAColor.goldEdge.opacity(0.45)).frame(width: 3) }
        case 7:
            HStack(alignment: .lastTextBaseline) {
                (Text(l.label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    + Text("  \(l.hint)").font(LAType.secondary).foregroundColor(LAColor.ink3))
                Spacer(minLength: 6)
                Text(l.text).font(LAType.labelStrong).foregroundColor(l.tone == 1 ? LAColor.acc : l.tone == -1 ? LAColor.scoreBad : LAColor.ink2)
            }
        case 8:
            (Text("\(l.label): ").font(LAType.secondaryStrong).foregroundColor(l.tone > 0 ? LAColor.acc : l.tone < 0 ? LAColor.red : LAColor.ink) + Text(l.text))
                .font(LAType.secondary).foregroundColor(LAColor.ink2)
        case 9:
            (Text(l.label).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                + Text(" \(l.text)").foregroundColor(LAColor.ink)
                + Text(l.hint.isEmpty ? "" : ": \(l.hint).").foregroundColor(LAColor.ink2))
                .font(LAType.secondary)
        default: Text(l.text).font(LAType.secondary).foregroundColor(LAColor.ink2)
        }
    }
}

// MARK: - chọn ngày

/// Bảng chọn ngày dương lịch (lịch tháng của iOS), nút "Xem ngày này".
struct DetailDatePicker: View {
    let jd: Int32
    let onPick: (Int32) -> Void
    @State private var sel: Int32
    @Environment(\.dismiss) private var dismiss

    init(jd: Int32, onPick: @escaping (Int32) -> Void) {
        self.jd = jd
        self.onPick = onPick
        _sel = State(initialValue: jd)
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    DayPickBody(sel: $sel)
                    let s = LunarCalendar.shared.jdToDate(jd: sel)
                    Button { onPick(sel); dismiss() } label: {
                        Text("Xem ngày \(s.day)/\(s.month)/\(String(s.year))").font(LAType.bodyStrong).foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle("Chọn ngày")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Hôm nay") { onPick(AppZone.todayJd()); dismiss() } }
            }
        }
        .presentationDetents([.large])
    }
}
