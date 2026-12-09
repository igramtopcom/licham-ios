import SwiftUI
import LichAmCore

/// Trang chủ (tab Lịch): lời chào, dải tuần, tờ lịch, đánh giá ngày, giờ hoàng đạo, "Hôm nay nên làm gì".
/// Mọi chữ lấy từ lõi (`HomeSheets`, core/home), cùng nguồn với Trang chủ Android.
struct HomeView: View {
    @State private var todayJd: Int32 = AppZone.todayJd()
    @State private var jd: Int32 = AppZone.todayJd()
    /// Lịch tháng đang mở và tháng đang xem (năm, tháng dương).
    @State private var expanded = UserDefaults.standard.string(forKey: "qa_month") == "open"
    @State private var monthY: Int32 = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd()).year
    @State private var monthM: Int32 = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd()).month
    @Environment(\.scenePhase) private var scenePhase

    private var sheet: HomeSheet { HomeSheets.shared.of(jd: jd, todayJd: todayJd, hour: AppZone.hour()) }

    var body: some View {
        let s = sheet
        let tone: Tone = s.tetMode ? .tet : .normal
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(s.greeting)
                        .font(LAType.greeting).foregroundColor(LAColor.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    Text(s.solarMonthLine).font(LAType.secondary).foregroundColor(LAColor.ink3)
                }
                .padding(.top, 8)
                if expanded {
                    MonthGridView(year: monthY, month: monthM, selected: jd, today: todayJd,
                                  onSelect: { jd = $0 }, onMonth: { y, m in monthY = y; monthM = m },
                                  onClose: { withAnimation(.easeInOut(duration: 0.24)) { expanded = false } })
                } else {
                    WeekStrip(cells: s.week, selected: jd, today: todayJd, onSelect: { jd = $0 })
                }
                GridHandle(open: expanded) {
                    if !expanded { showMonthOf(jd) }
                    withAnimation(.easeInOut(duration: 0.24)) { expanded.toggle() }
                }
                CalendarSheetView(sheet: s, onPrev: { jd -= 1 }, onNext: { jd += 1 })
                if !s.isToday {
                    Button { jd = todayJd } label: {
                        Text("Về hôm nay").font(LAType.labelStrong).foregroundColor(tone.acc)
                            .frame(minHeight: 44)
                    }
                    .frame(maxWidth: .infinity)
                }
                GradeCard(sheet: s)
                if let le = s.le { LeCardView(le: le).id("le") }
                if let eve = s.eve { EveCardView(eve: eve).id("eve") }
                HoursCard(sheet: s)
                NenKyCard(sheet: s).id("nenky")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .onAppear {
            // Chỉ cho ảnh chụp kiểm thử (CI): -qa_scroll nenky (cuối trang), le, eve (thẻ cúng lễ, thẻ hôm trước).
            if let target = UserDefaults.standard.string(forKey: "qa_scroll"), !target.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    proxy.scrollTo(target, anchor: target == "nenky" ? .bottom : .center)
                }
            }
        }
        }
        .background(LAColor.bg.ignoresSafeArea())
        // Che vùng thanh trạng thái để nội dung cuộn không chạy dưới giờ, pin.
        .safeAreaInset(edge: .top, spacing: 0) {
            // Dải cao 0 ở mép trên vùng an toàn; nền của nó tràn lên phủ vùng giờ, pin.
            Color.clear.frame(height: 0).background(LAColor.bg.ignoresSafeArea(edges: .top))
        }
        .environment(\.tone, tone)
        .tint(tone.acc)
        // Ngày đang chọn đổi (vuốt tờ lịch, Về hôm nay…): lịch tháng đang mở theo về tháng đó.
        .onChange(of: jd) { if expanded { showMonthOf($0) } }
        .onChange(of: scenePhase) { phase in
            // Mở lại app sau nửa đêm: "hôm nay" đổi theo giờ máy.
            guard phase == .active else { return }
            let t = AppZone.todayJd()
            if t != todayJd { if jd == todayJd { jd = t }; todayJd = t }
        }
    }
}

extension HomeView {
    /// Lưới tháng mở ra ở tháng của ngày đang chọn.
    fileprivate func showMonthOf(_ day: Int32) {
        let d = LunarCalendar.shared.jdToDate(jd: day)
        monthY = d.year
        monthM = d.month
    }
}

/// Dải tuần (Thứ Hai đến Chủ nhật): số dương, số âm kèm chấm Hoàng/Hắc đạo, vạch sự kiện. Vuốt để sang tuần.
struct WeekStrip: View {
    let cells: [WeekCell]
    let selected: Int32
    let today: Int32
    let onSelect: (Int32) -> Void
    @Environment(\.tone) private var tone

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 0) {
                ForEach(cells, id: \.jd) { c in
                    let sel = c.jd == selected
                    Text(c.dow).font(sel ? LAType.metaStrong : LAType.meta)
                        .foregroundColor(sel ? tone.acc : (c.dow == "CN" ? LAColor.red : LAColor.ink3))
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            HStack(spacing: 4) {
                ForEach(cells, id: \.jd) { c in
                    DayCell(cell: c, selected: c.jd == selected, today: c.jd == today) { onSelect(c.jd) }
                }
            }
        }
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            if v.translation.width < -60 { onSelect(selected + 7) } else if v.translation.width > 60 { onSelect(selected - 7) }
        })
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Tuần trước") { onSelect(selected - 7) }
        .accessibilityAction(named: "Tuần sau") { onSelect(selected + 7) }
    }
}

/// Ô ngày của dải tuần, chép DayCell (CalendarStrip.kt): Hoàng đạo chấm vàng viền nâu, Hắc đạo vòng rỗng,
/// ngày thường không chấm; hôm nay viền màu nhấn, ngày đang chọn nền màu nhấn.
struct DayCell: View {
    let cell: WeekCell
    let selected: Bool
    let today: Bool
    var inMonth: Bool = true
    let action: () -> Void
    @Environment(\.tone) private var tone
    @ScaledMetric(relativeTo: .caption) private var dot: CGFloat = 7

    var body: some View {
        let onAcc = Color.white
        Button(action: action) {
            VStack(spacing: 0) {
                Text("\(cell.solarDay)").font(LAType.stripDay)
                    .foregroundColor(selected ? onAcc : (cell.isRed ? LAColor.red : LAColor.ink))
                HStack(spacing: 3) {
                    Text(cell.lunarLabel).font(cell.lunarBold || selected ? LAType.metaStrong : LAType.meta)
                        .foregroundColor(selected ? onAcc : (cell.lunarBold ? LAColor.lunar : LAColor.ink3))
                    if inMonth { deityDot(onAcc: onAcc).frame(width: min(dot, 9), height: min(dot, 9)) }
                }
                .lineLimit(1).minimumScaleFactor(0.8)
            }
            .opacity(inMonth || selected ? 1 : 0.34)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 52)
            .overlay(alignment: .top) {
                if cell.hasEvent && inMonth {
                    GeometryReader { g in
                        Capsule().fill(selected ? onAcc : LAColor.son)
                            .frame(width: g.size.width * 0.28, height: 3)
                            .frame(maxWidth: .infinity).padding(.top, 4)
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 14).fill(selected ? tone.accFill : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(today && !selected ? tone.acc : Color.clear, lineWidth: 1.5))
            .shadow(color: selected ? tone.accFill.opacity(0.4) : .clear, radius: 5, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(description)
        .accessibilityAddTraits(selected ? AccessibilityTraits([.isButton, .isSelected]) : AccessibilityTraits.isButton)
    }

    @ViewBuilder private func deityDot(onAcc: Color) -> some View {
        switch cell.tone {
        case 1:
            Circle().fill(LAColor.gold)
                .overlay(Circle().strokeBorder(selected ? onAcc : LAColor.goldEdge, lineWidth: 1.4))
        case -1:
            Circle().strokeBorder(selected ? onAcc.opacity(0.75) : LAColor.hac, lineWidth: 1.5)
        default:
            Color.clear
        }
    }

    private var description: String {
        var parts = ["\(cell.dow == "CN" ? "Chủ nhật" : "Thứ " + cell.dow.dropFirst()) ngày \(cell.solarDay)",
                     "âm lịch \(cell.lunarLabel.replacingOccurrences(of: "nh", with: " nhuận"))"]
        if cell.tone == 1 { parts.append("Hoàng đạo") } else if cell.tone == -1 { parts.append("Hắc đạo") }
        if cell.hasEvent { parts.append("có sự kiện") }
        if today { parts.insert("Hôm nay", at: 0) }
        return parts.joined(separator: ", ")
    }
}

/// Tờ lịch: nửa trái dương lịch, nửa phải âm lịch, chip, can chi, câu tục ngữ.
struct CalendarSheetView: View {
    let sheet: HomeSheet
    let onPrev: () -> Void
    let onNext: () -> Void
    @Environment(\.tone) private var tone

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 0) {
                half(caption: "Dương lịch", number: sheet.solarDay, color: sheet.dayOff ? LAColor.red : tone.solar,
                     lines: [sheet.weekday, sheet.solarMonthLine])
                Rectangle().fill(LAColor.line).frame(width: 1).padding(.vertical, 8)
                half(caption: "Âm lịch", number: sheet.lunarDay, color: LAColor.lunar,
                     lines: [sheet.lunarMonthName, sheet.lunarYearLine, sheet.lunarMonthLength])
            }
            HStack {
                RoundButton(symbol: "chevron.left", label: "Hôm trước", action: onPrev)
                Spacer()
                ChipsRow(chips: sheet.chips)
                Spacer()
                RoundButton(symbol: "chevron.right", label: "Ngày mai", action: onNext)
            }
            VStack(spacing: 2) {
                Text(sheet.canChiItems.prefix(2).joined(separator: " · "))
                    .font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(sheet.canChiItems.dropFirst(2).joined(separator: " · "))
                    .font(LAType.secondary).foregroundColor(LAColor.ink3)
            }
            .multilineTextAlignment(.center)
            Text(sheet.proverbQuoted ? "“\(sheet.proverb)”" : sheet.proverb)
                .font(sheet.proverbQuoted ? LAType.proverb : LAType.body)
                .foregroundColor(LAColor.ink3)
                .multilineTextAlignment(.center)
                .lineSpacing(LAType.spacing(16))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        // Dịp Tết: gáy tờ lịch son (như `bind` của tông Tết Android), cắt theo góc bo của tờ.
        .background(
            ZStack(alignment: .top) {
                LAColor.paper
                if sheet.tetMode { tone.accFill.frame(height: 5) }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
        )
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(LAColor.line, lineWidth: 1))
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            if v.translation.width < -60 { onNext() } else if v.translation.width > 60 { onPrev() }
        })
        .accessibilityAction(named: "Ngày trước", onPrev)
        .accessibilityAction(named: "Ngày sau", onNext)
    }

    private func half(caption: String, number: Int32, color: Color, lines: [String]) -> some View {
        VStack(spacing: 2) {
            Text(caption.uppercased()).font(LAType.labelStrong).kerning(0.3).foregroundColor(LAColor.ink3)
            Text("\(number)").font(LAType.dayNumber(64)).foregroundColor(color)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(lines[0]).font(LAType.emphasis).foregroundColor(color).multilineTextAlignment(.center)
            ForEach(lines.dropFirst(), id: \.self) { l in
                Text(l).font(LAType.secondary).foregroundColor(LAColor.ink3).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct ChipsRow: View {
    let chips: [SheetChip]
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { content }
            VStack(spacing: 6) { content }
        }
    }

    @ViewBuilder private var content: some View {
        ForEach(chips, id: \.label) { c in
            HStack(spacing: 6) {
                if c.tone != 0 {
                    // Hoàng đạo chấm đặc vàng; Hắc đạo vòng rỗng xám (như Home Android).
                    Circle()
                        .strokeBorder(c.tone > 0 ? LAColor.gold : LAColor.hac, lineWidth: c.tone > 0 ? 0 : 1.5)
                        .background(Circle().fill(c.tone > 0 ? LAColor.gold : Color.clear))
                        .frame(width: 8, height: 8)
                }
                Text(c.label).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(LAColor.chip))
        }
    }
}

struct RoundButton: View {
    let symbol: String
    let label: String
    let action: () -> Void
    @Environment(\.tone) private var tone
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundColor(tone.acc)
                .frame(width: 44, height: 44)
                .background(Circle().stroke(LAColor.control, lineWidth: 1))
        }
        .accessibilityLabel(label)
    }
}

/// Thẻ "ĐÁNH GIÁ NGÀY": 5 đoạn tô theo mức (không hiện số điểm), tiêu đề, lý do, lời khuyên.
struct GradeCard: View {
    let sheet: HomeSheet
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ĐÁNH GIÁ NGÀY").font(LAType.labelStrong).kerning(0.3).foregroundColor(LAColor.ink3)
            HStack(spacing: 12) {
                HStack(spacing: 3) {
                    ForEach(0..<5, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(i < Int(sheet.gradeSegments) ? LAColor.grade(sheet.gradeLevel) : LAColor.line)
                            .frame(width: 10, height: 18)
                    }
                }
                .accessibilityHidden(true)
                Text(sheet.gradeTitle).font(LAType.title).foregroundColor(LAColor.ink)
            }
            Text(sheet.reason).font(LAType.secondary).foregroundColor(LAColor.ink2)
                .lineSpacing(LAType.spacing(15)).fixedSize(horizontal: false, vertical: true)
            Text(sheet.advice).font(LAType.label.italic()).foregroundColor(LAColor.ink3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}

/// Tiêu đề thẻ (SectionTitle Android): chữ 19 đậm, phần phụ bên phải; chữ lớn thì phần phụ xuống dòng.
struct SectionTitle: View {
    let text: String
    var trailing: String? = nil
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let title = Text(text).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
        if dts >= .xxxLarge {
            VStack(alignment: .leading, spacing: 2) {
                title
                if let t = trailing { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2) }
            }
        } else {
            HStack(alignment: .firstTextBaseline) {
                title
                Spacer(minLength: 8)
                if let t = trailing { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2) }
            }
        }
    }
}

/// Thẻ giờ hoàng đạo, chép HoursCard (HomeCards.kt): luôn đủ 6 giờ; giờ đã qua chỉ viền mảnh, chữ mờ;
/// một ô nổi bật duy nhất (hiện tại, hoặc kế tiếp khi giờ này không phải giờ hoàng đạo).
struct HoursCard: View {
    let sheet: HomeSheet
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let cols = dts >= .xxxLarge ? 2 : 3
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Giờ hoàng đạo", trailing: sheet.hoursNote)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: cols), spacing: 8) {
                ForEach(sheet.hours, id: \.name) { HourCell(hour: $0) }
            }
            if let n = sheet.hoursNowNote {
                Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
        }
        .card()
    }
}

struct HourCell: View {
    let hour: SheetHour
    @Environment(\.tone) private var tone
    private let nextBorder = LAColor.dyn(0xA07A26, 0xC9A04A)

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        let (tagColor, nameColor): (Color, Color) = {
            switch hour.state {
            case 0: return (tone.acc, tone.acc)
            case 1: return (nextBorder, LAColor.lunar)
            case -1: return (LAColor.ink3, LAColor.ink3)
            default: return (LAColor.ink3, LAColor.lunar)
            }
        }()
        VStack(alignment: .leading, spacing: 1) {
            Text(hour.tag).font(LAType.labelStrong).foregroundColor(tagColor).lineLimit(1)
            Text(hour.name).font(LAType.title).foregroundColor(nameColor)
            Text(hour.range).font(LAType.secondary).foregroundColor(hour.state == -1 ? LAColor.ink3 : LAColor.ink2)
                .lineLimit(1).minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(shape.fill(background))
        .overlay(shape.strokeBorder(border, lineWidth: hour.state == -1 ? 1 : 2))
        .opacity(hour.state == -1 ? 0.7 : 1)
        .accessibilityElement(children: .combine)
    }

    private var background: Color {
        switch hour.state {
        case 0: return tone.accContainer
        case 1: return hour.strong ? LAColor.paper : LAColor.paper2
        case -1: return .clear
        default: return LAColor.paper2
        }
    }

    private var border: Color {
        switch hour.state {
        case 0: return tone.acc
        case 1: return hour.strong ? nextBorder : .clear
        case -1: return LAColor.line
        default: return .clear
        }
    }
}

/// Thẻ "Hôm nay nên làm gì", chép NenKyCard (HomeCards.kt) cho người chưa khai năm sinh:
/// Nên (hoặc Tạm được), Kỵ kèm lý do, Việc nhà, Tuổi xung. Chữ lớn: nhãn nằm trên, mỗi việc một dòng.
struct NenKyCard: View {
    let sheet: HomeSheet
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let large = dts >= .xxxLarge
        let sep = large ? "\n" : ", "
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: sheet.isToday ? "Hôm nay nên làm gì" : "Ngày này nên làm gì")
            if !sheet.nen.isEmpty {
                row(sheet.nenGood ? "Nên" : "Tạm được", sheet.nenGood ? LAColor.acc : LAColor.ink2,
                    sheet.nen.joined(separator: sep), sheet.nenGood ? nil : "Việc lớn chưa có ngày Tốt hôm nay.", large)
            }
            if !sheet.ky.isEmpty {
                row("Kỵ", LAColor.red, sheet.ky.joined(separator: sep),
                    sheet.kyReason.map { "Vì " + $0.prefix(1).lowercased() + $0.dropFirst() }, large)
            }
            if !sheet.chores.isEmpty { row("Việc nhà", LAColor.ink2, sheet.chores, nil, large) }
            row("Tuổi xung", LAColor.ink2, sheet.xung.joined(separator: ", "), nil, large)
        }
        .card()
    }

    @ViewBuilder
    private func row(_ label: String, _ color: Color, _ text: String, _ note: String?, _ large: Bool) -> some View {
        let body = VStack(alignment: .leading, spacing: 2) {
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            if let n = note {
                Text(n).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
        }
        Group {
            if large {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(LAType.secondaryStrong).foregroundColor(color)
                    body
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(label).font(LAType.secondaryStrong).foregroundColor(color).frame(width: 76, alignment: .leading)
                    body.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private extension View {
    func card() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(LAColor.line, lineWidth: 1))
    }
}
