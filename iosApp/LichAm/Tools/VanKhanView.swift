import SwiftUI
import LichAmCore

/// Bài đã ghim ("Bài nhà tôi") và đọc gần đây, cùng khóa ý nghĩa với VanKhanStore Android.
final class VanKhanPrefs: ObservableObject {
    static let shared = VanKhanPrefs()
    private let d = UserDefaults.standard
    @Published private(set) var favorites: [String]
    @Published private(set) var recents: [String]

    private init() {
        favorites = d.stringArray(forKey: "vk.fav") ?? []
        recents = d.stringArray(forKey: "vk.recent") ?? []
        if d.string(forKey: "qa_vk") == "demo" {
            favorites = Array(VanKhanCatalog.shared.all.filter { $0.popular }.prefix(2).map(\.id))
        }
        // CI chụp màn bài khấn: qa_prayer nạp thông tin mẫu (không lưu).
        if d.string(forKey: "qa_prayer") != nil {
            fields = ["ten_nguoi_khan": "Nguyễn Văn An", "dia_chi": "phường Láng, Hà Nội", "ho_gia_dinh": "Nguyễn"]
        }
    }

    /// Đọc lại sau khi mở tệp sao lưu hoặc xóa dữ liệu.
    func reload() {
        favorites = d.stringArray(forKey: "vk.fav") ?? []
        recents = d.stringArray(forKey: "vk.recent") ?? []
        fields = d.dictionary(forKey: "vk.fields") as? [String: String] ?? [:]
    }

    func isFavorite(_ id: String) -> Bool { favorites.contains(id) }

    func toggleFavorite(_ id: String) {
        if let i = favorites.firstIndex(of: id) { favorites.remove(at: i) } else { favorites.insert(id, at: 0) }
        d.set(favorites, forKey: "vk.fav")
    }

    // MARK: ô điền (như VanKhanStore Android: "fields" chung; người mất theo bài "b:…" hoặc theo giỗ "e:…")

    @Published private(set) var fields: [String: String] = UserDefaults.standard.dictionary(forKey: "vk.fields") as? [String: String] ?? [:]

    func person(_ key: String) -> [String: String] { d.dictionary(forKey: "vk.\(key)") as? [String: String] ?? [:] }

    /// Lưu ô chung (bỏ ô về người mất) và người mất theo [personKey].
    func save(fields new: [String: String], personKey: String, person p: [String: String]) {
        var f = fields
        for (k, v) in new where !PrayerFill.shared.PRIVATE_FIELDS.contains(k) {
            let t = v.trimmingCharacters(in: .whitespaces)
            if t.isEmpty { f.removeValue(forKey: k) } else { f[k] = t }
        }
        fields = f
        d.set(f, forKey: "vk.fields")
        var old = person(personKey)
        for (k, v) in p {
            let t = v.trimmingCharacters(in: .whitespaces)
            if t.isEmpty { old.removeValue(forKey: k) } else { old[k] = t }
        }
        d.set(old, forKey: "vk.\(personKey)")
        objectWillChange.send()
    }

    /// Chọn ngay trong bài (bố mẹ còn hay đã khuất…): lưu chỉ số.
    func saveChoice(_ key: String, _ index: Int) {
        fields[key] = String(index)
        d.set(fields, forKey: "vk.fields")
    }

    func opened(_ id: String) {
        recents.removeAll { $0 == id }
        recents.insert(id, at: 0)
        recents = Array(recents.prefix(8))
        d.set(recents, forKey: "vk.recent")
    }
}

/// Màn Văn khấn (VkList Android): ô tìm, lễ sắp tới (cả giỗ trong tab Sự kiện), bài nhà tôi, đọc gần đây, bài hay dùng, theo dịp.
struct VanKhanView: View {
    @ObservedObject private var prefs = VanKhanPrefs.shared
    @ObservedObject private var events = EventStore.shared
    @State private var query = ""
    @State private var allPopular = false
    @State private var openMore: Int?
    @State private var reading: VkOpen?

    private var today: Int32 { AppZone.todayJd() }
    private var cat: VanKhanCatalog { VanKhanCatalog.shared }

    var body: some View {
        let upcoming = cat.upcoming(today: today, events: events.events, days: 21, max: 3)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                searchBox
                if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                    let results = cat.search(query: query)
                    VStack(alignment: .leading, spacing: 0) {
                        if results.isEmpty {
                            Text("Không tìm thấy bài nào. Thử gõ: giỗ, rằm, ông táo, nhập trạch, cúng xe…")
                                .font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.vertical, 8)
                        }
                        ForEach(Array(results.enumerated()), id: \.element.id) { i, p in
                            if i > 0 { Hairline() }
                            VkRowView(title: p.name, sub: p.sub) { open(p.id, jd: today) }
                        }
                    }
                    .card()
                } else {
                    if !upcoming.isEmpty { soonCard(upcoming) }
                    let fav = cat.entries(ids: prefs.favorites)
                    if !fav.isEmpty { listCard("Bài nhà tôi", fav) }
                    let rec = cat.entries(ids: prefs.recents.filter { !prefs.favorites.contains($0) }).prefix(3)
                    if !rec.isEmpty { listCard("Đọc gần đây", Array(rec)) }
                    popularCard(except: upcoming.flatMap { $0.rows.map(\.id) })
                    catsCard
                    Text("\(cat.all.count) bài (vài bài có ở hai nhóm) · biên soạn theo phong tục truyền thống và sách Văn khấn cổ truyền Việt Nam. Đọc được cả khi không có mạng.")
                        .font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity).padding(.horizontal, 12).padding(.top, 4)
                }
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(LAColor.bg.ignoresSafeArea())
        .thayFloat("Văn khấn", suggestions: ["Sắp tới nhà tôi cần cúng gì?", "Mâm cúng rằm, mùng một gồm những gì?"],
                   extra: { "Đang ở trang Văn khấn." })
        .navigationTitle("Văn khấn")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LAColor.bg, for: .navigationBar)
        .tint(LAColor.lunar)
        .sheet(item: $reading) { r in PrayerSheet(id: r.id, jd: r.jd, tab: 0, eventId: r.eventId) }
    }

    private func open(_ id: String, jd: Int32, eventId: String? = nil) {
        prefs.opened(id)
        reading = VkOpen(id: id, jd: jd, eventId: eventId)
    }

    private var searchBox: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundColor(LAColor.ink3)
            TextField("Tìm bài: giỗ, rằm, nhập trạch…", text: $query)
                .font(LAType.body).foregroundColor(LAColor.ink)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(LAColor.control) }
                    .accessibilityLabel("Xóa ô tìm")
            }
        }
        .padding(.horizontal, 14).frame(minHeight: 50)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(LAColor.line, lineWidth: 1))
    }

    private func soonCard(_ list: [VkOccasion]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Lễ sắp tới").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            ForEach(Array(list.enumerated()), id: \.offset) { k, o in
                soonItem(k, o)
            }
        }
        .card()
    }

    private static let weekdays = ["Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy", "Chủ nhật"]

    @ViewBuilder private func soonItem(_ k: Int, _ o: VkOccasion) -> some View {
        let expanded: Bool = k == 0 || openMore == k
        let left: Int = Int(o.jd - today)
        let whenText: String = left == 0 ? "hôm nay" : (left == 1 ? "ngày mai" : "còn \(left) ngày")
        let s = LunarCalendar.shared.jdToDate(jd: o.jd)
        let l = EventText.shared.lunarOf(jd: o.jd)
        let wd: String = Self.weekdays[Int(HomeTextKt.weekdayIndex(jd: o.jd))]
        let dateText: String = "\(wd) \(s.day)/\(s.month)"
        let lunarText: String = "\(l.day)/\(l.month) âm"
        if k > 0 { Hairline() }
        if !expanded {
            Button { withAnimation(.easeInOut(duration: 0.2)) { openMore = k } } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(o.label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        Text("\(dateText) · \(lunarText) · \(whenText)").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                    Spacer()
                    Image(systemName: "chevron.down").font(.system(size: 14, weight: .bold)).foregroundColor(LAColor.lunar)
                }
                .frame(minHeight: 56).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(o.label).font(k == 0 ? LAType.title : LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                (Text("\(dateText) · ") + Text(lunarText).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar) + Text(" · \(whenText)"))
                    .font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(o.rows.enumerated()), id: \.offset) { i, r in
                    soonRow(i, r, o)
                }
            }
            if o.ordered {
                Text("Khấn lần lượt theo số. Nhà chỉ có một ban thờ thì khấn bài Gia tiên là đủ.").font(LAType.label).foregroundColor(LAColor.ink2)
            }
        }
    }

    @ViewBuilder private func soonRow(_ i: Int, _ r: VkRow, _ o: VkOccasion) -> some View {
        if i > 0 { Hairline() }
        VkRowView(title: r.title, sub: r.sub.isEmpty ? nil : r.sub, number: o.ordered ? i + 1 : nil) { open(r.id, jd: o.jd, eventId: r.eventId) }
    }

    private func listCard(_ title: String, _ list: [VkEntry]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(LAType.title).foregroundColor(LAColor.ink).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
            ForEach(Array(list.enumerated()), id: \.element.id) { i, p in
                if i > 0 { Hairline() }
                VkRowView(title: p.name, sub: p.sub) { open(p.id, jd: today) }
            }
        }
        .card()
    }

    private func popularCard(except: [String]) -> some View {
        let pop = cat.popular(except: except)
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Hay dùng").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                if pop.count > 5 {
                    Button(allPopular ? "Thu gọn" : "Cả \(pop.count) bài") { withAnimation { allPopular.toggle() } }
                        .font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44)
                }
            }
            .padding(.bottom, 4)
            ForEach(Array((allPopular ? pop : Array(pop.prefix(5))).enumerated()), id: \.element.id) { i, p in
                if i > 0 { Hairline() }
                VkRowView(title: p.name, sub: p.sub) { open(p.id, jd: today) }
            }
        }
        .card()
    }

    private var catsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Theo dịp").font(LAType.title).foregroundColor(LAColor.ink).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
            ForEach(Array(cat.cats().enumerated()), id: \.element.key) { i, c in
                if i > 0 { Hairline() }
                NavigationLink(value: "vk:\(c.key)") {
                    HStack(spacing: 14) {
                        Image(systemName: VkLook.icon(c.key)).font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.lunar)
                            .frame(width: 44, height: 44)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.gold.opacity(0.16)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(c.label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(c.hint).font(LAType.label).foregroundColor(LAColor.ink2)
                        }
                        Spacer(minLength: 4)
                        Text("\(c.count) bài").font(LAType.label).foregroundColor(LAColor.ink2)
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.lunar)
                    }
                    .frame(minHeight: 64).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

/// Một nhóm "Theo dịp" (VkCategory Android).
struct VanKhanCategoryView: View {
    let key: String
    @ObservedObject private var prefs = VanKhanPrefs.shared
    @State private var reading: VkOpen?

    var body: some View {
        let list = VanKhanCatalog.shared.inCategory(key: key)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(list.enumerated()), id: \.element.id) { i, p in
                    if i > 0 { Hairline() }
                    VkRowView(title: p.name, sub: p.sub, pinned: prefs.isFavorite(p.id)) {
                        prefs.opened(p.id)
                        reading = VkOpen(id: p.id, jd: AppZone.todayJd())
                    }
                }
            }
            .card()
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle(VanKhanCatalog.shared.catLabel(key: key))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LAColor.bg, for: .navigationBar)
        .tint(LAColor.lunar)
        .sheet(item: $reading) { r in PrayerSheet(id: r.id, jd: r.jd, tab: 0) }
    }
}

struct VkOpen: Identifiable {
    let id: String
    let jd: Int32
    var eventId: String? = nil
}

struct VkRowView: View {
    let title: String
    let sub: String?
    var number: Int? = nil
    var pinned = false
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if let n = number {
                    Text("\(n)").font(LAType.labelStrong).foregroundColor(LeInk.on)
                        .frame(width: 26, height: 26).background(Circle().fill(LeInk.button))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.leading)
                    if let s = sub, !s.isEmpty {
                        Text(s).font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 4)
                if pinned { Image(systemName: "pin.fill").font(.system(size: 12)).foregroundColor(LAColor.lunar).accessibilityLabel("Đã ghim") }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink3)
            }
            .frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

enum VkLook {
    static func icon(_ key: String) -> String {
        switch key {
        case "gia": return "house.and.flag"
        case "tt": return "dollarsign.circle"
        case "tet": return "sparkles"
        case "phat": return "building.columns"
        case "vong": return "moon.stars"
        case "tang": return "leaf"
        case "nha": return "house"
        case "cv": return "briefcase"
        case "cauan": return "star"
        default: return "book"
        }
    }
}
