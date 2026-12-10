import SwiftUI
import LichAmCore

/// Giấy dó của Tử vi năm (Dzo Android).
private enum Dzo {
    static let bg = LAColor.dyn(0xF8F1E1, 0x2A261F)
    static let line = LAColor.dyn(0xCDBB94, 0x4A4334)
    static let ink = LAColor.dyn(0x3A2A12, 0xEDE0C2)
    static let ink2 = LAColor.dyn(0x6E5A3A, 0xBFAE8A)
}

private let goodC = LAColor.scoreGood

private func grColor(_ g: Int) -> Color {
    switch g { case 0, 1: return goodC; case 2: return LAColor.ink; default: return LAColor.ink2 }
}

/// Người xem Tử vi năm: [female] nil là chưa biết; [married] 1 / 0 / -1; [call] cách gọi trong câu.
private struct YWho: Identifiable, Equatable {
    let id: String, chip: String, year: Int, female: Bool?, married: Int, call: String
    var nm: String {
        if id == "me" { return "bạn" }
        if id.hasPrefix("y:") { return "tuổi \(TuViUi.shared.canChiYear(y: Int32(year))) \(year)" }
        return chip.components(separatedBy: " · ").first ?? chip
    }
}

private struct VKOpen: Identifiable { let id: String }
private struct MonthPick: Identifiable { let id: Int }

struct TuViNamView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dts
    @ObservedObject private var profile = ProfileStore.shared
    @ObservedObject private var family = FamilyStore.shared
    @ObservedObject private var events = EventStore.shared
    @State private var sel: String
    @State private var other: Int
    @State private var pick: String?
    @State private var genders: [String: Bool]
    @State private var viewYear: Int
    @State private var why = false
    @State private var allMonths = false
    @State private var saved: Set<String> = []
    @State private var month: MonthPick?
    @State private var vk: VKOpen?
    @State private var route = ""
    @State private var going = false
    private static let d = UserDefaults.standard
    private let ui = TuViNamUi.shared

    init(year: Int? = nil) {
        let today = AppZone.todayJd()
        _sel = State(initialValue: Self.d.string(forKey: "tuvinam.sel") ?? "me")
        _other = State(initialValue: Self.d.integer(forKey: "tuvinam.other"))
        var g: [String: Bool] = [:]
        for (k, v) in Self.d.dictionaryRepresentation() where k.hasPrefix("tuvinam.g:") { g[String(k.dropFirst(10))] = (v as? Bool) ?? false }
        _genders = State(initialValue: g)
        let cur = Int(TuViNamUi.shared.curYear(today: today))
        let qa = Self.d.integer(forKey: "qa_tvn_year")
        let want = year ?? (qa > 0 ? qa : nil)
        _viewYear = State(initialValue: want.flatMap { $0 == cur || $0 == cur + 1 ? $0 : nil } ?? Int(TuViNamUi.shared.defaultYear(today: today)))
        _why = State(initialValue: Self.d.bool(forKey: "qa_tvn_why"))
        _allMonths = State(initialValue: Self.d.bool(forKey: "qa_tvn_all"))
    }

    private var today: Int32 { AppZone.todayJd() }
    private var curYear: Int { Int(ui.curYear(today: today)) }

    private var people: [YWho] {
        var p: [YWho] = []
        let cy = { (y: Int) in TuViUi.shared.canChiYear(y: Int32(y)) }
        if let b = profile.birthYear { p.append(YWho(id: "me", chip: "Bạn · \(cy(b))", year: b, female: profile.female ?? genders["me"], married: -1, call: "của tôi")) }
        for m in family.members where m.year > 0 {
            let rel = Family.shared.relation(code: m.relation).label
            let n = m.name.isEmpty ? rel : m.name
            let id = "fam:\(m.id)"
            p.append(YWho(id: id, chip: "\(n) · \(cy(Int(m.year)))", year: Int(m.year), female: m.gender >= 0 ? m.gender == 1 : genders[id],
                          married: Int(ui.marriedOf(relation: m.relation)), call: "của \(n)"))
        }
        if other > 0 && other != profile.birthYear {
            p.append(YWho(id: "y:\(other)", chip: "Tuổi \(cy(other)) \(other)", year: other, female: genders["y:\(other)"], married: -1, call: "tuổi \(cy(other)) \(other)"))
        }
        return p
    }
    private var who: YWho? { people.first { $0.id == sel } ?? people.first { $0.id == "me" } ?? people.first }
    private func select(_ id: String) { sel = id; Self.d.set(id, forKey: "tuvinam.sel") }
    private func setFemale(_ id: String, _ f: Bool) { Self.d.set(f, forKey: "tuvinam.g:\(id)"); genders[id] = f }
    private func save(_ key: String, _ list: [UserEvent]) { guard !saved.contains(key) else { return }; saved.insert(key); list.forEach { events.save($0) } }

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: "Tử vi năm") { dismiss() }
            ScrollViewReader { proxy in ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Color.clear.frame(height: 0).id("top")
                    chips
                    yearSeg
                    renewCard
                    if let w = who {
                        if let f = w.female { yearBody(TuViNamUi.shared.reading(birthYear: Int32(w.year), lunarYear: Int32(viewYear), female: f), w) { id in
                            select(id); withAnimation { proxy.scrollTo("top", anchor: .top) }
                        } jumpNext: { viewYear += 1; withAnimation { proxy.scrollTo("top", anchor: .top) } } }
                        else { genderAsk(w) }
                    } else { askYear }
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            } }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, TVInk.tone)
        .toolbar(.hidden, for: .navigationBar)
        .thayFloat("Tử vi năm", extra: { "Đang ở trang Tử vi năm." })
        .sheet(item: Binding(get: { pick.map { VKOpen(id: $0) } }, set: { pick = $0?.id })) { p in
            let me = p.id == "me"
            YearPickerSheet(title: me ? "Năm sinh của bạn" : "Xem cho tuổi khác",
                            note: me ? "Năm sinh âm lịch. Sinh tháng 1, tháng 2 dương lịch trước Tết thì tính năm trước." : "Chọn năm sinh âm lịch của người cần xem. Năm sinh của bạn không đổi.",
                            year: (me ? profile.birthYear : (other > 0 ? other : nil)) ?? 1990) { y in
                if me { profile.birthYear = y; select("me") } else { other = y; Self.d.set(y, forKey: "tuvinam.other"); select("y:\(y)") }
            }
        }
        .sheet(item: $vk) { v in PrayerSheet(id: v.id, jd: today, tab: 0) }
        .sheet(item: $month) { m in
            if let w = who, let f = w.female {
                TVNMonthSheet(r: TuViNamUi.shared.reading(birthYear: Int32(w.year), lunarYear: Int32(viewYear), female: f), month: m.id) { jd in
                    month = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { go("day:\(jd)") }
                }
            }
        }
        .navigationDestination(isPresented: $going) { destination }
    }

    @ViewBuilder private var destination: some View {
        if route == "xongdat" { XongDatView() }
        else if route == "tuvi" { TuViView() }
        else if route == "pick" { PickDaysView(purpose: Purpose.companion.ofCode(code: "CUNG_SAO_GIAI_HAN")) }
        else if route.hasPrefix("day:"), let jd = Int32(route.dropFirst(4)) { DayDetailView(jd: jd, todayJd: AppZone.todayJd()) }
        else { EmptyView() }
    }
    private func go(_ r: String) { route = r; going = true }

    private var chips: some View {
        ScrollViewReader { sp in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(people) { p in TVChip(text: p.chip, on: p.id == who?.id) { select(p.id) }.id(p.id) }
                    if profile.birthYear == nil { TVChip(text: "+ Năm sinh của bạn", on: false) { pick = "me" } }
                    TVChip(text: "+ Tuổi khác", on: false) { pick = "other" }
                }
                .padding(.horizontal, 1)
            }
            .onAppear { if let w = who { sp.scrollTo(w.id) } }
        }
    }

    private var yearSeg: some View {
        HStack(spacing: 4) {
            ForEach([curYear, curYear + 1], id: \.self) { y in
                let on = y == viewYear
                Button { viewYear = y } label: {
                    Text("\(TuViUi.shared.canChiYear(y: Int32(y))) \(String(y))").font(LAType.secondaryStrong).foregroundColor(on ? TVInk.on : LAColor.ink2)
                        .frame(maxWidth: .infinity, minHeight: 44).background(Capsule().fill(on ? LAColor.lunar : .clear)).contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .padding(4).background(Capsule().fill(LAColor.paper2))
    }

    private var askYear: some View {
        TVCard {
            Text("Tử vi năm theo tuổi của bạn").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Sao chiếu mệnh, hạn năm, Tam Tai, Thái Tuế, Kim Lâu, bốn mảng đời sống và mười hai tháng, tính theo năm sinh âm lịch và giới tính.").font(LAType.secondary).foregroundColor(LAColor.ink)
            Text("Sinh tháng 1, tháng 2 dương lịch trước Tết thì tính năm trước.").font(LAType.secondary).foregroundColor(LAColor.ink2)
            TVButton(text: "Chọn năm sinh") { pick = "me" }
        }
    }

    private func genderAsk(_ w: YWho) -> some View {
        TVCard {
            Text("Nam hay nữ?").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Sao chiếu mệnh và hạn năm tính theo tuổi và giới tính.").font(LAType.secondary).foregroundColor(LAColor.ink2)
            HStack(spacing: 10) {
                TVButton(text: "Nam", filled: false) { setFemale(w.id, false) }
                TVButton(text: "Nữ", filled: false) { setFemale(w.id, true) }
            }
        }
    }

    // MARK: Gia hạn nhắc sao

    private var renewList: [(String, UserEvent)] {
        let ids = events.events.map(\.id)
        let ny = Int32(viewYear)
        let keys = ui.renewKeys(eventIds: ids, newYear: ny, prefix: "tvn-sao:").map { ($0, false) } + ui.renewKeys(eventIds: ids, newYear: ny, prefix: "tvn-sao1:").map { ($0, true) }
        return keys.compactMap { key, once in
            guard let p = people.first(where: { $0.id == key }), let f = p.female else { return nil }
            let r = ui.reading(birthYear: Int32(p.year), lunarYear: ny, female: f)
            let chip = key == "me" ? "Bạn" : p.chip.components(separatedBy: " · ").first ?? p.chip
            if !once { return (chip, ui.saoMonthly(r: r, who: key, call: p.call, today: today)) }
            return ui.saoFirstDay(r: r) > today ? (chip, ui.saoOnce(r: r, who: key, call: p.call)) : nil
        }
    }

    @ViewBuilder private var renewCard: some View {
        let list = renewList
        let done = saved.contains("renew:\(viewYear)")
        if !list.isEmpty || done {
            TVCard(gap: 8) {
                Text("Năm \(TuViUi.shared.canChiYear(y: Int32(viewYear))): sao chiếu mệnh đổi").font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                if done { Text("Đã đặt nhắc cúng sao theo sao năm mới, xem ở tab Sự kiện.").font(LAType.secondary).foregroundColor(goodC) }
                else {
                    var names: [String] = []
                    let _ = list.forEach { if !names.contains($0.0) { names.append($0.0) } }
                    Text(ui.renewText(names: names, events: list.map(\.1), chips: list.map(\.0), newYear: Int32(viewYear))).font(LAType.secondary).foregroundColor(LAColor.ink)
                    TVButton(text: names.count == 1 ? "Đặt nhắc năm mới" : "Đặt nhắc năm mới cho \(names.count) người") {
                        save("renew:\(viewYear)", list.map(\.1) + [ui.renewNotice(year: Int32(viewYear))])
                    }
                }
            }
        }
    }

    // MARK: Thân trang

    private func hair() -> some View { Rectangle().fill(LAColor.line).frame(height: 1).padding(.vertical, 2) }

    private func linkRow(_ title: String, _ sub: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.lunar)
            }
            .padding(.vertical, 6).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func dzo<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10, content: c)
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Dzo.bg))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Dzo.line, lineWidth: 1))
    }

    private func ySeal(_ label: String, _ big: String, _ sub: String) -> some View {
        VStack(spacing: 1) {
            Text(label).font(LAType.label).foregroundColor(Dzo.ink2)
            Text(big).font(LAType.bodyStrong).foregroundColor(Dzo.ink).multilineTextAlignment(.center)
            Text(sub).font(LAType.label).foregroundColor(Dzo.ink2).multilineTextAlignment(.center)
        }
        .padding(.vertical, 8).padding(.horizontal, 4).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Dzo.line, lineWidth: 1))
    }

    private func miniCard(_ label: String, _ value: String, _ tag: String, _ positive: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(LAType.label).foregroundColor(LAColor.ink2)
            Text(value).font(LAType.title).foregroundColor(LAColor.ink)
            Text(tag).font(LAType.labelStrong).foregroundColor(positive ? goodC : LAColor.ink2)
                .padding(.horizontal, 8).padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 10).fill(positive ? goodC.opacity(0.12) : LAColor.paper2))
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(LAColor.line, lineWidth: 1))
    }

    @ViewBuilder private func yearBody(_ r: YearlyTuVi.Reading, _ w: YWho, onPick: @escaping (String) -> Void, jumpNext: @escaping () -> Void) -> some View {
        let yc = ui.check(r: r, married: Int32(w.married))
        let owner: String? = r.female ? w.nm : nil
        let known = people.filter { $0.female != nil }
        let canGender = w.id.hasPrefix("y:") || (w.id == "me" && profile.female == nil)
        let overallC: Color = r.overall.ordinal <= 1 ? goodC : r.overall.ordinal == 2 ? LAColor.gold : LAColor.ink3
        let top = Group {
            Text(ui.topLine(r: r)).font(LAType.labelStrong).tracking(0.3).foregroundColor(Dzo.ink2)
            Text(YearlyText.shared.headline(r: r)).font(LAType.title).foregroundColor(Dzo.ink).accessibilityAddTraits(.isHeader).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Circle().fill(overallC).frame(width: 10, height: 10)
                Text("Cả năm: \(r.overall.label)").font(LAType.bodyStrong).foregroundColor(grColor(Int(r.overall.ordinal)))
            }
            ForEach(Array(ui.summary(r: r, yc: yc).enumerated()), id: \.offset) { i, t in
                Text(t).font(i == 0 ? LAType.body : LAType.secondaryStrong).foregroundColor(Dzo.ink).fixedSize(horizontal: false, vertical: true)
            }
        }
        let essay = ui.essay(r: r)
        let rest = Group {
            Text(YearlyText.shared.brightSpot(r: r)).font(LAType.secondary).foregroundColor(goodC).fixedSize(horizontal: false, vertical: true)
            Text(ui.news(r: r, married: Int32(w.married))).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                ySeal("Tuổi", r.birth.label, r.birthNapAm.name)
                ySeal("Năm", r.year.label, r.yearNapAm.name)
            }
            if let e = essay { Text(e).font(LAType.body).foregroundColor(Dzo.ink).lineLimit(why ? nil : 3).fixedSize(horizontal: false, vertical: true) }
            Button { withAnimation(.easeInOut(duration: 0.2)) { why.toggle() } } label: {
                HStack {
                    Text(why ? "Thu gọn" : essay != nil ? "Đọc tiếp, vì sao như vậy?" : "Vì sao như vậy?").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: why ? "chevron.up" : "chevron.down").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.lunar)
                }
                .frame(minHeight: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if why { ForEach(YearlyText.shared.overview(r: r), id: \.self) { Text($0).font(LAType.secondary).foregroundColor(Dzo.ink).fixedSize(horizontal: false, vertical: true) } }
            if canGender { genderSwitch(r.female) { setFemale(w.id, $0) } }
        }
        if known.count >= 2 {
            dzo { top }
            familyCard(known, w, onPick: onPick)
            dzo { rest }
        } else {
            dzo { top; rest }
        }

        TVCard(gap: 6) {
            Text("So với năm \(TuViUi.shared.canChiYear(y: r.lunarYear - 1)) \(String(r.lunarYear - 1))").font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            ForEach(ui.compare(r: r, married: Int32(w.married)), id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
        }

        HStack(alignment: .top, spacing: 10) {
            miniCard("Sao chiếu mệnh", r.sao.label, ui.saoTag(r: r), r.saoNature == SaoNature.tot)
            if let h = r.han { miniCard("Hạn năm", h.label, "Nên chú ý", false) }
        }
        let cs = YearlyText.shared.cungSao(r: r)
        TVCard(gap: 8) {
            Text("Sao \(r.sao.label)").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
            Text(YearlyText.shared.sao(r: r)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Có cần cúng sao không?").font(LAType.label).foregroundColor(LAColor.ink2).accessibilityAddTraits(.isHeader)
                Text(cs.short_).font(LAType.bodyStrong).foregroundColor(cs == YearlyText.CungSao.nen ? LAColor.lunar : cs == YearlyText.CungSao.khong ? goodC : LAColor.ink)
                Text(YearlyText.shared.cungSaoLine(r: r)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2)).padding(.top, 4)
            if cs != YearlyText.CungSao.tre, let ref = YearlyText.shared.cungSaoRef(r: r) { Text(ref).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            if let h = r.han {
                hair()
                Text("Hạn \(h.label)").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                Text(YearlyText.shared.han(h: h, band: r.band)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
        }

        TVCard(gap: 10) {
            Text("Các mặt trong năm").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            ForEach(Array(ui.AREAS.enumerated()), id: \.offset) { i, a in
                if i > 0 { hair() }
                let g = Int(ui.areaGrade(r: r, a: a))
                (Text(YearlyText.shared.areaLabel(a: a, band: r.band)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                 + (g >= 0 ? Text(" · \(ui.grLabel(i: Int32(g)))").font(LAType.bodyStrong).foregroundColor(grColor(g)) : Text("")))
                Text(YearlyText.shared.area(r: r, a: a)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            hair()
            Text(YearlyText.shared.hopLine(r: r)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            Text(ui.colorLine(r: r)).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }

        TVCard(gap: 8) {
            Text("Năm \(String(r.lunarYear)) làm việc lớn được không?").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if yc.child { Text(yc.advice).font(LAType.secondary).foregroundColor(LAColor.ink) }
            else {
                ForEach(Array(ui.bigChecks(r: r, yc: yc, owner: owner).enumerated()), id: \.offset) { _, b in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: b.ok ? "checkmark" : "info.circle").font(.system(size: 15, weight: .semibold)).foregroundColor(b.ok ? goodC : LAColor.lunar).frame(width: 18).padding(.top, 2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(b.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(b.sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 4)
                }
                Text(ui.verdict(r: r, yc: yc, owner: owner)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4).fixedSize(horizontal: false, vertical: true)
                Text(YearlyText.shared.directions(r: r)).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }

        if r.tamTai != nil && !yc.child { tamTaiCard(r, w) }
        monthsCard(r)
        firstCard(r, w)
        Text(YearlyText.shared.thayDan(r: r)).font(LAType.body).foregroundColor(Dzo.ink).fixedSize(horizontal: false, vertical: true)
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Dzo.bg)).overlay(RoundedRectangle(cornerRadius: 16).stroke(Dzo.line, lineWidth: 1))
        peekCard(r, jumpNext: jumpNext)
        ShareLink(item: "Tử vi năm \(r.year.label) \(r.lunarYear) \(w.call): \(YearlyText.shared.headline(r: r)).\n" + ui.summary(r: r, yc: yc).joined(separator: "\n") + "\nGửi từ Lịch Âm") {
            TVButtonLabel(text: "Gửi tử vi năm \(w.call) cho người thân", filled: false)
        }
        VStack(alignment: .leading, spacing: 4) {
            Text("Cách tính").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            Text(ui.HOW).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private func genderSwitch(_ female: Bool, _ set: @escaping (Bool) -> Void) -> some View {
        HStack(spacing: 8) {
            Text("Xem cho").font(LAType.label).foregroundColor(Dzo.ink2)
            ForEach([(false, "Nam"), (true, "Nữ")], id: \.0) { f, t in
                let on = f == female
                Button { set(f) } label: {
                    Text(t).font(LAType.secondaryStrong).foregroundColor(on ? TVInk.on : Dzo.ink).padding(.horizontal, 16).frame(minHeight: 44)
                        .background(Capsule().fill(on ? LAColor.lunar : .clear)).overlay(Capsule().stroke(on ? .clear : Dzo.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
    }

    private func familyCard(_ known: [YWho], _ w: YWho, onPick: @escaping (String) -> Void) -> some View {
        let rs = known.map { ui.reading(birthYear: Int32($0.year), lunarYear: Int32(viewYear), female: $0.female!) }
        let adults = zip(known, rs).filter { !ui.isKid(r: $0.1) && ui.saoFirstDay(r: $0.1) > today }
        let must = adults.filter { ui.mustCung(r: $0.1) }
        let optional = adults.filter { !ui.mustCung(r: $0.1) }
        let kids = zip(known, rs).filter { ui.isKid(r: $0.1) }.map { $0.0.nm }
        let kidNote = kids.isEmpty ? "" : "; \(kids.joined(separator: ", ")) còn nhỏ, không nhắc"
        let large = dts >= .xxLarge
        return TVCard(gap: 4) {
            Text("Cả nhà năm \(TuViUi.shared.canChiYear(y: Int32(viewYear))) \(String(viewYear))").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(ui.familyCungSao(names: known.map(\.nm), rs: rs)).font(LAType.secondary).foregroundColor(LAColor.ink).padding(.bottom, 4).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(zip(known, rs).enumerated()), id: \.offset) { i, e in
                if i > 0 { hair() }
                Button { onPick(e.0.id) } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.0.chip).font(LAType.secondaryStrong).foregroundColor(e.0.id == w.id ? LAColor.lunar : LAColor.ink)
                            Text(ui.familyLine(r: e.1)).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                            if large { Text(e.1.overall.label).font(LAType.labelStrong).foregroundColor(grColor(Int(e.1.overall.ordinal))) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if !large { Text(e.1.overall.label).font(LAType.labelStrong).foregroundColor(grColor(Int(e.1.overall.ordinal))) }
                        Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.lunar)
                    }
                    .padding(.vertical, 6).frame(minHeight: 56).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if !must.isEmpty {
                hair()
                let key = "fam-must:\(viewYear)"
                linkRow("Nhắc ngày dâng sao đầu năm",
                        saved.contains(key) ? "Đã lưu \(must.count) lời nhắc vào Sự kiện, mỗi người một lần trong tháng Giêng"
                        : "\(ui.familyDays(rs: must.map(\.1), names: must.map { $0.0.nm })) (nên dâng), lưu vào Sự kiện" + (optional.isEmpty ? kidNote : "")) {
                    save(key, must.map { ui.saoOnce(r: $0.1, who: $0.0.id, call: $0.0.call) } + [ui.renewNotice(year: Int32(viewYear))])
                }
            }
            if !optional.isEmpty {
                hair()
                let key = "fam-opt:\(viewYear)"
                linkRow(must.isEmpty ? "Nhắc ngày dâng sao đầu năm (tùy chọn)" : optional.count == 1 ? "Nhắc thêm cho \(optional[0].0.nm) (tùy chọn)" : "Nhắc thêm người tùy chọn",
                        saved.contains(key) ? "Đã lưu \(optional.count) lời nhắc vào Sự kiện, mỗi người một lần trong tháng Giêng"
                        : "\(ui.familyDays(rs: optional.map(\.1), names: optional.map { $0.0.nm })); không bắt buộc, bật nếu muốn\(kidNote)") {
                    save(key, optional.map { ui.saoOnce(r: $0.1, who: $0.0.id, call: $0.0.call) } + [ui.renewNotice(year: Int32(viewYear))])
                }
            }
        }
    }

    private func tamTaiCard(_ r: YearlyTuVi.Reading, _ w: YWho) -> some View {
        let jd = ui.tamTaiDay(lunarYear: r.lunarYear, today: today)
        let key = "tamtai:\(w.id):\(r.lunarYear)"
        return TVCard(gap: 6) {
            Text("Năm Tam Tai: lệ thường làm gì?").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            ForEach(Array(YearlyText.shared.tamTaiCare(r: r).enumerated()), id: \.offset) { i, t in
                if i == 0 { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                else {
                    HStack(alignment: .top, spacing: 8) {
                        Text("•").font(LAType.secondary).foregroundColor(LAColor.lunar)
                        Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            hair()
            linkRow("Văn khấn cầu an đầu năm", "Lễ ở nhà, từ mùng Một đến Rằm tháng Giêng") { vk = VKOpen(id: ui.VK_CAU_AN_DAU_NAM) }
            hair()
            linkRow("Văn khấn cầu an tại chùa", "Khi lên chùa, đền dâng hương") { vk = VKOpen(id: ui.VK_CAU_AN_CHUA) }
            if jd > 0 {
                hair()
                linkRow("Nhắc ngày lễ cầu an", ui.tamTaiSub(jd: jd, saved: saved.contains(key))) { save(key, [ui.tamTaiReminder(r: r, who: w.id, call: w.call, jd: jd)]) }
            }
        }
    }

    private func monthsCard(_ r: YearlyTuVi.Reading) -> some View {
        let names = YearlyText.shared.MONTH_NAMES
        let cols = dts >= .xLarge ? 3 : 4
        let ms = r.months
        return TVCard(gap: 10) {
            Text("Mười hai tháng âm").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: cols), spacing: 6) {
                ForEach(Array(ms.enumerated()), id: \.offset) { _, m in
                    let hi = m.grade == YearlyTuVi.MonthGr.ratTot
                    let g = Int(m.grade.ordinal)
                    Button { month = MonthPick(id: Int(m.month)) } label: {
                        VStack(spacing: 2) {
                            HStack(spacing: 4) {
                                Text(names[Int(m.month) - 1]).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.8)
                                if m.saoKy { Circle().fill(LAColor.lunar).frame(width: 7, height: 7) }
                            }
                            Text(m.grade.label).font(LAType.labelStrong).foregroundColor(grColor(g)).multilineTextAlignment(.center).lineLimit(2)
                                .frame(minHeight: 36, alignment: .top)
                        }
                        .padding(.vertical, 6).padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 10).fill(hi ? goodC.opacity(0.1) : LAColor.paper))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(hi ? goodC.opacity(0.4) : LAColor.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Xem ngày tốt tháng \(names[Int(m.month) - 1])\(m.saoKy ? ", tháng kỵ sao" : "")")
                }
            }
            if let l = ui.saoKyLine(r: r) {
                HStack(spacing: 6) {
                    Circle().fill(LAColor.lunar).frame(width: 7, height: 7)
                    Text(l).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("Chạm vào một tháng để xem các ngày tốt với tuổi trong tháng.").font(LAType.label).foregroundColor(LAColor.ink2)
            ForEach(Array(ms.filter { allMonths || YearlyText.shared.notable(r: r, m: $0) }.enumerated()), id: \.offset) { _, m in
                (Text(ui.monthHead(m: m)).font(LAType.secondaryStrong) + Text(ui.monthBody(r: r, m: m)).font(LAType.secondary))
                    .foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            Button { withAnimation(.easeInOut(duration: 0.2)) { allMonths.toggle() } } label: {
                HStack(spacing: 4) {
                    Text(allMonths ? "Thu gọn" : "Xem đủ 12 tháng").font(LAType.secondaryStrong)
                    Image(systemName: allMonths ? "chevron.up" : "chevron.down").font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(LAColor.lunar).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func firstCard(_ r: YearlyTuVi.Reading, _ w: YWho) -> some View {
        let first = ui.saoFirstDay(r: r)
        let goodSao = r.saoNature == SaoNature.tot
        let kid = ui.isKid(r: r)
        let gm = ui.goodMonthsAhead(r: r, today: today).map { $0.int32Value }
        let k1 = "once:\(w.id):\(r.lunarYear)", k2 = "monthly:\(w.id):\(r.lunarYear)", k3 = "months:\(w.id):\(r.lunarYear)"
        return TVCard(gap: 4) {
            Text("Đầu năm nên làm").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            linkRow(goodSao ? "Văn khấn dâng sao đầu năm" : "Văn khấn dâng sao giải hạn", "Lễ vật, cách cúng và lời khấn") { vk = VKOpen(id: ui.VK_GIAI_HAN_SAO) }
            hair()
            if !kid {
                if first > today {
                    linkRow("Nhắc tôi ngày dâng sao đầu năm" + (ui.mustCung(r: r) ? "" : " (tùy chọn)"), ui.saoOnceSub(r: r, saved: saved.contains(k1))) {
                        save(k1, [ui.saoOnce(r: r, who: w.id, call: w.call), ui.renewNotice(year: r.lunarYear)])
                    }
                    hair()
                }
                linkRow("Cúng sao hằng tháng (tùy chọn)", saved.contains(k2) ? "Đã lưu vào Sự kiện: 17 giờ ngày \(r.sao.day) âm, đến hết năm \(r.year.label)"
                        : "Ngày \(r.sao.day) âm mỗi tháng đến hết năm \(r.year.label), lưu vào Sự kiện") {
                    save(k2, [ui.saoMonthly(r: r, who: w.id, call: w.call, today: today), ui.renewNotice(year: r.lunarYear)])
                }
                hair()
            }
            if !gm.isEmpty {
                let names = ui.monthNames(ms: gm.map { KotlinInt(int: $0) })
                linkRow("Nhắc khi vào tháng đẹp", saved.contains(k3) ? "Đã lưu: sáng mùng Một tháng \(names)" : "Tháng \(names): nhắc sáng mùng Một, lưu vào Sự kiện") {
                    save(k3, gm.map { ui.goodMonthReminder(r: r, who: w.id, call: w.call, month: $0) })
                }
                hair()
            }
            linkRow("Chọn ngày cúng sao", "Ngày tốt hợp tuổi \(r.birth.label)") { go("pick") }
            hair()
            linkRow("Chọn tuổi xông đất", "Tuổi hợp chủ nhà cho sáng mùng Một") { go("xongdat") }
            hair()
            linkRow("Tử vi hôm nay", "Ngày hợp, giờ tốt theo tuổi") { go("tuvi") }
        }
    }

    private func peekCard(_ r: YearlyTuVi.Reading, jumpNext: @escaping () -> Void) -> some View {
        let open = ui.nextYearOpen(today: today, viewYear: r.lunarYear)
        let key = "peek:\(r.lunarYear)"
        return TVCard(gap: 6) {
            Text("Hé lộ năm \(TuViUi.shared.canChiYear(y: r.lunarYear + 1)) \(String(r.lunarYear + 1))").font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(ui.nextLine(r: r)).font(LAType.secondary).foregroundColor(LAColor.ink)
            Text(ui.nextNews(r: r)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if open { linkRow("Xem tử vi năm \(String(r.lunarYear + 1))", ui.peekSub(open: true, saved: false, yearLabel: r.year.label), jumpNext) }
            else {
                linkRow("Nhắc tôi xem tử vi năm \(String(r.lunarYear + 1))", ui.peekSub(open: false, saved: saved.contains(key), yearLabel: r.year.label)) {
                    save(key, [ui.peekReminder(r: r)])
                }
            }
        }
    }
}

/// Bảng ngày tốt với tuổi trong một tháng âm.
private struct TVNMonthSheet: View {
    let r: YearlyTuVi.Reading
    let month: Int
    let onOpenDay: (Int32) -> Void
    var body: some View {
        let ui = TuViNamUi.shared
        let flat = ui.monthDays(r: r, month: Int32(month)).map { $0.int32Value }
        let days = stride(from: 0, to: flat.count - 1, by: 2).map { (flat[$0], flat[$0 + 1]) }
        let good = days.filter { $0.1 >= 3 }
        let usable = good.count < 3 ? Array(days.filter { $0.1 == 2 }.prefix(5)) : []
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text(ui.monthTitle(r: r, month: Int32(month))).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text(ui.monthSub(r: r, month: Int32(month))).font(LAType.secondary).foregroundColor(LAColor.ink2)
                if good.isEmpty { Text("Tháng này không có ngày Tốt với tuổi.").font(LAType.secondary).foregroundColor(LAColor.ink) }
                ForEach(good, id: \.0) { row($0.0, ui.gradeLabel(level: $0.1)) }
                if !usable.isEmpty {
                    Text("Ngày bình thường dùng được").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6)
                    ForEach(usable, id: \.0) { row($0.0, ui.gradeLabel(level: $0.1)) }
                }
                Text("Chạm một ngày để xem chi tiết giờ tốt, việc nên làm.").font(LAType.label).foregroundColor(LAColor.ink2).padding(.top, 6)
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }

    private func row(_ jd: Int32, _ g: String) -> some View {
        let ui = TuViNamUi.shared
        return Button { onOpenDay(jd) } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(ui.dayRowTitle(jd: jd)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(ui.dayRowSub(jd: jd)).font(LAType.label).foregroundColor(LAColor.lunar)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(g).font(LAType.labelStrong).foregroundColor(goodC)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.lunar)
            }
            .padding(.vertical, 6).frame(minHeight: 52).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
