import SwiftUI
import UserNotifications
import LichAmCore

/// Sổ Tết dùng lại mỗi năm (TetBookStore Android): việc đã làm theo từng năm, việc nhà không làm theo năm gần nhất, công tắc nhắc.
final class TetBookStore: ObservableObject {
    static let shared = TetBookStore()
    private let d = UserDefaults.standard
    @Published private(set) var version = 0

    func done(_ y: Int) -> Set<String> { Set(d.stringArray(forKey: "tetbook.done.\(y)") ?? []) }

    /// Năm mới chưa chỉnh gì thì theo năm gần nhất trước đó (nhà không buôn bán thì năm nào cũng ẩn việc mở hàng).
    func hidden(_ y: Int) -> Set<String> {
        if let a = d.stringArray(forKey: "tetbook.hidden.\(y)") { return Set(a) }
        for k in 1...10 { if let a = d.stringArray(forKey: "tetbook.hidden.\(y - k)") { return Set(a) } }
        return []
    }

    /// Các năm trước đã dùng sổ, mới nhất trước: (năm âm, số việc đã làm).
    func pastYears(_ y: Int) -> [(Int, Int)] {
        (1...10).map { y - $0 }.compactMap { yy in let n = done(yy).count; return n > 0 ? (yy, n) : nil }
    }

    func setDone(_ y: Int, _ id: String, _ on: Bool) {
        var s = done(y); if on { s.insert(id) } else { s.remove(id) }
        d.set(s.sorted(), forKey: "tetbook.done.\(y)"); version += 1
    }

    func setHidden(_ y: Int, _ id: String, _ on: Bool) {
        var s = hidden(y); if on { s.insert(id) } else { s.remove(id) }
        d.set(s.sorted(), forKey: "tetbook.hidden.\(y)"); version += 1; sync()
    }

    /// Ở nước ngoài: nhắc giao thừa theo giờ Việt Nam (true) hay nửa đêm nơi ở (false); nil là chưa chọn.
    var gtVn: Bool? { d.object(forKey: "tetbook.gtVn") as? Bool }
    func setGtVn(_ v: Bool) { d.set(v, forKey: "tetbook.gtVn"); version += 1; sync() }

    /// Chưa chọn lần nào: bật sẵn cho người đã nhận nhắc Rằm / Mùng 1 và cho phép thông báo.
    var remind: Bool {
        if let v = d.object(forKey: "tetbook.remind") as? Bool { return v }
        let h = HolidayReminderStore.shared
        return (h.ram || h.mungMot) && h.authorized
    }

    func setRemind(_ v: Bool) {
        d.set(v, forKey: "tetbook.remind"); version += 1
        if v {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
                DispatchQueue.main.async { self.sync() }
            }
        } else { sync() }
    }

    /// Tuổi gia chủ: người đã chọn ở Tuổi xông đất, không thì năm sinh của người dùng; 0 là chưa có.
    static func host() -> Int {
        let h = UserDefaults.standard.integer(forKey: "tuoi.host")
        return h > 0 ? h : (ProfileStore.shared.birthYear ?? 0)
    }

    /// Hẹn lại nhắc việc Tết ("tet:…"): tối đa một lần mỗi ngày; dịp đã có nhắc ngày lễ (Ông Táo, Rằm Giêng) thì bỏ.
    func sync() {
        let c = UNUserNotificationCenter.current()
        let on = remind
        let today = AppZone.todayJd()
        let ui = TetBookUi.shared
        let year = ui.upcomingYear(today: today)
        let p = ProfileStore.shared
        let notes = on ? ui.notes(year: year, birthYear: Int32(p.birthYear ?? 0), female: p.female ?? false, today: today, host: Int32(Self.host())) : []
        let h = HolidayReminderStore.shared
        let holidayJds = Set(HolidayReminders.shared.planOf(todayJd: today, on: h.on, off: h.off, ram: h.ram, mungMot: h.mungMot, at: h.at).map { $0.notifyJd + 1 })
        c.getPendingNotificationRequests { pending in
            c.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("tet:") })
            let now = Date()
            for n in notes where !holidayJds.contains(n.eventJd) && n.jd >= today {
                // Ở nước ngoài: giao thừa nhắc theo mốc đã chọn (giờ Việt Nam hay nửa đêm ở đây).
                let gt = n.key == "giaothua" ? GiaoThuaAbroad.note(eve: n.eventJd, vn: self.gtVn) : nil
                let jd = gt?.jd ?? n.jd
                let minutes = gt?.minutes ?? Int(n.minutes)
                let s = LunarCalendar.shared.jdToDate(jd: jd)
                var dc = DateComponents()
                dc.year = Int(s.year); dc.month = Int(s.month); dc.day = Int(s.day)
                dc.hour = minutes / 60; dc.minute = minutes % 60
                dc.timeZone = AppZone.zone
                guard let when = AppZone.calendar.date(from: dc), when > now else { continue }
                let content = UNMutableNotificationContent()
                content.title = gt?.title ?? n.title
                content.body = gt?.body ?? n.text
                content.sound = .default
                content.userInfo = ["tool": "sotet"]
                c.add(UNNotificationRequest(identifier: "tet:\(n.key)@\(year)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: false)))
            }
        }
    }
}

/// Nét và sắc nhấn của họa tiết (Ink trong FestivalMotifs Android): một màu nét nâu đồng (tối: vàng kim), sắc nhấn pha vào giấy.
private struct MotifInk {
    let dark: Bool
    var line: Color { dark ? Color(hex: 0xE6C27A).opacity(0.60) : Color(hex: 0x6E4F0E).opacity(0.62) }
    var sub: Color { dark ? Color(hex: 0xE6C27A).opacity(0.38) : Color(hex: 0x6E4F0E).opacity(0.40) }
    func accent(_ c: UInt32, _ amount: Double) -> Color {
        let paper: UInt32 = dark ? 0x1F1D19 : 0xFFFDF8
        return dark ? Self.mix(paper, Self.mixU(c, 0xFFFFFF, 0.40), amount + 0.18) : Self.mix(paper, c, amount)
    }
    static func mixU(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        func ch(_ v: UInt32, _ s: UInt32) -> Double { Double((v >> s) & 0xFF) }
        var out: UInt32 = 0
        for s in [UInt32(16), 8, 0] { out |= UInt32((ch(a, s) + (ch(b, s) - ch(a, s)) * t).rounded()) << s }
        return out
    }
    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> Color { Color(hex: mixU(a, b, t)) }
}

/// Sổ Tết (TetBookPage Android): bìa sơn mài son với ấn con giáp, ba chặng mở đầu bằng câu ca dao, mỗi việc một tờ lịch nhỏ
/// (chạm để đánh dấu đã làm); việc nhà không làm để riêng cuối sổ; các năm trước.
struct SoTetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var store = TetBookStore.shared
    @ObservedObject private var profile = ProfileStore.shared
    @State private var showHidden: Bool
    @State private var opened: [Int: Bool] = [:]
    @State private var prayer: VkOpen?
    @State private var route = ""
    @State private var going = false
    @State private var soon = false
    @State private var remindOn = TetBookStore.shared.remind

    private let ui = TetBookUi.shared
    private let a = TuAcc.thoCung
    private static let d = UserDefaults.standard

    init() {
        _showHidden = State(initialValue: Self.d.string(forKey: "qa_sotet_at") == "hidden")
    }

    private var today: Int32 { AppZone.todayJd() }
    private var son: Color { scheme == .dark ? Color(hex: 0x7A2A20) : Color(hex: 0x9E3024) }

    var body: some View {
        let year = ui.upcomingYear(today: today)
        let tasks = ui.tasks(year: year)
        let _ = store.version
        let done = store.done(Int(year))
        let hidden = store.hidden(Int(year))
        let visible = tasks.filter { !hidden.contains($0.id) }
        let focus = ui.todayTask(tasks: tasks, today: today, done: done, hidden: hidden)
        let host = TetBookStore.host()
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    cover(year: year, tasks: tasks, done: done, hidden: hidden, visible: visible, host: host)
                    Text(ui.LEAD).font(LAType.label).foregroundColor(LAColor.ink3).padding(.horizontal, 4)
                        .fixedSize(horizontal: false, vertical: true)
                    remindCard(year: year)
                    ForEach(ui.STAGES, id: \.code) { st in
                        let list = visible.filter { $0.stage == st.code }
                        if !list.isEmpty {
                            stagePaper(st, list: list, year: year, done: done, focus: focus, host: host).id("qa-s\(st.code)")
                        }
                    }
                    let hiddenTasks = tasks.filter { hidden.contains($0.id) }
                    if !hiddenTasks.isEmpty { hiddenPaper(hiddenTasks, year: year).id("qa-hidden") }
                    let past = store.pastYears(Int(year))
                    if !past.isEmpty { pastPaper(past) }
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            }
            .onAppear {
                if let at = Self.d.string(forKey: "qa_sotet_at"), !at.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("qa-" + at, anchor: .top) }
                }
            } }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, HubTone.thoCung.tone)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $prayer) { r in PrayerSheet(id: r.id, jd: r.jd, tab: 0) }
        .navigationDestination(isPresented: $going) { destination }
        .alert("Công cụ này sắp có trên iPhone", isPresented: $soon) { Button("Đã hiểu", role: .cancel) {} } message: {
            Text("Công cụ này đã có trên Android và đang được làm cho iPhone.")
        }
    }

    @ViewBuilder private var destination: some View {
        if route == "xongdat" { XongDatView() }
        else if route == "gieoque" { GieoQueView() }
        else if route.hasPrefix("day:"), let jd = Int32(route.dropFirst(4)) { DayDetailView(jd: jd, todayJd: AppZone.todayJd()) }
        else if route.hasPrefix("pick:") { PickDaysView(purpose: Purpose.companion.ofCode(code: String(route.dropFirst(5)))) }
        else { EmptyView() }
    }

    private func go(_ r: String) { route = r; going = true }

    private var header: some View {
        HStack(spacing: 4) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.ink)
                    .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
            }
            .buttonStyle(.plain).accessibilityLabel("Quay lại")
            Text("Sổ Tết").font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1)
                .frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8).frame(minHeight: 60)
    }

    // MARK: - Bìa

    private func cover(year: Int32, tasks: [TetBookUi.Task], done: Set<String>, hidden: Set<String>, visible: [TetBookUi.Task], host: Int) -> some View {
        let n = visible.filter { done.contains($0.id) }.count
        let total = visible.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SỔ TẾT NHÀ MÌNH").font(LAType.caps).tracking(1.2).foregroundColor(HubGold)
                    Text(ui.coverTitle(y: year)).font(LAType.coverTitle).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                    if let day = ui.coverDay(year: year) {
                        Text(day).font(LAType.secondary).foregroundColor(HubCream.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
                LacquerSeal(fill: son, size: 68) {
                    ZodiacGlyph(index: Int(ui.chiIndex(y: year)), gilt: HubGold, fill: son).frame(width: 40, height: 40)
                }
                .accessibilityElement().accessibilityLabel("Năm \(ui.chiLabel(y: year))")
            }
            Text(ui.coverLine(tasks: tasks, today: today, done: done, hidden: hidden)).font(LAType.bodyStrong).foregroundColor(HubCream)
                .fixedSize(horizontal: false, vertical: true)
            if n > 0 && total > 0 {
                Text("Đã làm \(n)/\(total) việc").font(LAType.secondary).foregroundColor(HubCream.opacity(0.8))
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(HubCream.opacity(0.22))
                        Capsule().fill(HubGold).frame(width: g.size.width * CGFloat(n) / CGFloat(total))
                    }
                }
                .frame(height: 3)
            }
            TetShareButton(year: year, host: host > 0 ? host : nil, today: today).padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LacquerBackground(fill: son, corner: 24, clouds: false)
                .overlay(Canvas { ctx, size in sprig(&ctx, size) }.allowsHitTesting(false))
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.12), radius: 3, y: 2)
    }

    /// Cành đào nhỏ góc dưới bên phải bìa: nét nâu trầm, hoa hồng đất nhạt, không đè chữ.
    private func sprig(_ ctx: inout GraphicsContext, _ size: CGSize) {
        let stem = Color(hex: 0x3E1A12).opacity(0.55)
        let petal = Color(hex: 0xF2B6B0).opacity(0.55)
        let heart = Color(hex: 0xE8BE5A).opacity(0.8)
        let o = CGPoint(x: size.width - 8, y: size.height - 8)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: o.x - x, y: o.y - y) }
        var path = Path()
        path.move(to: p(0, 10)); path.addCurve(to: p(64, 44), control1: p(24, 14), control2: p(46, 26))
        ctx.stroke(path, with: .color(stem), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        var twig = Path(); twig.move(to: p(34, 20)); twig.addLine(to: p(40, 6))
        ctx.stroke(twig, with: .color(stem), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        SheetMotifs.blossom(&ctx, p(44, 30), 8, 10, petal, heart, 1)
        SheetMotifs.blossom(&ctx, p(40, 6), 6, -20, petal, heart, 1)
        SheetMotifs.blossom(&ctx, p(66, 46), 5.5, 24, petal, heart, 1)
    }

    // MARK: - Nhắc

    private func remindCard(year: Int32) -> some View {
        SoPaper {
            Toggle(isOn: Binding(get: { remindOn }, set: { v in remindOn = v; store.setRemind(v) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nhắc nhà mình các việc Tết").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    Text(ui.remindSub(year: year)).font(LAType.secondary).foregroundColor(LAColor.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(a.fill)
        }
    }

    // MARK: - Chặng

    private func stagePaper(_ st: TetBookUi.Stage, list: [TetBookUi.Task], year: Int32, done: Set<String>, focus: TetBookUi.Task?, host: Int) -> some View {
        let range = ui.stageRange(year: year, stage: st.code)
        let over = range.count == 2 && today > range[1].int32Value
        let isOpen = opened[Int(st.code)] ?? !over
        return SoPaper(spacing: 10) {
            HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(st.ordinalName.uppercased()).font(LAType.labelStrong).tracking(1).foregroundColor(a.acc)
                        Text(st.label).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text(over ? ui.overText(doneCount: Int32(list.filter { done.contains($0.id) }.count)) : (ui.stageText(year: year, stage: st.code) ?? ""))
                            .font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                    Spacer(minLength: 8)
                    if over {
                        Image(systemName: isOpen ? "chevron.up" : "chevron.down").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.ink3)
                    } else {
                        StageMotif(stage: Int(st.code)).frame(width: 84, height: 56)
                    }
            }
            .contentShape(Rectangle())
            .onTapGesture { if over { withAnimation(.easeInOut(duration: 0.2)) { opened[Int(st.code)] = !isOpen } } }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(over ? .isButton : [])
            if isOpen {
                HStack(spacing: 10) {
                    Rectangle().fill(LAColor.gold.opacity(0.7)).frame(width: 2)
                    Text(st.verse).font(LAType.secondary.italic()).foregroundColor(LAColor.ink2)
                }
                .fixedSize(horizontal: false, vertical: true).padding(.vertical, 2)
                Rectangle().fill(LAColor.line).frame(height: 1)
                ForEach(list, id: \.id) { t in
                    taskRow(t, year: year, isDone: done.contains(t.id), focus: t.id == focus?.id, host: host)
                }
            }
        }
    }

    private func taskRow(_ t: TetBookUi.Task, year: Int32, isDone: Bool, focus: Bool, host: Int) -> some View {
        let past = today > t.to
        return HStack(alignment: .top, spacing: 12) {
            DateTile(day: Int(ui.tileDay(t: t)), month: ui.tileMonth(t: t), isDone: isDone, focus: focus && !isDone, son: son) {
                store.setDone(Int(year), t.id, !isDone)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top, spacing: 4) {
                    Text(t.title).font(LAType.bodyStrong).strikethrough(isDone).foregroundColor(isDone ? LAColor.ink3 : LAColor.ink)
                        .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                    if !isDone && !past {
                        Menu {
                            Button("Nhà mình không làm việc này") { store.setHidden(Int(year), t.id, true) }
                        } label: {
                            Image(systemName: "ellipsis").font(.system(size: 15, weight: .bold)).foregroundColor(LAColor.ink3)
                                .frame(width: 36, height: 24).contentShape(Rectangle())
                        }
                        .accessibilityLabel("Tùy chọn việc này")
                    }
                }
                if isDone {
                    Text("Đã làm").font(LAType.label).foregroundColor(LAColor.ink3)
                } else {
                    Text((focus ? "Hôm nay · " : "") + t.whenText + (past ? " · đã qua" : ""))
                        .font(focus ? LAType.secondaryStrong : LAType.secondary).foregroundColor(focus ? a.acc : LAColor.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                    if !past { taskDetail(t, year: year, host: host) }
                }
            }
            .padding(.top, 4)
        }
        .padding(.top, 6)
    }

    @ViewBuilder private func taskDetail(_ t: TetBookUi.Task, year: Int32, host: Int) -> some View {
        Text(t.hint).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        if let f = t.forSome { Text("Thường \(f) mới làm").font(LAType.label).foregroundColor(LAColor.ink3) }
        if t.id == "taomo", let l = ui.hoangDaoLine(t: t) {
            Text(l).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        if t.id == "giaothua", let l = GiaoThuaAbroad.lines(eve: t.from) {
            Text(l.0).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            Text(l.1).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            let vn = store.gtVn ?? GiaoThuaAbroad.defaultVn(eve: t.from)
            FlowLayout(hSpacing: 8, vSpacing: 6, center: false) {
                ForEach([(true, "Nhắc theo giờ Việt Nam"), (false, "Nhắc lúc nửa đêm ở đây")], id: \.0) { item in
                    let v = item.0, label = item.1
                    Button { if vn != v { store.setGtVn(v) } } label: {
                        HStack(spacing: 4) {
                            if vn == v { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)) }
                            Text(label).font(LAType.secondaryStrong)
                        }
                        .foregroundColor(vn == v ? a.acc : LAColor.ink2)
                        .padding(.horizontal, 12).frame(minHeight: 40)
                        .background(Capsule().fill(vn == v ? a.acc.opacity(0.12) : Color.clear))
                        .overlay(Capsule().stroke(vn == v ? a.acc : a.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(vn == v ? .isSelected : [])
                }
            }
        }
        if t.id == "xongdat", host > 0, let l = ui.xongPicksLine(year: year, host: Int32(host)) {
            Text(l).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
        }
        FlowLayout(hSpacing: 8, vSpacing: 0, center: false) {
            if t.id == "xongdat" {
                ShareLink(item: ui.inviteText(year: year)) { SoChip(text: "Gửi lời mời", icon: "square.and.arrow.up", a: a) }
            }
            ForEach(Array(t.links.enumerated()), id: \.offset) { _, l in
                Button { openLink(l, t) } label: { SoChip(text: l.label, a: a) }.buttonStyle(.plain)
            }
            if t.from == t.to && t.id != "giaothua" {
                Button { go("day:\(t.from)") } label: { SoChip(text: "Giờ tốt trong ngày", a: a) }.buttonStyle(.plain)
            }
        }
    }

    private func openLink(_ l: TetBookUi.Link, _ t: TetBookUi.Task) {
        switch l.kind {
        case 0: prayer = VkOpen(id: l.code, jd: t.day)
        case 1: go("pick:" + l.code)
        default: if l.code == "xongdat" || l.code == "gieoque" { go(l.code) } else { soon = true }
        }
    }

    // MARK: - Cuối sổ

    private func hiddenPaper(_ list: [TetBookUi.Task], year: Int32) -> some View {
        SoPaper {
            Button { withAnimation(.easeInOut(duration: 0.2)) { showHidden.toggle() } } label: {
                HStack {
                    Text("Việc nhà mình không làm (\(list.count))").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: showHidden ? "chevron.up" : "chevron.down").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.ink3)
                }
                .frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if showHidden {
                ForEach(list, id: \.id) { t in
                    HStack {
                        Text(t.title).font(LAType.secondary).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity, alignment: .leading)
                        Button { store.setHidden(Int(year), t.id, false) } label: {
                            Text("Đưa vào sổ").font(LAType.secondaryStrong).foregroundColor(a.acc)
                                .padding(.horizontal, 10).frame(minHeight: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func pastPaper(_ past: [(Int, Int)]) -> some View {
        SoPaper {
            Text("Sổ các năm trước").font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            ForEach(Array(past.enumerated()), id: \.offset) { _, e in
                let (y, n) = e
                HStack {
                    Text(ui.pastTitle(y: Int32(y))).font(LAType.secondary).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                    Text("đã làm \(n) việc").font(LAType.secondary).foregroundColor(LAColor.ink3)
                }
            }
        }
    }
}

private struct SoPaper<C: View>: View {
    @Environment(\.colorScheme) private var scheme
    var spacing: CGFloat = 10
    @ViewBuilder let content: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: spacing, content: content)
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
            .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }
}

/// Lối mở từ một việc: viền màu nhóm; nút gửi có biểu tượng trước chữ, nút mở màn có mũi tên sau chữ.
private struct SoChip: View {
    let text: String
    var icon: String? = nil
    let a: TuAcc
    var body: some View {
        HStack(spacing: 4) {
            if let i = icon { Image(systemName: i).font(.system(size: 14, weight: .semibold)) }
            Text(text).font(LAType.secondaryStrong)
            if icon == nil { Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)) }
        }
        .foregroundColor(a.acc)
        .padding(.leading, 12).padding(.trailing, icon != nil ? 12 : 10).padding(.vertical, 6)
        .overlay(Capsule().stroke(a.line, lineWidth: 1))
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// Tờ lịch nhỏ của một việc, cũng là nút đánh dấu: gáy son, ngày âm, tháng. Đã làm: cả tờ tô son, chữ kem, dấu tích thay tên tháng.
private struct DateTile: View {
    let day: Int
    let month: String
    let isDone: Bool
    let focus: Bool
    let son: Color
    let onToggle: () -> Void
    @ScaledMetric(relativeTo: .body) private var w: CGFloat = 46
    @ScaledMetric(relativeTo: .body) private var h: CGFloat = 54

    var body: some View {
        let ww = min(max(w, 46), 92), hh = min(max(h, 54), 108)
        Button(action: onToggle) {
            VStack(spacing: 0) {
                Rectangle().fill(isDone ? Color.black.opacity(0.18) : son).frame(height: 8)
                Text("\(day)").font(LAType.stripDay).foregroundColor(isDone ? HubCream : LAColor.lunar).padding(.top, 2)
                if isDone {
                    Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundColor(HubCream)
                } else {
                    Text(month).font(LAType.meta).foregroundColor(LAColor.ink2)
                }
                Spacer(minLength: 0)
            }
            .frame(width: ww, height: hh)
            .background(isDone ? son : LAColor.paper)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isDone ? son : focus ? son.opacity(0.7) : LAColor.line, lineWidth: focus ? 1.5 : 1))
            .frame(width: ww + 6, height: hh + 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(day) \(month)")
        .accessibilityValue(isDone ? "Đã làm" : "Chưa làm")
        .accessibilityHint(isDone ? "Bỏ đánh dấu" : "Đánh dấu đã làm")
    }
}

/// Họa tiết nhỏ của chặng: cá chép (ông Táo mở đầu Đón Tết), bánh chưng (Ăn Tết), trăng trên mặt nước (Rằm Giêng).
private struct StageMotif: View {
    let stage: Int
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        Canvas { ctx, size in
            let line = dark ? Color(hex: 0xE6C27A) : Color(hex: 0x7A5A1E)
            let W = size.width
            switch stage {
            case 0:
                var c = ctx
                c.translateBy(x: W, y: 0); c.scaleBy(x: 1.3, y: 1.3); c.translateBy(x: -W, y: -46 / 1.3)
                carp(&c, size, MotifInk(dark: dark))
            case 1:
                let leaf = dark ? Color(hex: 0x4F6B45) : Color(hex: 0x5E7F4E)
                let lat = dark ? Color(hex: 0xE6D3A3) : Color(hex: 0xF1E2B8)
                let side: CGFloat = 32
                let o = CGPoint(x: W - side - 12, y: 14)
                let r = CGRect(x: o.x, y: o.y, width: side, height: side)
                ctx.fill(Path(roundedRect: r, cornerRadius: 3), with: .color(leaf))
                ctx.stroke(Path(roundedRect: r, cornerRadius: 3), with: .color(line.opacity(0.7)), lineWidth: 1)
                for f in [0.34, 0.66] as [CGFloat] {
                    var p = Path()
                    p.move(to: CGPoint(x: o.x + side * f, y: o.y)); p.addLine(to: CGPoint(x: o.x + side * f, y: o.y + side))
                    p.move(to: CGPoint(x: o.x, y: o.y + side * f)); p.addLine(to: CGPoint(x: o.x + side, y: o.y + side * f))
                    ctx.stroke(p, with: .color(lat), lineWidth: 2.2)
                }
                var k = Path()
                k.move(to: CGPoint(x: o.x + side * 0.5, y: o.y)); k.addLine(to: CGPoint(x: o.x + side * 0.4, y: o.y - 6))
                k.move(to: CGPoint(x: o.x + side * 0.5, y: o.y)); k.addLine(to: CGPoint(x: o.x + side * 0.62, y: o.y - 5))
                ctx.stroke(k, with: .color(lat), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            default:
                let gold = dark ? Color(hex: 0xE6C27A) : Color(hex: 0xB98A2E)
                let mc = CGPoint(x: W - 30, y: 20), r: CGFloat = 13
                let moon = CGRect(x: mc.x - r, y: mc.y - r, width: 2 * r, height: 2 * r)
                ctx.fill(Path(ellipseIn: moon), with: .color(gold.opacity(0.18)))
                ctx.stroke(Path(ellipseIn: moon), with: .color(gold.opacity(0.8)), lineWidth: 1.2)
                func seg(_ x1: CGFloat, _ x2: CGFloat, _ y: CGFloat, _ c: Color) {
                    var p = Path(); p.move(to: CGPoint(x: x1, y: y)); p.addLine(to: CGPoint(x: x2, y: y))
                    ctx.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: 1, lineCap: .round))
                }
                seg(W - 62, W - 4, 42, line.opacity(0.6))
                seg(mc.x - 8, mc.x + 8, 47, gold.opacity(0.6))
                seg(mc.x - 4, mc.x + 4, 52, gold.opacity(0.45))
            }
        }
        .accessibilityHidden(true)
    }

    /// Cá chép của tờ lịch ngày ông Táo (drawCarp Android), toạ độ khung góc tờ lịch (gốc cách đỉnh 47, rộng 100 × 0,92).
    private func carp(_ ctx: inout GraphicsContext, _ size: CGSize, _ ink: MotifInk) {
        let u: CGFloat = 0.92
        let ox = size.width - 100 * u, oy: CGFloat = 47
        func x(_ v: CGFloat) -> CGFloat { ox + (70 + (v - 70) * 0.9) * u }
        func y(_ v: CGFloat) -> CGFloat { oy + (24 + (v - 26) * 0.9) * u }
        func path(_ p: [CGFloat]) -> Path {
            var out = Path()
            out.move(to: CGPoint(x: x(p[0]), y: y(p[1])))
            var i = 2
            while i + 5 < p.count {
                out.addCurve(to: CGPoint(x: x(p[i + 4]), y: y(p[i + 5])), control1: CGPoint(x: x(p[i]), y: y(p[i + 1])), control2: CGPoint(x: x(p[i + 2]), y: y(p[i + 3])))
                i += 6
            }
            out.closeSubpath()
            return out
        }
        let main = StrokeStyle(lineWidth: 1 * u, lineCap: .round, lineJoin: .round)
        let thin = StrokeStyle(lineWidth: 0.7 * u, lineCap: .round, lineJoin: .round)
        let rc = CGPoint(x: x(52), y: y(48))
        ctx.stroke(Path(ellipseIn: CGRect(x: rc.x - 13 * u, y: rc.y - 2.6 * u, width: 26 * u, height: 5.2 * u)), with: .color(ink.sub), style: thin)
        ctx.stroke(Path(ellipseIn: CGRect(x: rc.x - 19 * u, y: rc.y - 3.8 * u, width: 38 * u, height: 7.6 * u)), with: .color(ink.sub.opacity(0.6)), style: thin)
        ctx.stroke(path([58, 35, 52, 30, 46, 31, 43, 36, 48, 37, 52, 38, 56, 39, 52, 41, 50, 45, 52, 49, 56, 45, 58, 41, 59, 37]), with: .color(ink.line), style: main)
        ctx.stroke(path([77, 9.5, 74, 4, 68, 6, 65, 14, 70, 12, 74, 11, 77, 9.5]), with: .color(ink.line), style: thin)
        ctx.stroke(path([81, 16, 84, 20, 83, 24, 78, 24, 79, 21, 80, 18, 81, 16]), with: .color(ink.line), style: thin)
        let fish = path([93, 6, 85, 5, 71, 11, 63, 23, 60, 28, 58, 32, 57, 36, 59, 37.5, 60, 38, 60, 38, 65, 30, 75, 20, 87, 14, 91, 12, 94, 9, 93, 6])
        ctx.fill(fish, with: .color(ink.accent(0xD0662E, 0.34)))
        ctx.stroke(fish, with: .color(ink.line), style: main)
        ctx.fill(Path(ellipseIn: CGRect(x: x(89.5) - 0.9 * u, y: y(8.2) - 0.9 * u, width: 1.8 * u, height: 1.8 * u)), with: .color(ink.line))
        var lateral = Path()
        lateral.move(to: CGPoint(x: x(83), y: y(13))); lateral.addQuadCurve(to: CGPoint(x: x(62), y: y(33)), control: CGPoint(x: x(71), y: y(20)))
        ctx.stroke(lateral, with: .color(ink.sub), style: thin)
    }
}

// MARK: - Giao thừa khi ở nước ngoài (GiaoThua Android, D4)

/// Hai mốc: giao thừa Việt Nam (0 giờ mùng 1 Tết giờ Việt Nam) đổi ra giờ ở đây, và nửa đêm ở đây. Mặc định nhắc theo giờ Việt Nam
/// nếu mốc đó rơi vào 17 giờ đến 4 giờ sáng ở đây; không thì nửa đêm ở đây (châu Mỹ). Ở giờ Việt Nam thì không có gì.
enum GiaoThuaAbroad {
    private static let vnTz = TimeZone(secondsFromGMT: 7 * 3600)!

    struct Local { let jd: Int32; let h: Int; let m: Int; let day: Int; let month: Int }

    /// 0 giờ mùng 1 Tết (ngày sau đêm [eve]) theo giờ Việt Nam.
    static func vnMoment(eve: Int32) -> Date? {
        let s = LunarCalendar.shared.jdToDate(jd: eve + 1)
        var c = Calendar(identifier: .gregorian)
        c.timeZone = vnTz
        return c.date(from: DateComponents(year: Int(s.year), month: Int(s.month), day: Int(s.day)))
    }

    static func local(_ d: Date) -> Local {
        let c = AppZone.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: d)
        return Local(jd: LunarCalendar.shared.jdFromDate(day: Int32(c.day ?? 1), month: Int32(c.month ?? 1), year: Int32(c.year ?? 2000)),
                     h: c.hour ?? 0, m: c.minute ?? 0, day: c.day ?? 1, month: c.month ?? 1)
    }

    static func abroad(eve: Int32) -> Bool {
        guard UserDefaults.standard.string(forKey: "qa_date") == nil || UserDefaults.standard.bool(forKey: "qa_abroad") else { return false }
        guard let v = vnMoment(eve: eve) else { return false }
        return AppZone.zone.secondsFromGMT(for: v) != 7 * 3600
    }

    static func defaultVn(eve: Int32) -> Bool {
        guard let v = vnMoment(eve: eve) else { return true }
        let l = local(v)
        return l.h >= 17 || l.h < 4 || (l.h == 4 && l.m == 0)
    }

    private static func weekdayLower(_ jd: Int32) -> String {
        let w = HomeTextKt.WEEKDAY_NAMES[Int(HomeTextKt.weekdayIndex(jd: jd))]
        return w.prefix(1).lowercased() + w.dropFirst()
    }

    private static func clock(_ l: Local) -> String { SheetDecorKt.clockText(h: Int32(l.h), m: Int32(l.m)) }

    /// "6 giờ tối thứ Sáu 5/2".
    static func clockDate(_ l: Local) -> String { clock(l) + " " + weekdayLower(l.jd) + " \(l.day)/\(l.month)" }

    /// "6 giờ tối nay", "2 giờ sáng mai"…; xa hơn thì kèm thứ, ngày.
    static func clockDay(_ l: Local, from: Int32) -> String {
        switch l.jd - from {
        case 0: return clock(l) + " nay"
        case 1: return clock(l) + " mai"
        case -1: return clock(l) + " hôm qua"
        default: return clockDate(l)
        }
    }

    /// Hai dòng ở việc "Cúng giao thừa" khi ở nước ngoài.
    static func lines(eve: Int32) -> (String, String)? {
        guard abroad(eve: eve), let v = vnMoment(eve: eve) else { return nil }
        let vn = local(v)
        let custom = defaultVn(eve: eve) ? "Nhiều nhà ở xa cúng đúng lúc này, cùng lúc với quê nhà; có nhà cúng lúc nửa đêm ở đây, tùy nếp nhà."
            : "Lúc đó là ban ngày nên nhiều nhà cúng lúc nửa đêm ở đây, tùy nếp nhà."
        let e = LunarCalendar.shared.jdToDate(jd: eve), t = LunarCalendar.shared.jdToDate(jd: eve + 1)
        return ("Giao thừa ở Việt Nam: \(clockDate(vn)), giờ ở đây. \(custom)",
                "Nửa đêm ở đây: 12 giờ đêm \(weekdayLower(eve)) \(e.day)/\(e.month), sang \(weekdayLower(eve + 1)) \(t.day)/\(t.month).")
    }

    /// Lời nhắc giao thừa ở nước ngoài: trước giao thừa Việt Nam hai tiếng (rơi trước 7 giờ sáng thì 21 giờ tối hôm trước), hoặc 21 giờ
    /// đêm cuối năm ở đây; lời nhắc nói cả mốc còn lại. nil khi đang ở giờ Việt Nam.
    static func note(eve: Int32, vn picked: Bool?) -> (jd: Int32, minutes: Int, title: String, body: String)? {
        guard abroad(eve: eve), let v = vnMoment(eve: eve) else { return nil }
        let vn = local(v)
        if picked ?? defaultVn(eve: eve) {
            let pre = local(v.addingTimeInterval(-2 * 3600))
            let jd = pre.h < 7 ? pre.jd - 1 : pre.jd
            let minutes = pre.h < 7 ? 21 * 60 : pre.h * 60 + pre.m
            return (jd, minutes, "Giao thừa ở Việt Nam lúc \(clockDay(vn, from: jd))",
                    "Nhiều nhà ở xa cúng đúng lúc này, cùng lúc với quê nhà. Chúc cả nhà năm mới bình an.")
        }
        let s = LunarCalendar.shared.jdToDate(jd: eve)
        let noteAt = AppZone.calendar.date(from: DateComponents(year: Int(s.year), month: Int(s.month), day: Int(s.day), hour: 21)) ?? v
        let vnText = v < noteAt ? "Ở Việt Nam đã sang năm mới từ \(clockDay(vn, from: eve))." : "Ở Việt Nam sang năm mới lúc \(clockDay(vn, from: eve))."
        return (eve, 21 * 60, "Đêm nay giao thừa", "Lễ giao thừa lúc nửa đêm nay. \(vnText)")
    }
}


/// Nút "Gửi lịch Tết cho cả nhà": ảnh "Lịch Tết nhà mình" (TetShare Android) kèm chữ cho ứng dụng không nhận ảnh.
private struct TetShareButton: View {
    let year: Int32
    let host: Int?
    let today: Int32
    @State private var img: Image?

    var body: some View {
        let text = TetShareUi.shared.text(year: year, host: host.map { KotlinInt(int: Int32($0)) }, today: today)
        Group {
            if let img {
                ShareLink(item: img, message: Text(text), preview: SharePreview("Lịch Tết nhà mình", image: img)) { label }
            } else {
                ShareLink(item: text) { label }
            }
        }
        .task {
            let r = ImageRenderer(content: TetShareCard(year: year, host: host, today: today))
            r.scale = 3
            r.proposedSize = ProposedViewSize(width: 360, height: nil)
            img = r.uiImage.map { Image(uiImage: $0) }
        }
        .fullScreenCover(isPresented: .constant(UserDefaults.standard.string(forKey: "qa_share_card") == "tet")) {
            ScrollView { TetShareCard(year: year, host: host, today: today) }.background(Color.black.ignoresSafeArea())
        }
    }

    private var label: some View {
        HStack(spacing: 8) {
            Image(systemName: "square.and.arrow.up").font(.system(size: 15, weight: .semibold))
            Text("Gửi lịch Tết cho cả nhà").font(LAType.secondaryStrong)
        }
        .foregroundColor(HubCream).padding(.horizontal, 16).frame(minHeight: 44)
        .overlay(Capsule().stroke(HubGold.opacity(0.75), lineWidth: 1))
        .contentShape(Capsule())
    }
}

/// Ảnh "Lịch Tết nhà mình": nền giấy sáng, gáy son, chỉ vàng đôi; mỗi mục tên việc, ngày (nâu đồng), các dòng chi tiết. Ngang 360 (xuất gấp 3).
struct TetShareCard: View {
    let year: Int32
    let host: Int?
    let today: Int32
    private static let son = Color(hex: 0xA8352A), gold = Color(hex: 0xE8BE5A), cream = Color(hex: 0xFFF3D6)
    private static let ink = Color(hex: 0x1C2620), ink2 = Color(hex: 0x3E453F), ink3 = Color(hex: 0x6A706B), line = Color(hex: 0xE6DCC8)
    private static let lunar = Color(hex: 0x945700)

    var body: some View {
        let ui = TetShareUi.shared
        let rows = ui.rows(year: year, host: host.map { KotlinInt(int: Int32($0)) }, today: today)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("LỊCH TẾT NHÀ MÌNH").font(ShareInk.font(11, .bold)).kerning(0.7).foregroundColor(Self.gold)
                Text(ui.title(year: year)).font(ShareInk.font(21, .bold)).foregroundColor(Self.cream)
                if let t = ui.tetLine(year: year) { Text(t).font(ShareInk.font(12, .medium)).foregroundColor(Self.cream) }
            }
            .padding(.horizontal, 21).padding(.vertical, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Self.son)
            VStack(spacing: 2.5) {
                Rectangle().fill(Self.gold).frame(height: 1.3)
                Rectangle().fill(Self.gold).frame(height: 0.7)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, r in
                    if i > 0 { Rectangle().fill(Self.line).frame(height: 0.7).padding(.vertical, 12) }
                    Text(r.title).font(ShareInk.font(15, .bold)).foregroundColor(Self.ink)
                    Text(r.date).font(ShareInk.font(12, .medium)).foregroundColor(Self.lunar).padding(.top, 3)
                    ForEach(r.lines, id: \.self) { l in
                        Text(l).font(ShareInk.font(12)).foregroundColor(Self.ink2).fixedSize(horizontal: false, vertical: true).padding(.top, 2)
                    }
                }
                Rectangle().fill(Self.line).frame(height: 0.7).padding(.top, 16)
                VStack(spacing: 6) {
                    Text("Lịch Âm").font(ShareInk.font(14, .bold)).foregroundColor(Self.lunar)
                    Text(TetShareUi.shared.FOOT).font(ShareInk.font(10)).foregroundColor(Self.ink3)
                }
                .frame(maxWidth: .infinity).padding(.top, 14)
            }
            .padding(.horizontal, 21).padding(.top, 20).padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0xFFFDF8))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(20)
        .background(Color(hex: 0xF6F1E7))
        .frame(width: 360)
        .environment(\.colorScheme, .light)
    }
}
