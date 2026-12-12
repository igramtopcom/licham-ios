import SwiftUI
import LichAmCore

/// Tab Tiện ích, theo UtilitiesScreen Android (v2): đầu sơn mài kèm ngày âm dương · ô tìm · thanh nhóm dính đầu ·
/// "Hôm nay" (bốn ô kèm thông tin của hôm nay) · Bạn hay dùng · sáu nhóm Xem ngày, Thờ cúng, Tử vi, Phong thủy, Gia đình,
/// Chiêm tinh · Hỏi Thầy. Công cụ chưa có trên iPhone hiện mờ "Sắp có", vẫn tìm ra nhưng không bấm được.
///
/// "Hôm nay" như Android: Tử vi hôm nay, 12 cung, Gieo quẻ, Văn khấn (Văn khấn lên đầu từ hôm trước ngày lễ khấn); dịp Tết
/// (15 tháng Chạp đến rằm tháng Giêng) sáu ô: Tuổi xông đất hoặc Cúng sao giải hạn, Tử vi năm, 12 cung, Gieo quẻ, Tử vi, Văn khấn.
struct UtilitiesView: View {
    @State private var all = UserDefaults.standard.string(forKey: "qa_tools") == "all"
    @State private var path: [String] = UtilitiesView.qaPath()
    @State private var query = UtilitiesView.qaQuery()
    @FocusState private var focused: Bool
    @State private var checking = false
    @State private var selected = 0
    @State private var viewportH: CGFloat = 700
    @State private var useVersion = 0
    @ObservedObject private var profile = ProfileStore.shared
    @State private var scrolled = false
    @State private var soonName: String?
    /// Người nâng cấp từ app 2.x (còn khóa Flutter trong UserDefaults) mới cần lời nhắc "18 mục xem ngày nay ở đâu".
    @AppStorage("hintSeen") private var hintSeen = false
    @State private var upgraded = UserDefaults.standard.dictionaryRepresentation().keys.contains { $0.hasPrefix("flutter.") }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dts

    private var today: Int32 { AppZone.todayJd() }
    static let barH: CGFloat = 62
    private static let sections: [(String, HubTone?)] = [("Hôm nay", nil)] + HubTone.allCases.map { ($0.short, $0) }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack(alignment: .top) {
                GeometryReader { g in
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 12, pinnedViews: [.sectionHeaders]) {
                                header
                                searchField
                                if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                                    results(proxy)
                                } else {
                                    if focused { suggestions }
                                    if upgraded && !hintSeen { legacyHint(proxy) }
                                    Section(header: categoryBar(proxy)) {
                                        content(proxy)
                                    }
                                }
                            }
                            .padding(.bottom, 24)
                        }
                        .coordinateSpace(name: "hub")
                        .scrollDismissesKeyboard(.immediately)
                        .onPreferenceChange(SectionTop.self) { tops in
                            let hit = tops.filter { $0.key >= 0 && $0.value <= UtilitiesView.barH + 140 }.map(\.key).max() ?? 0
                            if hit != selected { selected = hit }
                            // Đầu tab ra khỏi màn thì danh sách lười có thể bỏ nó: không còn vị trí nghĩa là đã cuộn qua.
                            let past = tops[-1].map { $0 < -60 } ?? !tops.isEmpty
                            if past != scrolled { scrolled = past }
                        }
                        // Dải nền che sau thanh trạng thái để nội dung cuộn không lộ sau giờ, pin.
                        .overlay(alignment: .top) {
                            LAColor.bg.frame(height: g.safeAreaInsets.top).offset(y: -g.safeAreaInsets.top).allowsHitTesting(false)
                        }
                        .onAppear {
                            viewportH = g.size.height
                            if let s = UtilitiesView.qaScroll() {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { jump(proxy, s, animated: false) }
                            }
                        }
                    }
                }
            }
            .background(LAColor.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { code in
                if code == "vk" { VanKhanView() }
                else if code == "convert" { ConvertView() }
                else if code == "loban" { LoBanView() }
                else if code == "laban" { CompassView() }
                else if code == "xemtuoi" { XemTuoiView() }
                else if code == "xongdat" { XongDatView() }
                else if code == "sotet" { SoTetView() }
                else if code == "gieoque" { GieoQueView() }
                else if code == "tuvi" { TuViView() }
                else if code == "tuvinam" { TuViNamView() }
                else if code == "cunghd" { ZodiacView() }
                else if code == "thanso" { ThanSoView() }
                else if code == "datten" { DatTenView() }
                else if code == "laso" { LaSoView() }
                else if code == "tarot" { TarotView() }
                else if code == "bandosao" { NatalView() }
                else if code == "thay" { ThayView() }
                else if code == "widget" { WidgetPreviewView() }
                else if code.hasPrefix("thay:") { ThayView(initial: String(code.dropFirst(5))) }
                else if code == "laban:house" { CompassView(start: "measure", returnsHouse: true) }
                else if code.hasPrefix("laban:spot:") { CompassView(start: "measure", returnsHouse: true, spotRoom: String(code.dropFirst(11))) }
                else if code.hasPrefix("laban:") { CompassView(start: String(code.dropFirst(6))) }
                else if code.hasPrefix("day:"), let jd = Int32(code.dropFirst(4).split(separator: ":").first ?? "") {
                    let parts = code.split(separator: ":")
                    DayDetailView(jd: jd, todayJd: AppZone.todayJd(), askCode: parts.count > 2 ? String(parts[2]) : nil)
                }
                else if code.hasPrefix("huong:") { HuongView(roomCode: String(code.dropFirst(6))) }
                else if code.hasPrefix("vk:") { VanKhanCategoryView(key: String(code.dropFirst(3))) }
                else { PickDaysView(purpose: Purpose.companion.ofCode(code: code)) }
            }
            .onReceive(NotificationCenter.default.publisher(for: .openTool)) { n in
                if let r = n.object as? String { path = [r] }
            }
            .sheet(isPresented: $checking) {
                CheckDaySheet(today: today) { jd, code in
                    checking = false
                    path.append("day:\(jd)" + (code.map { ":" + $0 } ?? ""))
                }
            }
            .alert(soonName.map { "\($0) sắp có trên iPhone" } ?? "", isPresented: Binding(get: { soonName != nil }, set: { if !$0 { soonName = nil } })) {
                Button("Đã hiểu", role: .cancel) {}
            } message: {
                Text("Công cụ này đã có trên Android và đang được làm cho iPhone.")
            }
        }
    }

    // MARK: - CI

    /// CI: qa_pick mở thẳng một việc (mã Purpose); qa_vk mở Văn khấn ("list", "demo") hoặc một nhóm ("cat:gia");
    /// qa_convert mở Đổi ngày ("s" từ dương, "l" từ âm); qa_huong mở Xem hướng ở một việc (nha, giuong, bantho, bep, blv).
    private static func qaPath() -> [String] {
        if let c = UserDefaults.standard.string(forKey: "qa_convert"), !c.isEmpty {
            // Chỉ ghi khi khác: ghi UserDefaults làm SwiftUI dựng lại thanh tab, gọi lại hàm này, thành vòng lặp treo màn.
            if UserDefaults.standard.object(forKey: "convert.lunarFrom") as? Bool != (c == "l") {
                UserDefaults.standard.set(c == "l", forKey: "convert.lunarFrom")
            }
            return ["convert"]
        }
        if let c = UserDefaults.standard.string(forKey: "qa_pick"), !c.isEmpty { return [c] }
        if let h = UserDefaults.standard.string(forKey: "qa_huong"), !h.isEmpty { return ["huong:" + h] }
        if UserDefaults.standard.string(forKey: "qa_loban") == "1" { return ["loban"] }
        if UserDefaults.standard.string(forKey: "qa_laban") == "1" { return ["laban"] }
        if UserDefaults.standard.string(forKey: "qa_tuoi") == "1" { return ["xemtuoi"] }
        if UserDefaults.standard.string(forKey: "qa_xong") == "1" { return ["xongdat"] }
        if UserDefaults.standard.string(forKey: "qa_sotet") == "1" { return ["sotet"] }
        if UserDefaults.standard.string(forKey: "qa_gq") == "1" { return ["gieoque"] }
        if UserDefaults.standard.string(forKey: "qa_tuvi") == "1" { return ["tuvi"] }
        if UserDefaults.standard.string(forKey: "qa_tvn") == "1" { return ["tuvinam"] }
        if UserDefaults.standard.string(forKey: "qa_zd") == "1" { return ["cunghd"] }
        if UserDefaults.standard.string(forKey: "qa_ts") == "1" { return ["thanso"] }
        if UserDefaults.standard.string(forKey: "qa_dt") == "1" { return ["datten"] }
        if UserDefaults.standard.string(forKey: "qa_ls") == "1" { return ["laso"] }
        if UserDefaults.standard.string(forKey: "qa_tarot") == "1" { return ["tarot"] }
        if UserDefaults.standard.string(forKey: "qa_natal") != nil { return ["bandosao"] }
        if UserDefaults.standard.string(forKey: "qa_thay_demo") != nil { return ["thay"] }
        if ["1", "2"].contains(UserDefaults.standard.string(forKey: "qa_widget") ?? "") { return ["widget"] }
        if let v = UserDefaults.standard.string(forKey: "qa_vk"), !v.isEmpty {
            return v.hasPrefix("cat:") ? ["vk", "vk:" + v.dropFirst(4)] : ["vk"]
        }
        return []
    }

    /// CI: qa_hub "q:<từ>" điền sẵn ô tìm; "sec:<số>" cuộn tới một nhóm (1 Xem ngày … 6 Chiêm tinh).
    private static func qaQuery() -> String {
        guard let v = UserDefaults.standard.string(forKey: "qa_hub"), v.hasPrefix("q:") else { return "" }
        return String(v.dropFirst(2))
    }

    private static func qaScroll() -> Int? {
        guard let v = UserDefaults.standard.string(forKey: "qa_hub"), v.hasPrefix("sec:") else { return nil }
        return Int(v.dropFirst(4))
    }

    // MARK: - Đầu tab

    private var header: some View {
        let l = EventText.shared.lunarOf(jd: today)
        let big = dts >= .xxLarge
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(HubText.shared.eyebrow(jd: today, short: big).uppercased())
                    .font(LAType.caps).tracking(1.2).foregroundColor(HubGold)
                Text("Tiện ích").font(LAType.greeting).foregroundColor(HubCream)
                    .accessibilityAddTraits(.isHeader)
                Text(HubText.shared.lunarLine(jd: today)).font(LAType.secondary).foregroundColor(HubCream.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            LacquerSeal(fill: HubTone.ngay.fill, size: big ? 60 : 66) {
                VStack(spacing: 0) {
                    Text("\(l.day)").font(LAType.greeting).foregroundColor(HubCream)
                    if !big { Text("tháng \(l.month)").font(LAType.chip).foregroundColor(HubCream.opacity(0.8)) }
                }
            }
        }
        .padding(22)
        .background(LacquerBackground(fill: HubTone.ngay.fill))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .hubShadow(scheme)
        .padding(.horizontal, 16).padding(.top, 8)
        .accessibilityElement(children: .combine)
        .sectionAnchor(-1)
    }

    // MARK: - Tìm

    private var searchField: some View {
        let active = focused || !query.isEmpty
        return HStack(spacing: 12) {
            Image(systemName: "magnifyingglass").font(.system(size: 19, weight: .semibold)).foregroundColor(HubTone.ngay.ink)
                .accessibilityHidden(true)
            TextField("", text: $query, prompt: Text(dts >= .xLarge ? "Tìm: cưới hỏi, văn khấn" : "Tìm: cưới hỏi, văn khấn, hướng nhà").foregroundColor(LAColor.ink2))
                .font(LAType.body).foregroundColor(LAColor.ink)
                .focused($focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .accessibilityLabel("Tìm tiện ích")
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 22)).foregroundColor(LAColor.ink3)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Xóa tìm kiếm")
            }
        }
        .padding(.leading, 18).padding(.trailing, 6)
        .frame(minHeight: 56)
        .background(Capsule().fill(LAColor.paper))
        .overlay(Capsule().stroke(active ? HubTone.ngay.fill : LAColor.line, lineWidth: active ? 2 : 1.5))
        .shadow(color: Color.black.opacity(active || scheme == .dark ? 0 : 0.06), radius: 8, x: 0, y: 2)
        .contentShape(Capsule())
        .onTapGesture { focused = true }
        .padding(.horizontal, 16)
    }

    private var suggestions: some View {
        box(spacing: 10) {
            Text("Thử tìm").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(HubSearch.suggestions, id: \.self) { s in chip(s) { query = s } }
                }
            }
        }
    }

    private func legacyHint(_ proxy: ScrollViewProxy) -> some View {
        box(spacing: 10) {
            Text("Tìm Kết hôn, Dạm ngõ, Động thổ…?").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
            (Text("18 mục xem ngày của bản trước nay nằm trong nhóm ") + Text("Chọn ngày").bold()
                + Text(" bên dưới. Lịch tháng ở tab Lịch, ngày giỗ ở tab Sự kiện."))
                .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                chip("Xem 18 việc", strong: true) { hintSeen = true; openAllPurposes(proxy) }
                chip("Đã hiểu") { hintSeen = true }
            }
        }
    }

    @ViewBuilder private func results(_ proxy: ScrollViewProxy) -> some View {
        let found = HubSearch.find(query, entries: entries)
        if found.isEmpty {
            box(spacing: 8) {
                Text("Không tìm thấy “\(query.trimmingCharacters(in: .whitespaces))”").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                Text("Thử từ khóa ngắn hơn. Nếu bạn cần chọn ngày cho một việc:").font(LAType.secondary).foregroundColor(LAColor.ink2)
                chip("Xem đủ \(PurposeCatalog.shared.ALL.count) việc chọn ngày", strong: true) { openAllPurposes(proxy) }
                Text("Chưa thấy điều bạn cần? Hỏi Thầy Lão Đại:").font(LAType.label).foregroundColor(LAColor.ink2)
                let q = String(query.trimmingCharacters(in: .whitespaces).prefix(40))
                chip("Hỏi Thầy: “\(q)”") { run(.route("thay:" + q), key: "thay") }
            }
        } else {
            box(spacing: 4) {
                Text("\(found.count) kết quả").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                ForEach(Array(found.enumerated()), id: \.offset) { i, e in
                    if i > 0 { Rectangle().fill(LAColor.line2).frame(height: 1) }
                    resultRow(e)
                }
            }
        }
    }

    private func resultRow(_ e: HubEntry) -> some View {
        Button {
            focused = false
            if let go = e.go { run(go, key: e.key) }
        } label: {
            HStack(spacing: 12) {
                AppIcon(icon: e.icon, tone: e.tone, box: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text(e.title).font(LAType.body).foregroundColor(LAColor.ink)
                    Text(e.go == nil ? "Sắp có trên iPhone" : e.place).font(LAType.label).foregroundColor(LAColor.ink3)
                }
                Spacer(minLength: 4)
                if e.go != nil { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3) }
            }
            .padding(.vertical, 6).frame(minHeight: 60)
            .opacity(e.go == nil ? 0.55 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(e.go == nil)
        .accessibilityElement(children: .combine)
    }

    private func openAllPurposes(_ proxy: ScrollViewProxy) {
        all = true
        query = ""
        focused = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { jump(proxy, 1, animated: true) }
    }

    // MARK: - Thanh nhóm

    private func categoryBar(_ proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 0) {
            // Nút kính lúp đứng yên bên trái, chỉ hiện khi đã cuộn qua ô tìm.
            if scrolled {
                Button {
                    withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo("sec-1", anchor: .top) }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { focused = true }
                } label: {
                    Image(systemName: "magnifyingglass").font(.system(size: 19, weight: .semibold)).foregroundColor(HubTone.ngay.ink)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(LAColor.paper))
                        .overlay(Circle().stroke(LAColor.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .padding(.leading, 16).padding(.trailing, 2)
                .accessibilityLabel("Tìm tiện ích")
            }
        ScrollViewReader { row in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(UtilitiesView.sections.enumerated()), id: \.offset) { i, s in
                        let on = i == selected
                        Button { jump(proxy, i, animated: true) } label: {
                            HStack(spacing: 8) {
                                if let t = s.1, !on { RoundedRectangle(cornerRadius: 3).fill(t.fill).frame(width: 10, height: 10) }
                                Text(s.0).font(LAType.labelStrong).foregroundColor(on ? .white : LAColor.ink)
                            }
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(Capsule().fill(on ? (s.1?.fill ?? LAColor.accFill) : LAColor.paper))
                            .overlay(Capsule().stroke(on ? Color.clear : LAColor.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .id(i)
                        .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
                    }
                }
                .padding(.leading, scrolled ? 6 : 16).padding(.trailing, 16).padding(.vertical, 8)
            }
            .onChange(of: selected) { s in withAnimation(.easeInOut(duration: 0.2)) { row.scrollTo(max(0, s - 1), anchor: .leading) } }
        }
        }
        .frame(height: UtilitiesView.barH)
        .background(LAColor.bg)
        .overlay(alignment: .bottom) { Rectangle().fill(LAColor.line).frame(height: 1) }
    }

    /// Cuộn tới nhóm [i], chừa chỗ cho thanh nhóm dính đầu.
    private func jump(_ proxy: ScrollViewProxy, _ i: Int, animated: Bool) {
        focused = false
        if animated { withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo("sec\(i)", anchor: .top) } }
        else { proxy.scrollTo("sec\(i)", anchor: .top) }
    }

    // MARK: - Nội dung

    private func content(_ proxy: ScrollViewProxy) -> some View {
        let c = cells
        let byCode = Dictionary(uniqueKeysWithValues: c.purposes.map { ($0.key, $0) })
        let favs = favorites(c)
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                todayGrid
                if !favs.isEmpty { favoritesRow(favs) }
            }
            .sectionAnchor(0)

            CategoryCard(tone: .ngay) {
                if all {
                    ForEach(Array(PurposeCatalog.shared.GROUPS.enumerated()), id: \.offset) { _, g in
                        SubLabel(g.title)
                        IconGrid(cells: g.items.compactMap { byCode[$0.purpose.code] })
                    }
                } else {
                    SubLabel("Việc nhiều người xem")
                    IconGrid(cells: PurposeCatalog.shared.POPULAR.compactMap { byCode[$0.code] })
                }
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { all.toggle() }
                } label: {
                    HStack(spacing: 4) {
                        Text(all ? "Thu gọn" : "Xem tất cả \(PurposeCatalog.shared.ALL.count) việc").font(LAType.bodyStrong)
                        Image(systemName: all ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(HubTone.ngay.ink)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Capsule().fill(HubTone.ngay.bg))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16).padding(.top, 4)
                SubLabel("Tra ngày")
                IconGrid(cells: c.traNgay)
            }
            .padding(.horizontal, 16)
            .sectionAnchor(1)

            CategoryCard(tone: .thoCung) { IconGrid(cells: c.thoCung) }.padding(.horizontal, 16).sectionAnchor(2)
            CategoryCard(tone: .dong) { IconGrid(cells: c.dong) }.padding(.horizontal, 16).sectionAnchor(3)
            CategoryCard(tone: .phongThuy) { IconGrid(cells: c.phongThuy) }.padding(.horizontal, 16).sectionAnchor(4)
            CategoryCard(tone: .giaDinh) { IconGrid(cells: c.giaDinh) }.padding(.horizontal, 16).sectionAnchor(5)
            CategoryCard(tone: .chiem) { IconGrid(cells: c.chiem) }.padding(.horizontal, 16).sectionAnchor(6)
            askThay
        }
        .padding(.top, 4)
    }

    // MARK: - Hôm nay

    private var todayGrid: some View {
        let le = HubText.shared.nextLe(today: today)
        let t = today
        let l = LunarCalendar.shared.jdToLunar(dayNumber: t, timeZone: 7.0)
        let tet = (l.month == 12 && l.day >= 15) || (l.month == 1 && !l.isLeap && l.day <= 15)
        let tyYear = HubSearch.tuViYear(t)
        let birth = profile.birthYear
        let vk = FeaturedTile(tone: .thoCung, icon: .flat("VanKhan"), title: "Văn khấn", live: le.name, sub: le.line) { run(.route("vk"), key: "vankhan") }
        let tuvi = FeaturedTile(tone: .dong, icon: .flat("BanTin"), title: "Tử vi hôm nay",
                                live: birth.map { TuViUi.shared.tileTitle(year: Int32($0), today: t) } ?? "Bạn tuổi gì?",
                                sub: birth.map { TuViUi.shared.tileSub(year: Int32($0), today: t, hour: AppZone.hour()) } ?? HubText.shared.hyThan(jd: t)) { run(.route("tuvi"), key: "tuvi") }
        // Cùng mốc 12 giờ trưa với màn 12 cung: câu trên ô không đổi giữa ngày.
        let myJd = UserDefaults.standard.integer(forKey: "zodiac.myJd")
        let sign: Sign? = myJd > 0 ? ZodiacUi.shared.signForJd(jd: Int32(myJd)) : nil
        let zodiac = FeaturedTile(tone: .chiem, icon: .flat("HoangDao"), title: "12 cung hoàng đạo",
                                  live: sign.map { ZodiacUi.shared.name(s: $0) } ?? "Cung của bạn là gì?",
                                  sub: sign.map { ZodiacUi.shared.daily(sun: $0, jd: t, natal: nil).headline } ?? "Chọn ngày sinh để xem") { run(.route("cunghd"), key: "cunghd") }
        let gq = GQStore.shared
        let hex = (gq.today(0, t) ?? gq.today(1, t))?.hex ?? 0
        let que = FeaturedTile(tone: .dong, icon: .flat("GieoQue"), title: "Gieo quẻ", live: GieoQueUi.shared.liveLine(hex: Int32(hex), g: gq.garden(t)),
                               sub: "Một quẻ mỗi ngày") { run(.route("gieoque"), key: "gieoque") }
        var tiles: [FeaturedTile]
        if tet {
            // Dịp Tết (15 tháng Chạp đến rằm tháng Giêng) như Android: Tuổi xông đất (từ mùng 4 là Cúng sao giải hạn), Tử vi năm…
            // Lá số tử vi chưa có trên iPhone nên ô thứ ba tạm là 12 cung.
            let first: FeaturedTile
            if l.month == 1 && l.day >= 4 {
                let d = 15 - Int(l.day)
                first = FeaturedTile(tone: .thoCung, icon: HubIcon.purpose("CUNG_SAO_GIAI_HAN"), title: "Cúng sao giải hạn",
                                     live: "Rằm tháng Giêng" + (d == 0 ? " · hôm nay" : " · còn \(d) ngày"), sub: "Chọn ngày dâng sao đầu năm") {
                    run(.route("CUNG_SAO_GIAI_HAN"), key: "CUNG_SAO_GIAI_HAN")
                }
            } else {
                let next = Holidays.shared.nextTet(jd: t)
                let live = l.month == 1 ? "Mùng \(l.day) Tết" : "Tết \(TuViUi.shared.canChiYear(y: Int32(tyYear))) còn \(next.jd - t) ngày"
                first = FeaturedTile(tone: .thoCung, icon: .flat("XongDat"), title: "Tuổi xông đất", live: live, sub: "Chọn tuổi hợp gia chủ") { run(.route("xongdat"), key: "xongdat") }
            }
            let nam = FeaturedTile(tone: .dong, icon: .flat("TuViNam"), title: "Tử vi năm \(tyYear)",
                                   live: birth.map { "Tuổi \(TuViUi.shared.canChiYear(y: Int32($0))) · năm \(TuViUi.shared.canChiYear(y: Int32(tyYear)))" } ?? "Bạn tuổi gì?",
                                   sub: "Sao chiếu mệnh, việc lớn, mười hai tháng") { run(.route("tuvinam"), key: "tuvinam") }
            tiles = [first, nam, zodiac, que, tuvi, vk]
        } else {
            tiles = le.days <= 1 ? [vk, tuvi, zodiac, que] : [tuvi, zodiac, que, vk]
        }
        return VStack(alignment: .leading, spacing: 10) {
            Text("Hôm nay").font(LAType.emphasis).foregroundColor(LAColor.ink).padding(.horizontal, 20)
                .accessibilityAddTraits(.isHeader)
            if dts >= .xLarge {
                VStack(spacing: 10) { ForEach(0..<tiles.count, id: \.self) { tiles[$0] } }.padding(.horizontal, 16)
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(stride(from: 0, to: tiles.count, by: 2)), id: \.self) { i in
                        HStack(alignment: .top, spacing: 10) { tiles[i]; tiles[i + 1] }.fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func favoritesRow(_ list: [HubCell]) -> some View {
        let n = dts >= .xxLarge ? 3 : 4
        return VStack(alignment: .leading, spacing: 4) {
            Text("Bạn hay dùng").font(LAType.emphasis).foregroundColor(LAColor.ink).padding(.horizontal, 16)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: 0) {
                ForEach(list.prefix(n)) { cell in
                    Button(action: cell.action) {
                        VStack(spacing: 6) {
                            AppIcon(icon: cell.icon, tone: cell.tone, box: 52)
                            Text(cell.label).font(LAType.label).foregroundColor(LAColor.ink).multilineTextAlignment(.center).lineLimit(2)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
                ForEach(0..<max(0, n - list.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
            }
            .padding(.horizontal, 4)
        }
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper))
        .hubShadow(scheme)
        .padding(.horizontal, 16)
    }

    private var askThay: some View {
        Button { run(.route("thay"), key: "thay") } label: { askThayRow }.buttonStyle(.plain)
    }

    private var askThayRow: some View {
        box(spacing: 0) {
            HStack(spacing: 12) {
                AppIcon(icon: .flat("HoiThay"), tone: .ngay, box: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hỏi Thầy Lão Đại").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    Text("Hỏi Thầy chuyện ngày giờ, tuổi tác, phong tục.").font(LAType.label).foregroundColor(LAColor.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .frame(minHeight: 56)
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Mục và hành động

    enum Go { case route(String), tab(Int), checkDay }

    private func run(_ go: Go, key: String) {
        let d = UserDefaults.standard
        d.set(d.integer(forKey: "tools.use." + key) + 1, forKey: "tools.use." + key)
        useVersion += 1
        switch go {
        case .route(let r): path.append(r)
        case .tab(let t): NotificationCenter.default.post(name: .openTab, object: t)
        case .checkDay: checking = true
        }
    }

    private struct Cells {
        var purposes: [HubCell] = []
        var traNgay: [HubCell] = []
        var thoCung: [HubCell] = []
        var dong: [HubCell] = []
        var phongThuy: [HubCell] = []
        var giaDinh: [HubCell] = []
        var chiem: [HubCell] = []
        var all: [HubCell] { purposes + traNgay + thoCung + dong + phongThuy + giaDinh + chiem }
    }

    private var cells: Cells {
        func cell(_ key: String, _ tone: HubTone, _ icon: HubIcon, _ label: String, desc: String? = nil, _ go: Go) -> HubCell {
            HubCell(key: key, tone: tone, icon: icon, label: label, desc: desc) { run(go, key: key) }
        }
        func soon(_ key: String, _ tone: HubTone, _ icon: HubIcon, _ label: String) -> HubCell {
            HubCell(key: key, tone: tone, icon: icon, label: label, soon: true) { soonName = label.replacingOccurrences(of: "\n", with: " ") }
        }
        var c = Cells()
        c.purposes = PurposeCatalog.shared.ALL.map { it in
            cell(it.purpose.code, .ngay, HubIcon.purpose(it.purpose.code), HubText.shared.cellLabel(label: it.label), .route(it.purpose.code))
        }
        c.traNgay = [
            cell("checkday", .ngay, .flat("SoiNgay"), "Xem một ngày", .checkDay),
            cell("convert", .ngay, .flat("AmDuong"), "Đổi ngày\nâm dương", .route("convert")),
        ]
        c.thoCung = [
            cell("vankhan", .thoCung, .flat("VanKhan"), "Văn khấn", desc: "Bài khấn rằm, mùng một, giỗ, Tết, nhập trạch…", .route("vk")),
            cell("gio", .thoCung, .flat("Gio"), "Ngày giỗ", .tab(1)),
            cell("CUNG_SAO_GIAI_HAN", .thoCung, HubIcon.purpose("CUNG_SAO_GIAI_HAN"), "Cúng sao\ngiải hạn", .route("CUNG_SAO_GIAI_HAN")),
            cell("xongdat", .thoCung, .flat("XongDat"), "Tuổi xông đất", .route("xongdat")),
            cell("sotet", .thoCung, .flat("SoTet"), "Sổ Tết", desc: "Việc Tết theo phong tục, từ 23 tháng Chạp đến Rằm tháng Giêng", .route("sotet")),
        ]
        let tyYear = HubSearch.tuViYear(today)
        c.dong = [
            cell("tuvi", .dong, .flat("BanTin"), "Tử vi\nhôm nay", .route("tuvi")),
            cell("laso", .dong, .flat("LaSo"), "Lá số\ntử vi", .route("laso")),
            cell("gieoque", .dong, .flat("GieoQue"), "Gieo quẻ", .route("gieoque")),
            cell("tuvinam", .dong, .flat("TuViNam"), "Tử vi\nnăm \(tyYear)", .route("tuvinam")),
        ]
        c.phongThuy = [
            cell("h-nha", .phongThuy, .flat("HuongNha"), "Hướng nhà", .route("huong:nha")),
            cell("h-bep", .phongThuy, .flat("Bep"), "Hướng bếp", .route("huong:bep")),
            cell("h-giuong", .phongThuy, .flat("Giuong"), "Hướng giường", .route("huong:giuong")),
            cell("h-blv", .phongThuy, .flat("BanViec"), "Hướng bàn\nlàm việc", .route("huong:blv")),
            cell("h-bantho", .phongThuy, .flat("BanTho"), "Hướng\nbàn thờ", .route("huong:bantho")),
            cell("laban", .phongThuy, .flat("LaBan"), "La bàn", .route("laban")),
            cell("loban", .phongThuy, .flat("Thuoc"), "Thước Lỗ Ban", .route("loban")),
        ]
        c.giaDinh = [
            cell("xemtuoi", .giaDinh, .flat("TuoiHop"), "Xem tuổi hợp", .route("xemtuoi")),
            cell("datten", .giaDinh, .flat("DatTen"), "Đặt tên\ncho con", .route("datten")),
        ]
        c.chiem = [
            cell("bandosao", .chiem, .flat("BanDoSao"), "Bản đồ\nsao", .route("bandosao")),
            cell("cunghd", .chiem, .flat("HoangDao"), "12 cung\nhoàng đạo", .route("cunghd")),
            cell("thanso", .chiem, .flat("ThanSo"), "Thần số học", .route("thanso")),
            cell("tarot", .chiem, .flat("Tarot"), "Tarot", .route("tarot")),
        ]
        return c
    }

    /// Bạn hay dùng: tối đa 4 công cụ mở nhiều nhất (chỉ đếm trên máy), trừ công cụ đã có ô ở "Hôm nay".
    private func favorites(_ c: Cells) -> [HubCell] {
        _ = useVersion
        let featured: Set<String> = ["vankhan", "tuvi", "cunghd", "gieoque"]
        let d = UserDefaults.standard
        var seen = Set<String>()
        return c.all.filter { !$0.soon && !featured.contains($0.key) }
            .map { ($0, d.integer(forKey: "tools.use." + $0.key)) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
            .filter { seen.insert($0.key).inserted }
            .prefix(4).map { $0 }
    }

    /// Mục tìm kiếm: công cụ đang có (bấm được) và công cụ sắp có (chỉ hiện, không bấm).
    private var entries: [HubEntry] {
        var list: [HubEntry] = []
        for g in PurposeCatalog.shared.GROUPS {
            for it in g.items {
                let p = it.purpose
                list.append(HubEntry(key: p.code, title: it.label, place: "Xem ngày tốt · \(g.title)", icon: HubIcon.purpose(p.code), tone: .ngay,
                                     keywords: (HubSearch.oldNames[p.code] ?? []) + [p.displayName, p.shortName, "xem ngày tốt", "ngày tốt"], go: .route(p.code)))
            }
        }
        list += HubSearch.tools.map { t in
            HubEntry(key: t.key, title: t.title, place: t.place, icon: t.icon, tone: t.tone, keywords: t.keywords, go: t.route.map { r in
                r == "check" ? .checkDay : r == "today" ? .route("day:\(today)") : r.hasPrefix("tab:") ? .tab(Int(r.dropFirst(4)) ?? 0) : .route(r)
            })
        }
        return list
    }

    // MARK: - Khung nhỏ

    private func box<C: View>(spacing: CGFloat, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: spacing) { content() }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
            .hubShadow(scheme)
            .padding(.horizontal, 16)
    }

    private func chip(_ text: String, strong: Bool = false, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(strong ? LAType.secondaryStrong : LAType.secondary).foregroundColor(LAColor.acc)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(Capsule().fill(strong ? LAColor.accContainer : LAColor.paper))
                .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Vị trí các nhóm

private struct SectionTop: PreferenceKey {
    static var defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) { value.merge(nextValue()) { $1 } }
}

private extension View {
    /// Mốc cuộn tới của một nhóm (thanh nhóm) và báo vị trí đầu nhóm để tô chip đang xem.
    func sectionAnchor(_ i: Int) -> some View {
        background(GeometryReader { g in
            Color.clear.preference(key: SectionTop.self, value: [i: g.frame(in: .named("hub")).minY])
        })
        // Mốc nằm ngay trên đầu nhóm, cao bằng thanh nhóm: cuộn mốc lên đỉnh thì đầu nhóm vừa ló dưới thanh dính.
        .overlay(alignment: .top) {
            Color.clear.frame(height: UtilitiesView.barH + 10).id("sec\(i)").padding(.top, -(UtilitiesView.barH + 10)).allowsHitTesting(false)
        }
    }
}

// MARK: - Tìm kiếm

struct HubEntry {
    let key: String
    let title: String
    let place: String
    let icon: HubIcon
    let tone: HubTone
    let keywords: [String]
    let go: UtilitiesView.Go?
}

/// Tìm tiện ích không phân biệt dấu (ToolCatalog Android): mỗi từ gõ phải khớp đầu một từ trong tên hoặc từ khóa;
/// gõ có dấu thì so cả dấu. Mục chạy được xếp trước mục sắp có, mục có tên bắt đầu bằng từ gõ lên trước.
enum HubSearch {
    static let suggestions = ["dạm ngõ", "cúng sao", "văn khấn", "hướng nhà", "đổi ngày"]
    private static let filler: Set<String> = ["xem", "chon", "ngay", "tot", "dep", "cung", "van", "khan", "bai", "le", "tim"]

    /// Năm của "Tử vi năm" (defaultTuViYear Android): từ mùng Một tháng Mười âm là năm sau.
    static func tuViYear(_ today: Int32) -> Int {
        let l = EventText.shared.lunarOf(jd: today)
        return Int(l.month >= 10 ? l.year + 1 : l.year)
    }

    static func fold(_ s: String) -> String {
        s.lowercased().replacingOccurrences(of: "đ", with: "d")
            .folding(options: [.diacriticInsensitive], locale: Locale(identifier: "vi_VN"))
    }

    private static func words(_ s: String) -> [String] {
        s.split { !($0.isLetter || $0.isNumber) }.map(String.init)
    }

    static func find(_ query: String, entries: [HubEntry]) -> [HubEntry] {
        let seps = CharacterSet(charactersIn: " ,.;:/–-\t")
        let raw = query.lowercased().components(separatedBy: seps).filter { !$0.isEmpty }.map { (fold($0), $0) }
        let core = raw.filter { !filler.contains($0.0) }
        let ws = core.isEmpty ? raw : core
        guard let lead = ws.first?.0 else { return [] }
        let hits = entries.filter { e in
            let texts = [e.title] + e.keywords
            let plain = texts.flatMap { words(fold($0)) }
            let marked = texts.flatMap { words($0.lowercased()) }
            return ws.allSatisfy { f, orig in f != orig ? marked.contains { $0.hasPrefix(orig) } : plain.contains { $0.hasPrefix(f) } }
        }
        return hits.enumerated().sorted { a, b in
            let ka = (a.element.go == nil ? 1 : 0, fold(a.element.title).hasPrefix(lead) ? 0 : 1, a.offset)
            let kb = (b.element.go == nil ? 1 : 0, fold(b.element.title).hasPrefix(lead) ? 0 : 1, b.offset)
            return ka < kb
        }.map(\.element)
    }

    /// Tên mục cũ của app 2.x (gõ tên quen vẫn ra).
    static let oldNames: [String: [String]] = [
        "CUOI_HOI": ["kết hôn", "đám cưới", "ngày cưới", "lấy vợ", "lấy chồng", "cưới vợ", "gả con"],
        "DINH_HON": ["dạm ngõ", "ăn hỏi", "đính hôn", "lễ hỏi", "dạm hỏi"],
        "MUA_NHA_DAT": ["mua nhà", "mua đất", "nhà đất"],
        "DONG_THO": ["khởi công", "xây nhà", "làm nhà", "sửa nhà", "đổ móng"],
        "NHAP_TRACH": ["về nhà mới", "chuyển nhà"],
        "YEM_TRAN": ["trấn trạch", "yểm"],
        "KHAI_TRUONG": ["mở hàng", "mở cửa hàng", "khai trương"],
        "KY_HOP_DONG": ["hợp đồng", "giao dịch"],
        "NHAN_CONG": ["nhận công việc mới", "đi làm", "việc mới"],
        "THI_CU": ["phỏng vấn", "thi cử", "đi thi"],
        "DANG_KY_GIAY_TO": ["làm giấy tờ", "cccd", "hộ chiếu", "căn cước"],
        "XUAT_HANH": ["đi xa", "du lịch", "công tác"],
        "MUA_XE": ["lăn bánh", "nhận xe", "ô tô", "xe máy"],
        "CUNG_SAO_GIAI_HAN": ["cúng sao", "giải hạn", "dâng sao"],
        "CUU_MANG": ["cầu an", "làm phúc", "phóng sinh"],
        "SANG_CAT": ["cải táng", "bốc mộ", "động mộ", "dời mộ", "cải mộ", "sang tiểu"],
        "DOI_BAN_THO": ["chuyển bàn thờ", "chuyển bát hương", "bốc bát hương"],
        "LAP_BAN_THO": ["khai quang", "bàn thờ mới"],
        "DAT_BEP": ["sửa bếp", "đặt bếp", "dời bếp", "chuyển bếp", "bếp mới", "an táo", "ngày sửa bếp"],
        "KE_GIUONG": ["kê giường", "giường mới", "đổi giường", "chuyển giường", "an sàng", "ngày kê giường"],
    ]

    struct Tool {
        let key: String
        let title: String
        let place: String
        let icon: HubIcon
        let tone: HubTone
        let keywords: [String]
        /// Đích mở: route, "check" (Xem một ngày), "tab:<số>"; nil = sắp có.
        let route: String?
    }

    static let tools: [Tool] = [
        Tool(key: "checkday", title: "Ngày tốt xấu", place: "Xem ngày · xem một ngày cụ thể có tốt không", icon: .flat("SoiNgay"), tone: .ngay,
             keywords: ["ngày tốt xấu", "xem ngày", "tốt xấu", "chi tiết ngày"], route: "check"),
        Tool(key: "convert", title: "Đổi ngày âm dương", place: "Xem ngày", icon: .flat("AmDuong"), tone: .ngay,
             keywords: ["đổi ngày", "âm sang dương", "dương sang âm", "chuyển ngày", "lịch âm"], route: "convert"),
        Tool(key: "xuathanh", title: "Xuất hành hôm nay", place: "Tiện ích · giờ tốt, Hỷ Thần, Tài Thần", icon: .flat("XuatHanh"), tone: .ngay,
             keywords: ["hướng xuất hành", "giờ xuất hành", "hỷ thần", "tài thần", "lý thuần phong", "xuất hành"], route: "today"),
        Tool(key: "vankhan", title: "Văn khấn", place: "Thờ cúng · \(VanKhanCatalog.shared.all.count) bài", icon: .flat("VanKhan"), tone: .thoCung,
             keywords: ["bài khấn", "khấn", "cúng", "giỗ", "rằm", "mùng 1", "ông táo", "giao thừa", "nhập trạch", "thần tài"], route: "vk"),
        Tool(key: "gio", title: "Ngày giỗ, sự kiện → mở mục Sự kiện", place: "Đã chuyển sang mục Sự kiện", icon: .flat("Gio"), tone: .thoCung,
             keywords: ["nhắc ngày giỗ", "ngày giỗ", "sự kiện", "sinh nhật", "nhắc nhở"], route: "tab:1"),
        Tool(key: "lich", title: "Lịch tháng → mở mục Lịch", place: "Đã chuyển sang mục Lịch", icon: .flat("XemNgay"), tone: .ngay,
             keywords: ["lịch tháng", "lịch năm", "lịch vạn niên"], route: "tab:0"),
        Tool(key: "h-nha", title: "Hướng nhà, cửa chính", place: "Xem hướng hợp tuổi", icon: .flat("HuongNha"), tone: .phongThuy,
             keywords: ["xem hướng nhà", "hướng nhà", "hướng cửa", "hướng hợp tuổi", "hướng tốt", "cung phi", "bát trạch", "phong thủy", "hướng"], route: "huong:nha"),
        Tool(key: "h-giuong", title: "Hướng giường ngủ", place: "Xem hướng hợp tuổi", icon: .flat("Giuong"), tone: .phongThuy,
             keywords: ["hướng phòng ngủ", "kê giường", "đầu giường", "hướng giường", "phòng ngủ", "hướng"], route: "huong:giuong"),
        Tool(key: "h-bantho", title: "Hướng bàn thờ", place: "Xem hướng hợp tuổi", icon: .flat("BanTho"), tone: .phongThuy,
             keywords: ["đặt bàn thờ", "bàn thờ", "hướng"], route: "huong:bantho"),
        Tool(key: "h-bep", title: "Hướng bếp", place: "Xem hướng hợp tuổi", icon: .flat("Bep"), tone: .phongThuy,
             keywords: ["đặt bếp", "bếp nấu", "hướng bếp", "tọa hung hướng cát", "hướng"], route: "huong:bep"),
        Tool(key: "h-blv", title: "Hướng bàn làm việc", place: "Xem hướng hợp tuổi", icon: .flat("BanViec"), tone: .phongThuy,
             keywords: ["bàn làm việc", "bàn học", "hướng ngồi", "hướng"], route: "huong:blv"),
        Tool(key: "laban", title: "La bàn phong thủy", place: "Phong thủy", icon: .flat("LaBan"), tone: .phongThuy,
             keywords: ["la bàn", "đo hướng", "hướng nhà", "phong thủy"], route: "laban"),
        Tool(key: "loban", title: "Thước Lỗ Ban", place: "Phong thủy · cửa, bếp, bàn thờ", icon: .flat("Thuoc"), tone: .phongThuy,
             keywords: ["lỗ ban", "thước", "kích thước", "cửa đẹp", "thông thủy", "phủ bì"], route: "loban"),
        Tool(key: "xemtuoi", title: "Xem tuổi hợp", place: "Gia đình · cặp đôi, làm ăn", icon: .flat("TuoiHop"), tone: .giaDinh,
             keywords: ["xem tuổi", "tuổi hợp nhau", "hợp tuổi", "tuổi vợ chồng", "người yêu", "cặp đôi", "làm ăn", "hợp tác"], route: "xemtuoi"),
        Tool(key: "datten", title: "Đặt tên cho con", place: "Gia đình · gợi ý tên hợp mệnh", icon: .flat("DatTen"), tone: .giaDinh,
             keywords: ["đặt tên", "tên con", "tên cho bé", "kỵ húy", "phạm húy", "tên hay", "xem tên"], route: "datten"),
        Tool(key: "xongdat", title: "Chọn tuổi xông đất", place: "Thờ cúng · Tết, mùng 1", icon: .flat("XongDat"), tone: .thoCung,
             keywords: ["xông đất", "xông nhà", "đạp đất", "mở hàng tết", "tuổi xông đất", "tết"], route: "xongdat"),
        Tool(key: "sotet", title: "Sổ Tết", place: "Thờ cúng · việc Tết theo phong tục", icon: .flat("SoTet"), tone: .thoCung,
             keywords: ["sổ tết", "việc tết", "tết", "dọn nhà", "tảo mộ"], route: "sotet"),
        Tool(key: "gieoque", title: "Gieo quẻ", place: "Tử vi · rút quẻ, gieo đồng xu Kinh Dịch", icon: .flat("GieoQue"), tone: .dong,
             keywords: ["gieo quẻ", "quẻ", "xin quẻ", "rút quẻ", "xin xăm", "kinh dịch", "đồng xu"], route: "gieoque"),
        Tool(key: "laso", title: "Lá số tử vi", place: "Tử vi · lập lá số, 12 cung, đại vận", icon: .flat("LaSo"), tone: .dong,
             keywords: ["lá số", "tử vi trọn đời", "an sao", "đại vận", "cung mệnh"], route: "laso"),
        Tool(key: "tuvinam", title: "Tử vi năm", place: "Tử vi · sao chiếu mệnh, hạn năm, Tam tai, Thái Tuế", icon: .flat("TuViNam"), tone: .dong,
             keywords: ["tử vi năm", "sao chiếu mệnh", "sao hạn", "hạn năm", "vận hạn", "tam tai", "thái tuế", "kim lâu", "hoang ốc", "tuổi làm nhà"], route: "tuvinam"),
        Tool(key: "tuvi", title: "Tử vi hôm nay", place: "Tử vi · luận ngày theo tuổi", icon: .flat("BanTin"), tone: .dong,
             keywords: ["tử vi hôm nay", "tử vi hằng ngày", "tử vi ngày", "tử vi theo tuổi", "con giáp", "màu hợp", "quý nhân"], route: "tuvi"),
        Tool(key: "bandosao", title: "Bản đồ sao", place: "Chiêm tinh · bầu trời lúc bạn chào đời", icon: .flat("BanDoSao"), tone: .chiem,
             keywords: ["bản đồ sao", "natal chart", "birth chart", "cung mọc", "chiêm tinh", "12 nhà"], route: "bandosao"),
        Tool(key: "cunghd", title: "12 cung hoàng đạo", place: "Chiêm tinh · cung của bạn, hôm nay", icon: .flat("HoangDao"), tone: .chiem,
             keywords: ["cung hoàng đạo", "12 cung", "horoscope", "zodiac", "bạch dương", "kim ngưu", "song tử", "cự giải", "sư tử", "xử nữ",
                        "thiên bình", "thiên yết", "bọ cạp", "nhân mã", "ma kết", "bảo bình", "song ngư"], route: "cunghd"),
        Tool(key: "thanso", title: "Thần số học", place: "Chiêm tinh · số chủ đạo, năm cá nhân", icon: .flat("ThanSo"), tone: .chiem,
             keywords: ["thần số học", "số chủ đạo", "nhân số học", "năm cá nhân", "pitago", "pythagoras"], route: "thanso"),
        Tool(key: "tarot", title: "Tarot", place: "Chiêm tinh · lá hôm nay, trải bài chiêm nghiệm", icon: .flat("Tarot"), tone: .chiem,
             keywords: ["tarot", "bói bài", "lá bài hôm nay", "trải bài", "rút bài"], route: "tarot"),
        Tool(key: "thay", title: "Hỏi Thầy Lão Đại", place: "Hỏi chuyện ngày giờ, tuổi tác, phong tục", icon: .flat("HoiThay"), tone: .ngay,
             keywords: ["thầy lão đại", "hỏi thầy", "thầy", "lão đại", "hỏi đáp", "tư vấn", "hỏi"], route: "thay"),
    ]
}

// MARK: - Xem một ngày

/// Chọn một ngày bất kỳ rồi mở Chi tiết ngày (CheckDaySheet Android): hỏi việc trước (chip, cùng bộ việc của bộ chấm), rồi mở
/// Chi tiết ngày với thẻ đầu trả lời việc đó. "Chung" thì mở như thường.
struct CheckDaySheet: View {
    let today: Int32
    /// (jd, mã việc hoặc nil khi xem chung).
    let onPick: (Int32, String?) -> Void
    @State private var sel: Int32

    init(today: Int32, onPick: @escaping (Int32, String?) -> Void) {
        self.today = today
        self.onPick = onPick
        _sel = State(initialValue: today)
    }
    @State private var code = "TOT_XAU_CHUNG"
    @State private var more = false
    @Environment(\.dismiss) private var dismiss

    private var jd: Int32 { sel }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Xem cho việc gì?").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    let main = PurposeCardUi.shared.mainPurposes()
                    let inMain = main.contains { $0.code == code }
                    FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                        ForEach(more || !inMain ? PurposeCardUi.shared.allPurposes() : main, id: \.code) { p in
                            AgeChip(text: p.code == "TOT_XAU_CHUNG" ? "Chung" : p.shortName, on: p.code == code) { code = p.code }
                        }
                        if !more && inMain {
                            Button("Việc khác") { more = true }.font(LAType.labelStrong).foregroundColor(LAColor.acc).buttonStyle(.plain)
                                .padding(.horizontal, 10).frame(minHeight: 44)
                        }
                    }
                    DayPickBody(sel: $sel, purposeCode: code == "TOT_XAU_CHUNG" ? nil : code, markYear: ProfileStore.shared.birthYear)
                    Text("Âm lịch: \(HubText.shared.lunarLine(jd: jd))")
                        .font(LAType.secondary).foregroundColor(LAColor.lunar)
                    let chosen: Purpose? = code == "TOT_XAU_CHUNG" ? nil : Purpose.companion.ofCode(code: code)
                    Button { onPick(jd, chosen?.code) } label: {
                        Text("Xem ngày này" + (chosen.map { " cho \($0.shortName.lowercased())" } ?? "")).font(LAType.bodyStrong).foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Capsule().fill(LAColor.accFill))
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Xem một ngày")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
        }

    }
}
