import SwiftUI
import LichAmCore

/// Tab Sự kiện (EventsScreen Android): đầu tab sơn mài với dịp gần nhất, bộ lọc, "Sắp tới của bạn" (hoặc thẻ mời thêm ngày của
/// gia đình), danh sách chia theo tháng (ngày lễ app tự tính + sự kiện của bạn) có chuông nhắc, "Đã qua" gập lại.
struct EventsView: View {
    @ObservedObject private var store = EventStore.shared
    @ObservedObject private var holidays = HolidayReminderStore.shared
    @State private var filter = 0
    @State private var pastOpen = false
    @State private var adding: AddRequest?
    @State private var path: [EventRoute] = EventsView.qaPath()
    @State private var toast: String?

    private static let filters = ["Tất cả", "Của bạn", "Giỗ", "Sinh nhật", "Lễ Tết", "Rằm, Mùng 1"]

    private var today: Int32 { AppZone.todayJd() }

    var body: some View {
        NavigationStack(path: $path) {
            let listEnd = EventsData.shared.listEnd(today: today)
            let system = EventsData.shared.holidays(from: today - 30, to: listEnd)
            let mine = EventsData.shared.mine(events: store.events, from: today - 30, to: today + 366)
            let upMine = mine.filter { $0.jd >= today }.sorted { $0.jd < $1.jd }
            let hero = upMine.first
            let next = upMine.dropFirst().first { $0.event?.id != hero?.event?.id } ?? (upMine.count > 1 ? upMine[1] : nil)
            let shown = filtersShown
            let f = shown.contains(filter) ? filter : 0
            let all = (system + mine).filter { keep($0, f) }
            let upcoming = all.filter { $0.jd >= today }.sorted { ($0.jd, $0.event == nil ? 1 : 0) < ($1.jd, $1.event == nil ? 1 : 0) }
            let past = all.filter { $0.jd < today }.sorted { $0.jd > $1.jd }
            let months = Dictionary(grouping: upcoming) { monthKey($0.jd) }.map { MonthGroup(key: $0.key, items: $0.value) }.sorted { $0.key < $1.key }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    EventsHeader(next: system.filter { $0.jd >= today }.min { $0.jd < $1.jd }, today: today,
                                 onAdd: { adding = AddRequest(type: nil) }, onOpen: { open($0) })
                    if !holidays.authorized { NotifyOffBanner() }
                    chips(shown, f)
                    if f == 0 || f == 1 {
                        if let h = hero {
                            EventsHeroCard(item: h, next: next, today: today, onOpen: { open(h) }, onOpenNext: { if let n = next { open(n) } })
                        } else {
                            EventsInviteCard(holidaysOn: holidaysOnText) { adding = AddRequest(type: $0) }
                        }
                    }
                    if upcoming.isEmpty {
                        Text(f == 1 || f == 2 || f == 3 ? "Chưa có sự kiện nào ở mục này." : "Không có sự kiện sắp tới.")
                            .font(LAType.secondary).foregroundColor(LAColor.ink2)
                            .frame(maxWidth: .infinity, alignment: .leading).card()
                    }
                    ForEach(months) { m in
                        VStack(alignment: .leading, spacing: 10) {
                            monthTitle(m.key, m.items.count, mineOnly: firstJd(m.key) > listEnd)
                            ForEach(Array(m.items.enumerated()), id: \.element.key) { i, r in
                                if i > 0 { Hairline() }
                                EventRowView(item: r, today: today, on: isOn(r), canNotify: holidays.authorized,
                                             onBell: { bell(r) }, onOpen: { open(r) })
                            }
                        }
                        .card()
                    }
                    if !past.isEmpty {
                        quietRow((Text("Đã qua (30 ngày gần đây) · ") + Text("\(past.count) sự kiện").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)),
                                 icon: pastOpen ? "chevron.up" : "chevron.down", tint: LAColor.acc) {
                            withAnimation(.easeInOut(duration: 0.2)) { pastOpen.toggle() }
                        }
                        if pastOpen {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(Array(past.enumerated()), id: \.element.key) { i, r in
                                    if i > 0 { Hairline() }
                                    EventRowView(item: r, today: today, on: isOn(r), canNotify: holidays.authorized, onBell: nil, onOpen: { open(r) })
                                }
                            }
                            .card()
                        }
                    }
                    NavigationLink { EventSettingsView() } label: {
                        HStack {
                            Text("Cài đặt nhắc").font(LAType.secondary).foregroundColor(LAColor.ink2)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink3)
                        }
                        .padding(.horizontal, 4).frame(minHeight: 48).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if let t = toast {
                        Text(t).font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4).transition(.opacity)
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .onReceive(NotificationCenter.default.publisher(for: .openEvent)) { n in
                if let id = n.object as? String, store.event(id: id) != nil { path = [.event(id)] }
            }
            .navigationDestination(for: EventRoute.self) { r in
                switch r {
                case .event(let id): EventDetailView(id: id)
                case .holiday(let jd, let name): HolidayPageView(jd: jd, name: name)
                case .day(let jd): DayDetailView(jd: jd, todayJd: today)
                }
            }
            .onAppear {
                if let c = UserDefaults.standard.string(forKey: "qa_add"), adding == nil { adding = AddRequest(type: EventType.companion.of(code: c)) }
            }
            .sheet(item: $adding) { a in
                EventEditSheet(initial: nil, preset: a.type, presetJd: nil) { e in
                    store.save(e)
                    say(e.reminders.isEmpty ? "Đã lưu \(e.title)" : (holidays.authorized ? "Đã lưu. \(EventText.shared.remindersLabel(e: e))." : "Đã lưu \(e.title). Bật thông báo thì Lịch Âm mới nhắc được bạn."))
                }
            }
        }
    }

    /// CI chụp màn: qa_event = "open" mở sự kiện mẫu đầu, "holiday" mở trang ngày lễ gần nhất (không tính Rằm, Mùng 1).
    private static func qaPath() -> [EventRoute] {
        switch UserDefaults.standard.string(forKey: "qa_event") {
        case "open": return [.event("demo1")]
        case "holiday":
            let t = AppZone.todayJd()
            if let h = EventsData.shared.holidays(from: t, to: t + 120).first(where: { !$0.monthly && $0.holiday != nil }) {
                return [.holiday(h.jd, h.holiday!)]
            }
            return []
        default: return []
        }
    }

    private var filtersShown: [Int] {
        (0..<Self.filters.count).filter { i in
            switch i {
            case 2: return store.events.contains { $0.type == .gio }
            case 3: return store.events.contains { $0.type == .sinhNhat }
            default: return true
            }
        }
    }

    private func keep(_ i: EventItem, _ f: Int) -> Bool {
        switch f {
        case 1: return i.event != nil
        case 2: return i.event?.type == .gio
        case 3: return i.event?.type == .sinhNhat
        case 4: return i.group == .leTet
        case 5: return i.group == .ramMungMot || i.monthly
        default: return true
        }
    }

    private var holidaysOnText: String? {
        switch (holidays.ram, holidays.mungMot) {
        case (true, true): return "Rằm, Mùng 1"
        case (true, false): return "Rằm"
        case (false, true): return "Mùng 1"
        default: return nil
        }
    }

    private func monthKey(_ jd: Int32) -> Int {
        let s = LunarCalendar.shared.jdToDate(jd: jd)
        return Int(s.year) * 12 + Int(s.month) - 1
    }

    private func firstJd(_ key: Int) -> Int32 {
        LunarCalendar.shared.jdFromDate(day: 1, month: Int32(key % 12 + 1), year: Int32(key / 12))
    }

    private func isOn(_ i: EventItem) -> Bool {
        if let e = i.event { return !e.reminders.isEmpty }
        return holidays.isOn(key: i.key, title: i.title, byDefault: i.remindByDefault)
    }

    private func bell(_ i: EventItem) {
        UISelectionFeedbackGenerator().selectionChanged()
        let turningOn = !isOn(i)
        if let e = i.event { store.toggleReminder(id: e.id) } else { holidays.toggle(key: i.key, title: i.title, byDefault: i.remindByDefault) }
        say(turningOn ? (holidays.authorized ? "Đã bật nhắc \(i.title)" : "Đã bật nhắc \(i.title). Bạn cần cho phép thông báo thì mới nhận được lời nhắc.") : "Đã tắt nhắc \(i.title)")
    }

    private func say(_ t: String) {
        withAnimation { toast = t }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { withAnimation { if toast == t { toast = nil } } }
    }

    private func open(_ i: EventItem) {
        if let e = i.event { path.append(.event(e.id)) }
        else if let h = i.holiday { path.append(.holiday(i.jd, h)) }
        else { path.append(.day(i.jd)) }
    }

    private func chips(_ shown: [Int], _ sel: Int) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(shown, id: \.self) { i in
                    let on = i == sel
                    Button { withAnimation(.easeInOut(duration: 0.15)) { filter = i } } label: {
                        Text(i == 1 && !store.events.isEmpty ? "\(Self.filters[i]) · \(store.events.count)" : Self.filters[i])
                            .font(on ? LAType.secondaryStrong : LAType.secondary)
                            .foregroundColor(on ? .white : LAColor.ink2)
                            .padding(.horizontal, 14).frame(minHeight: 40)
                            .background(Capsule().fill(on ? LAColor.accFill : LAColor.paper))
                            .overlay(Capsule().stroke(on ? Color.clear : LAColor.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func monthTitle(_ key: Int, _ count: Int, mineOnly: Bool) -> some View {
        let y = key / 12, m = key % 12 + 1
        let nowYear = Int(LunarCalendar.shared.jdToDate(jd: today).year)
        return HStack(alignment: .firstTextBaseline) {
            Text(y == nowYear ? "Tháng \(m)" : "Tháng \(m)/\(String(y))").font(LAType.title).foregroundColor(LAColor.ink)
            Spacer(minLength: 8)
            Text(mineOnly ? "\(count) sự kiện của bạn" : "\(count) sự kiện").font(LAType.label).foregroundColor(LAColor.ink3)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func quietRow(_ text: Text, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                text.font(LAType.secondary).foregroundColor(LAColor.ink2)
                Spacer(minLength: 6)
                Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundColor(tint)
            }
            .padding(.horizontal, 16).frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper))
        }
        .buttonStyle(.plain)
    }
}

struct MonthGroup: Identifiable {
    let key: Int
    let items: [EventItem]
    var id: Int { key }
}

enum EventRoute: Hashable {
    case event(String)
    case holiday(Int32, String)
    case day(Int32)
}

struct AddRequest: Identifiable {
    let type: EventType?
    var id: String { type?.code ?? "new" }
}

// MARK: - Màu theo loại

enum EventLook {
    /// Màu mực theo loại: giỗ, cúng lễ nâu đồng (thờ cúng); sinh nhật hồng đất; kỷ niệm đỏ son nhạt; công việc xanh.
    static func ink(_ t: EventType) -> Color {
        switch t.code {
        case "gio", "cl": return LAColor.lunar
        case "sn": return LAColor.dyn(0x8E2F45, 0xF0A6B8)
        case "kn": return LAColor.dyn(0xA8352A, 0xF29A8D)
        case "cv": return LAColor.acc
        default: return LAColor.ink2
        }
    }

    static func icon(_ t: EventType) -> String {
        switch t.code {
        case "gio": return "flame"
        case "sn": return "gift"
        case "kn": return "heart"
        case "cl": return "leaf"
        case "cv": return "briefcase"
        default: return "star"
        }
    }
}

struct TypeBadge: View {
    let type: EventType
    var size: CGFloat = 44
    var selected = false
    var body: some View {
        let ink = EventLook.ink(type)
        Image(systemName: EventLook.icon(type)).font(.system(size: size * 0.42, weight: .semibold)).foregroundColor(selected ? .white : ink)
            .frame(width: size, height: size)
            .background(Circle().fill(selected ? ink : ink.opacity(0.13)))
    }
}

// MARK: - Đầu tab

struct EventsHeader: View {
    let next: EventItem?
    let today: Int32
    let onAdd: () -> Void
    let onOpen: (EventItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                Text("Sự kiện").font(LAType.greeting).foregroundColor(LacquerTone.cream).accessibilityAddTraits(.isHeader)
                Spacer()
            }
            if let n = next {
                Button { onOpen(n) } label: {
                    HStack(spacing: 12) {
                        let days = Int(n.jd - today)
                        VStack(spacing: 0) {
                            if days == 0 { Text("Hôm\nnay").font(LAType.labelStrong).multilineTextAlignment(.center) }
                            else if days == 1 { Text("Ngày\nmai").font(LAType.labelStrong).multilineTextAlignment(.center) }
                            else {
                                Text("\(days)").font(LAType.dayNumber(26))
                                Text("ngày").font(LAType.chip).foregroundColor(LacquerTone.cream2)
                            }
                        }
                        .foregroundColor(LacquerTone.cream)
                        .frame(width: 60, height: 60)
                        .background(Circle().stroke(LacquerTone.gold, lineWidth: 1.5))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Dịp gần nhất").font(LAType.label).foregroundColor(LacquerTone.cream2)
                            Text(n.title).font(LAType.emphasis).foregroundColor(LacquerTone.cream).multilineTextAlignment(.leading)
                            Text("\(EventText.shared.solarLabel(jd: n.jd)) · \(n.sub)").font(LAType.label).foregroundColor(LacquerTone.cream2)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LacquerTone.cream2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Button(action: onAdd) {
                HStack(spacing: 6) {
                    Image(systemName: "plus").font(.system(size: 15, weight: .bold))
                    Text("Thêm sự kiện").font(LAType.secondaryStrong)
                }
                .foregroundColor(LacquerTone.ink)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Capsule().fill(LacquerTone.cream))
            }
            .buttonStyle(.plain)
            .accessibilityHint("Thêm ngày giỗ, sinh nhật, kỷ niệm")
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [LacquerTone.top, LacquerTone.bottom], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(LacquerTone.gold.opacity(0.35), lineWidth: 1))
    }
}

/// Tông sơn mài nâu (đầu tab Sự kiện, như Lacquer Android).
enum LacquerTone {
    static let top = LAColor.dyn(0x6B4716, 0x4A3214)
    static let bottom = LAColor.dyn(0x4E3210, 0x2E1F0C)
    static let cream = Color(hex: 0xF6EBD3)
    static let cream2 = Color(hex: 0xE2D2AE)
    static let gold = Color(hex: 0xD9A441)
    static let ink = Color(hex: 0x4E3210)
}

struct NotifyOffBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "bell.slash").foregroundColor(LAColor.lunar).padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text("Thông báo đang tắt").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text("Lịch Âm chưa nhắc được bạn. Bật để được nhắc ngày giỗ, Rằm, Mùng 1 đúng lúc.").font(LAType.label).foregroundColor(LAColor.ink2)
            }
            Spacer(minLength: 4)
            Button("Bật") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            .font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minWidth: 44, minHeight: 44)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.lunar.opacity(0.09)))
    }
}

// MARK: - Sắp tới của bạn

struct EventsHeroCard: View {
    let item: EventItem
    let next: EventItem?
    let today: Int32
    let onOpen: () -> Void
    let onOpenNext: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Sắp tới của bạn").font(LAType.labelStrong).foregroundColor(LAColor.ink3)
                Spacer()
                Text("Chi tiết").font(LAType.labelStrong).foregroundColor(LAColor.acc)
            }
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    CountTile(days: Int(item.jd - today), ink: item.event.map { EventLook.ink($0.type) } ?? LAColor.acc)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title).font(LAType.title).foregroundColor(LAColor.ink).multilineTextAlignment(.leading)
                        Text(EventText.shared.solarLabel(jd: item.jd)).font(LAType.secondary).foregroundColor(LAColor.ink2)
                        Text(item.sub).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                        if let e = item.event {
                            Text(EventText.shared.remindersLabel(e: e)).font(LAType.label).foregroundColor(LAColor.ink3)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if let n = next {
                Hairline()
                Button(action: onOpenNext) {
                    HStack {
                        Text("Tiếp theo").font(LAType.label).foregroundColor(LAColor.ink3)
                        Text(n.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).lineLimit(1)
                        Spacer(minLength: 4)
                        Text(EventText.shared.countdown(days: n.jd - today)).font(LAType.label).foregroundColor(LAColor.ink2)
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(LAColor.ink3)
                    }
                    .frame(minHeight: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

struct CountTile: View {
    let days: Int
    let ink: Color
    var body: some View {
        VStack(spacing: 0) {
            if days == 0 { Text("Hôm\nnay").font(LAType.secondaryStrong).multilineTextAlignment(.center).foregroundColor(ink) }
            else if days == 1 { Text("Ngày\nmai").font(LAType.secondaryStrong).multilineTextAlignment(.center).foregroundColor(ink) }
            else {
                Text("\(days)").font(LAType.dayNumber(30)).foregroundColor(ink).minimumScaleFactor(0.6).lineLimit(1)
                Text("ngày").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            }
        }
        .frame(width: 76, height: 76)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(ink.opacity(0.1)))
        .accessibilityElement(children: .combine)
    }
}

struct EventsInviteCard: View {
    let holidaysOn: String?
    let onPick: (EventType) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sự kiện của bạn").font(LAType.labelStrong).foregroundColor(LAColor.ink3)
            Text("Thêm ngày của gia đình bạn").font(LAType.title).foregroundColor(LAColor.ink)
            Text("Ngày giỗ, sinh nhật, ngày cưới… Lịch Âm tự đổi ngày âm sang dương mỗi năm và nhắc bạn trước khi đến dịp.")
                .font(LAType.secondary).foregroundColor(LAColor.ink2)
            HStack(spacing: 10) {
                ForEach([EventType.gio, EventType.sinhNhat, EventType.kyNiem], id: \.code) { t in
                    Button { onPick(t) } label: {
                        VStack(spacing: 6) {
                            TypeBadge(type: t, size: 44)
                            Text(t.label).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                        }
                        .frame(maxWidth: .infinity, minHeight: 86)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Thêm \(t.label.lowercased())")
                }
            }
            .padding(.top, 4)
            if let h = holidaysOn { Text("\(h) đã được bật nhắc sẵn.").font(LAType.label).foregroundColor(LAColor.ink3) }
        }
        .card()
    }
}

// MARK: - Một dòng

struct EventRowView: View {
    static let wd = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
    let item: EventItem
    let today: Int32
    let on: Bool
    let canNotify: Bool
    let onBell: (() -> Void)?
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let s = LunarCalendar.shared.jdToDate(jd: item.jd)
        let band: Color = item.tetSeason ? LAColor.son : (item.event.map { EventLook.ink($0.type) } ?? (item.lunar ? LAColor.lunar : LAColor.acc))
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    VStack(spacing: 0) {
                        Text(EventRowView.wd[Int(HomeTextKt.weekdayIndex(jd: item.jd))]).font(LAType.chip).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 2).background(band)
                        Text("\(s.day)").font(LAType.title).foregroundColor(item.isTet ? LAColor.son : LAColor.ink).padding(.top, 2)
                        Text("thg \(s.month)").font(LAType.label).foregroundColor(LAColor.ink3).padding(.bottom, 4)
                    }
                    .frame(width: 56)
                    .background(LAColor.paper2)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).font(LAType.emphasis).foregroundColor(LAColor.ink).multilineTextAlignment(.leading)
                        Text(item.sub).font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.leading)
                        HStack(spacing: 6) {
                            Text(EventText.shared.countdown(days: item.jd - today).capitalizedFirst).font(LAType.label).foregroundColor(LAColor.ink3)
                            if item.dayOff { Text("Nghỉ lễ").font(LAType.chip).foregroundColor(LAColor.red) }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if let onBell {
                if HolidayReminders.shared.tetMark(title: item.title, isTet: item.isTet) != nil && item.event == nil {
                    PeachSprig().frame(width: 40, height: 40).accessibilityLabel("Tết")
                } else {
                    Button(action: onBell) {
                        VStack(spacing: 2) {
                            Image(systemName: on ? "bell.fill" : "bell").font(.system(size: 18, weight: .semibold))
                                .foregroundColor(on ? (canNotify ? LAColor.acc : LAColor.control) : LAColor.control)
                            if on && canNotify { Text("Sẽ nhắc").font(LAType.chip).foregroundColor(LAColor.acc) }
                        }
                        .frame(minWidth: 48, minHeight: 48)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Nhắc \(item.title)")
                    .accessibilityValue(on ? (canNotify ? "Sẽ nhắc" : "Đã bật nhắc nhưng thông báo đang tắt") : "Chưa nhắc")
                }
            }
        }
        .padding(.vertical, 2)
    }
}

extension String {
    /// Viết hoa chữ đầu ("còn 3 ngày" thành "Còn 3 ngày").
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
