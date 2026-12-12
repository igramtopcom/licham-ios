import SwiftUI
import LichAmCore

/// Trang chủ (tab Lịch): lời chào, dải tuần, tờ lịch, đánh giá ngày, giờ hoàng đạo, "Hôm nay nên làm gì".
/// Mọi chữ lấy từ lõi (`HomeSheets`, core/home), cùng nguồn với Trang chủ Android.
struct HomeView: View {
    @State private var todayJd: Int32 = AppZone.todayJd()
    @AppStorage("abroadSeenZone") private var abroadSeen = ""
    /// Ảnh chụp CI (máy chạy giờ UTC) chỉ hiện thẻ khi xin rõ bằng qa_abroad.
    private var abroadShown: Bool {
        let d = UserDefaults.standard
        if d.string(forKey: "qa_date") != nil { return d.string(forKey: "qa_abroad") == "YES" }
        return AppZone.abroad && !AppZone.vnTime && abroadSeen != TimeZone.current.identifier
    }
    @State private var jd: Int32 = AppZone.todayJd()
    /// Lịch tháng đang mở và tháng đang xem (năm, tháng dương).
    @State private var expanded = UserDefaults.standard.string(forKey: "qa_month") == "open"
    @State private var monthY: Int32 = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd()).year
    @State private var monthM: Int32 = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd()).month
    /// Chi tiết ngày đang mở (đẩy lên trên Trang chủ). Bản thử mở sẵn qua `-qa_detail open`.
    @State private var showDetail = UserDefaults.standard.string(forKey: "qa_detail") == "open"
    /// Hỏi Thầy từ thẻ Trang chủ: câu hỏi gửi ngay khi mở màn Thầy.
    @State private var thayQ = ""
    @State private var showThay = false
    @State private var showTuViNam = false
    @State private var showQue = false
    /// Ngày mở từ widget (licham://day/<jd>): Chi tiết ngày riêng, không đổi tờ lịch đang xem.
    @State private var openJd: Int32 = 0
    @State private var showOpen = false
    @State private var goCode = ""
    @State private var showGo = false
    @State private var askBirth = false
    @State private var addingEvent = false
    @State private var backup = false
    @State private var eveReading: PrayerOpen?
    @ObservedObject private var events = EventStore.shared
    @ObservedObject private var profile = ProfileStore.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dts

    private var sheet: HomeSheet { HomeSheets.shared.of(jd: jd, todayJd: todayJd, hour: AppZone.hour()) }

    var body: some View {
        let s = sheet
        let tone: Tone = s.tetMode ? .tet : .normal
        NavigationStack {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header(s)
                if expanded {
                    MonthGridView(year: monthY, month: monthM, selected: jd, today: todayJd,
                                  onSelect: { jd = $0 }, onMonth: { y, m in monthY = y; monthM = m },
                                  onClose: { withAnimation(.easeInOut(duration: 0.24)) { expanded = false } },
                                  birthYear: profile.birthYear, onPick: { code in goCode = "pick:" + code; showGo = true })
                } else {
                    WeekStrip(cells: s.week, selected: jd, today: todayJd, onSelect: { jd = $0 })
                }
                GridHandle(open: expanded) {
                    if !expanded { showMonthOf(jd) }
                    withAnimation(.easeInOut(duration: 0.24)) { expanded.toggle() }
                }
                TearableSheet(sheet: s, onPrev: { jd -= 1 }, onNext: { jd += 1 }, onDetail: { showDetail = true })
                    .padding(.top, 4)
                    .id("sheet")
                if !s.isToday {
                    Button { jd = todayJd } label: {
                        Text("Về hôm nay").font(LAType.labelStrong).foregroundColor(tone.acc)
                            .frame(minHeight: 44)
                    }
                    .frame(maxWidth: .infinity)
                }
                if s.isToday, let g = HomeExtras.shared.greeting(jd: jd) { HolidayGreetingCardView(g: g).id("greet") }
                ForEach(HomeExtras.shared.gioOn(mine: events.events, jd: jd), id: \.self) { g in
                    HomeGioCard(row: g, jd: jd, today: s.isToday).id("gio")
                }
                if let le = s.le { LeCardView(le: le, jd: jd).id("le") }
                // Sổ Tết (tháng Chạp đến Rằm tháng Giêng, chỉ hôm nay): một dòng tiến độ; ngày có thẻ cúng lễ thì không nhắc lại việc.
                if s.isToday && TetBookUi.shared.stripYear(today: jd) != nil {
                    HomeTetStrip(today: jd, compact: s.le != nil) { goCode = "sotet"; showGo = true }.id("sotet")
                }
                // Ở ngoài Việt Nam: thẻ một lần (mỗi múi giờ) giải thích ngày âm theo Việt Nam, giờ theo nơi ở; tối trước giỗ thì báo Việt Nam đã sang ngày giỗ.
                if s.isToday && abroadShown { AbroadCardView { abroadSeen = TimeZone.current.identifier }.id("abroad") }
                if s.isToday && AppZone.abroad && !AppZone.vnTime {
                    ForEach(AbroadText.shared.gioEveLines(events: events.events, today: jd, vnJd: AbroadCardView.vnTodayJd()), id: \.self) { t in
                        Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading).card()
                    }
                }
                if let eve = s.eve {
                    let first: String? = DayDetailText.shared.prayers(jd: jd + 1)?.items.first?.a
                    let open: (() -> Void)? = first.map { id in { eveReading = PrayerOpen(id: id, tab: 0) } }
                    EveCardView(eve: eve, onOpen: open).id("eve")
                }
                // Quẻ hôm nay: ngày Tết, rằm, mùng 1, ngày lễ thì đặt cao (ngay sau thẻ lễ), ngày thường đặt sau Nên / Kỵ (như Android).
                if queUp(s) { HomeQueCard(tet: s.tetMode, lunarDay: lunarDay, onOpen: { showQue = true }).id("que") }
                HomeShortcutsRow(tet: s.tetMode) { k in
                    if k == "tien-ich" { NotificationCenter.default.post(name: .openTab, object: 2) } else { goCode = k; showGo = true }
                }
                .id("shortcuts")
                if let ty = tuViYear(s) {
                    HomeTuViYearCard(lunarYear: ty) { showTuViNam = true }.id("tuvinam")
                }
                if let x = HomeExtras.shared.xuatHanhOf(jd: jd, todayJd: todayJd, hour: AppZone.hour()) { XuatHanhCardView(x: x).id("xuat") }
                HoursCard(sheet: s)
                NenKyCard(sheet: s).id("nenky")
                if s.isToday && !queUp(s) { HomeQueCard(tet: s.tetMode, lunarDay: lunarDay, onOpen: { showQue = true }).id("que") }
                HomeAskCard(sheet: s) { q in thayQ = q; showThay = true }.id("ask")
                if profile.birthYear == nil && !s.tetMode { HomeGuestCard(onEnter: { askBirth = true }, onBackup: { backup = true }).id("guest") }
                UpcomingCardView(rows: HomeCache.upcoming(todayJd, events.events), fromToday: !s.isToday, onAdd: { addingEvent = true }).id("upcoming")
                if !s.tetMode {
                    ChartCardView(chart: HomeCache.chart(todayJd), onPick: { code in goCode = "pick:" + code; showGo = true }) { d in
                        jd = d
                        withAnimation { proxy.scrollTo("sheet", anchor: .top) }
                    }
                    .id("chart")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .onAppear {
            // Chỉ cho ảnh chụp kiểm thử (CI): -qa_scroll nenky (cuối trang), le, eve (thẻ cúng lễ, thẻ hôm trước).
            if let target = UserDefaults.standard.string(forKey: "qa_scroll"), !target.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    proxy.scrollTo(target, anchor: target == "nenky" || target == "sheet" ? .bottom : .center)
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
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showDetail) { DayDetailView(jd: jd, todayJd: todayJd) }
        .navigationDestination(isPresented: $showThay) { ThayView(initial: thayQ) }
        .navigationDestination(isPresented: $showQue) { GieoQueView() }
        .navigationDestination(isPresented: $showOpen) { DayDetailView(jd: openJd, todayJd: todayJd) }
        .navigationDestination(isPresented: $showGo) {
            switch goCode {
            case "xuat-hanh": PickDaysView(purpose: Purpose.xuatHanh)
            case "la-so": LaSoView()
            case "van-khan": VanKhanView()
            case "sotet": SoTetView()
            case let c where c.hasPrefix("pick:"): PickDaysView(purpose: Purpose.companion.ofCode(code: String(c.dropFirst(5))))
            default: PickDaysView(purpose: Purpose.totXauChung)
            }
        }
        .sheet(isPresented: $askBirth) { EditProfileSheet() }
        .sheet(isPresented: $addingEvent) { EventEditSheet(initial: nil, preset: nil, presetJd: nil) { events.save($0) } }
        .sheet(isPresented: $backup) { NavigationStack { DataView() } }
        .sheet(item: $eveReading) { r in PrayerSheet(id: r.id, jd: jd + 1, tab: r.tab) }
        .navigationDestination(isPresented: $showTuViNam) { TuViNamView(year: tuViYear(s).map { Int($0) }) }
        }
        .environment(\.tone, tone)
        .tint(tone.acc)
        // Ngày đang chọn đổi (vuốt tờ lịch, Về hôm nay…): lịch tháng đang mở theo về tháng đó.
        .onChange(of: jd) { if expanded { showMonthOf($0) } }
        .onReceive(NotificationCenter.default.publisher(for: .openDay)) { n in
            guard let j = n.object as? Int32 else { return }
            showDetail = false; showOpen = false
            openJd = j
            DispatchQueue.main.async { showOpen = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openMonth)) { _ in
            showDetail = false; showOpen = false
            jd = todayJd; showMonthOf(todayJd); expanded = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .zoneChanged)) { _ in
            let t = AppZone.todayJd()
            if t != todayJd { if jd == todayJd { jd = t }; todayJd = t }
        }
        .onChange(of: scenePhase) { phase in
            // Mở lại app sau nửa đêm: "hôm nay" đổi theo giờ máy.
            guard phase == .active else { return }
            let t = AppZone.todayJd()
            if t != todayJd { if jd == todayJd { jd = t }; todayJd = t }
            // Hẹn lại nhắc ngày lễ (cửa sổ 60 ngày trượt theo ngày), cập nhật quyền thông báo.
            HolidayReminderStore.shared.refreshAuth()
            HolidayReminderStore.shared.sync()
            EventStore.shared.sync()
            TetBookStore.shared.sync()
        }
    }
}

extension HomeView {
    fileprivate var lunarDay: Int { Int(LunarCalendar.shared.jdToLunar(dayNumber: jd, timeZone: 7.0).day) }

    fileprivate func queUp(_ s: HomeSheet) -> Bool { s.isToday && (s.tetMode || lunarDay == 1 || lunarDay == 15 || s.le != nil) }

    /// Tháng Chạp và nửa đầu tháng Giêng (không nhuận), xem hôm nay: năm âm cần xem tử vi (tháng Chạp thì năm tới).
    fileprivate func tuViYear(_ s: HomeSheet) -> Int32? {
        guard s.isToday else { return nil }
        let l = LunarCalendar.shared.jdToLunar(dayNumber: jd, timeZone: 7.0)
        if l.isLeap { return nil }
        if l.month == 12 { return l.year + 1 }
        if l.month == 1 && l.day <= 15 { return l.year }
        return nil
    }

    /// Lời chào và nút viên "Tháng 12 ⌄" mở lịch tháng (chữ lớn: nút xuống dòng riêng).
    @ViewBuilder fileprivate func header(_ s: HomeSheet) -> some View {
        let greeting = Text(s.greeting).font(LAType.greeting).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
        let pill = MonthPill(month: expanded ? monthM : LunarCalendar.shared.jdToDate(jd: jd).month, open: expanded) {
            if !expanded { showMonthOf(jd) }
            withAnimation(.easeInOut(duration: 0.24)) { expanded.toggle() }
        }
        if dts >= .xxxLarge {
            VStack(alignment: .leading, spacing: 10) { greeting; pill }.padding(.top, 8)
        } else {
            HStack(alignment: .center) { greeting; Spacer(minLength: 8); pill }.padding(.top, 8)
        }
    }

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
    /// Ngày đang tô ở "Tô ngày tốt" của lịch tháng; [markLunar] việc thờ cúng (nền vàng nhạt, viền nâu đồng).
    var marked: Bool = false
    var markLunar: Bool = false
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
            .background(RoundedRectangle(cornerRadius: 14).fill(selected ? tone.accFill : marked ? (markLunar ? LAColor.gold.opacity(0.2) : tone.accContainer) : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(today && !selected ? tone.acc : marked && !selected ? (markLunar ? LAColor.nextBorder : LAColor.accLine) : Color.clear, lineWidth: 1.5))
            .shadow(color: selected ? tone.accFill.opacity(0.4) : .clear, radius: 5, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(description + (marked ? ", ngày tốt đang tô" : ""))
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

/// Nút viên chọn tháng ở đầu trang (MonthChip Android): nền giấy viền mảnh; đang mở lịch tháng thì nền màu nhấn nhạt, mũi tên lên.
struct MonthPill: View {
    let month: Int32
    let open: Bool
    let action: () -> Void
    @Environment(\.tone) private var tone
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text("Tháng \(month)").font(LAType.emphasis).foregroundColor(LAColor.ink)
                Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink2)
            }
            .padding(.horizontal, 18)
            .frame(minHeight: 48)
            .background(Capsule().fill(open ? tone.accContainer : LAColor.paper))
            .overlay(Capsule().stroke(open ? Color.clear : LAColor.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(open ? "Đóng lịch tháng" : "Mở lịch tháng \(month)")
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

extension View {
    /// Thẻ phụ (SectionCard Android): nền giấy, bo 16, không viền; bản sáng có bóng nâu rất nhẹ, bản tối không bóng.
    func card() -> some View { modifier(CardStyle()) }
}

private struct CardStyle: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper)
                    .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
            )
    }
}

/// Thẻ chỉ phụ thuộc hôm nay (Sắp tới, Ngày tốt 2 tuần tới): tính một lần mỗi ngày, không tính lại mỗi lần đổi ngày xem.
enum HomeCache {
    private static var upcomingCache: (Int32, [UserEvent], [UpcomingRow])?
    private static var chartCache: (Int32, ChartView)?

    /// Ngày lễ sắp tới gộp sự kiện của bạn; tính lại khi đổi ngày hoặc danh sách sự kiện đổi.
    static func upcoming(_ today: Int32, _ mine: [UserEvent]) -> [UpcomingRow] {
        if let c = upcomingCache, c.0 == today, c.1 == mine { return c.2 }
        let v = HomeExtras.shared.upcomingAll(todayJd: today, mine: mine)
        upcomingCache = (today, mine, v)
        return v
    }

    static func chart(_ today: Int32) -> ChartView {
        if let c = chartCache, c.0 == today { return c.1 }
        let v = HomeChart.shared.ofYear(todayJd: today, birthYear: 0)
        chartCache = (today, v)
        return v
    }
}
