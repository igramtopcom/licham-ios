import SwiftUI
import LichAmCore

/// Đỏ son của hướng tốt (goodColor Android); nền nhạt của ô tốt.
private let goodColor = LAColor.dyn(0xB3261E, 0xFF8A80)
private let goodBg = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0xFF8A80).withAlphaComponent(0.16) : UIColor(hex: 0xB3261E).withAlphaComponent(0.10) })
/// Đỏ son dấu triện trên đầu sơn mài (chữ kem trên 5:1).
private let sealRed = Color(hex: 0xA8281F)
/// Màu nhấn nhóm Phong thủy (HubToneTheme Android): nút, chip, viền nhấn theo xanh đá thay xanh lá.
private enum PT {
    static let acc = HubTone.phongThuy.ink
    static let accFill = HubTone.phongThuy.fill
    static let accLine = HubTone.phongThuy.accLine
    static let accContainer = HubTone.phongThuy.container
}
private let GRID: [[Int32]] = [[7, 0, 1], [6, -1, 2], [5, 4, 3]]

private func ki(_ v: Int32?) -> KotlinInt? { v.map { KotlinInt(int: $0) } }

/// Chữ có đoạn "**đậm**" (lời từ HuongUi): đoạn đậm dùng [bold].
private func md(_ s: String, _ font: Font = LAType.body, bold: Font = LAType.bodyStrong) -> Text {
    var out = Text("")
    for (i, part) in s.components(separatedBy: "**").enumerated() where !part.isEmpty {
        out = out + Text(part).font(i % 2 == 1 ? bold : font)
    }
    return out
}

private func roomIcon(_ r: HuongHopTuoi.Room) -> String {
    switch r {
    case .nha: return "house"
    case .giuong: return "bed.double"
    case .banTho: return "building.columns"
    case .bep: return "flame"
    default: return "lamp.desk"
    }
}

/// Lưu trên máy (HuongStore Android): hướng nhà, người nấu / chủ nhà / người sống cùng, đồ đã đo, người xem lần trước.
final class HuongPrefs: ObservableObject {
    static let shared = HuongPrefs()
    private let d = UserDefaults.standard
    @Published var house: HuongStore.House? { didSet { set(HuongStore.shared.houseJson(h: house), "huong.house") } }
    @Published var family: HuongStore.Family { didSet { saveFamily() } }
    @Published var owner: String? { didSet { set(owner, "huong.owner") } }
    var spots: [String: HuongStore.Spot] { HuongStore.shared.spotsOf(raw: d.string(forKey: "huong.spots")) }

    private init() {
        house = HuongStore.shared.houseOf(raw: d.string(forKey: "huong.house"))
        family = HuongStore.shared.familyOf(live: d.string(forKey: "huong.live"), host: d.string(forKey: "huong.host"), cook: d.string(forKey: "huong.cook"))
        owner = d.string(forKey: "huong.owner")
        // CI chụp màn: qa_house = số hướng (0 Bắc … 7 Tây Bắc).
        if let q = d.string(forKey: "qa_house").flatMap({ Int($0) }), (0...7).contains(q) { house = HuongStore.House(dir: Int32(q), deg: nil, jd: nil, time: nil) }
    }

    private func set(_ v: String?, _ k: String) { if let v { d.set(v, forKey: k) } else { d.removeObject(forKey: k) } }
    private func saveFamily() {
        set(HuongStore.shared.liveText(f: family), "huong.live")
        set(family.host, "huong.host")
        set(family.cook, "huong.cook")
    }
}

/// Xem hướng hợp tuổi (HuongHost Android): chọn người, 5 việc (nhà, giường, bàn thờ, bếp, bàn làm việc), mặt bát quái 8 hướng,
/// nhà bạn đang hướng gì, cách kê theo tường, nghĩa 8 hướng. Nhà, bàn thờ miễn phí; giường, bếp, bàn làm việc mở bằng lượt
/// xem đầy đủ miễn phí (Plus trên iPhone làm cùng StoreKit).
struct HuongView: View {
    @ObservedObject private var profile = ProfileStore.shared
    @ObservedObject private var familyStore = FamilyStore.shared
    @ObservedObject private var premium = Premium.shared
    @ObservedObject private var prefs = HuongPrefs.shared
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.dismiss) private var dismiss

    @State private var room: HuongHopTuoi.Room
    @State private var sel: String?
    @State private var form = false
    @State private var cookSel: String?
    @State private var deskSel: String?
    @State private var info = false
    @State private var cell: Int32?
    @State private var ask: UnlockAsk?
    @State private var plusSoon = false
    @State private var started = false

    init(roomCode: String) {
        _room = State(initialValue: HuongUi.shared.ROOMS.first { $0.code == roomCode } ?? .nha)
    }

    private var people: [HPerson] {
        HuongUi.shared.people(selfYear: Int32(profile.birthYear ?? 0), selfFemale: Int32(profile.genderCode), family: familyStore.members)
    }

    var body: some View {
        let ppl = people
        let person = HuongUi.shared.resolve(people: ppl, id: sel)
        VStack(spacing: 0) {
            header(person: person)
            ScrollViewReader { proxy in ScrollView {
                VStack(spacing: 14) {
                    if form || person == nil {
                        PersonForm(people: ppl, current: person) { p in
                            sel = p.id; prefs.owner = p.id; form = false; deskSel = nil
                        }
                    } else if let p = person {
                        one(p, ppl)
                        YearDirectionsCard().qaAnchor("year")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
            .onAppear {
                // CI: qa_huong_at cuộn tới một thẻ (check, how, wall, meaning, year).
                if let at = UserDefaults.standard.string(forKey: "qa_huong_at") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo("qa-" + at, anchor: .top) }
                }
            } }
            .id((form ? "f" : "o") + (sel ?? ""))
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, HubTone.phongThuy.tone)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { start(ppl) }
        .sheet(isPresented: $info) { InfoSheet() }
        .unlockAlerts($ask, plusSoon: $plusSoon)
    }

    private func start(_ ppl: [HPerson]) {
        guard !started else { return }
        started = true
        if ppl.contains(where: { $0.id == "me" }) { sel = "me" }
        else if let o = HuongUi.shared.resolve(people: ppl, id: prefs.owner) { sel = o.id }
        else { form = true }
    }

    private func header(person: HPerson?) -> some View {
        HStack(spacing: 4) {
            roundButton("chevron.left", "Quay lại") {
                if form && person != nil { form = false } else { dismiss() }
            }
            Text(form || person == nil ? "Xem hướng cho ai" : "Xem hướng hợp tuổi")
                .font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1)
                .frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
            roundButton("info.circle", "Cách xem") { info = true }
        }
        .padding(.horizontal, 8).frame(minHeight: 60)
    }

    private func roundButton(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.ink)
                .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }

    // MARK: - kết quả một người

    @ViewBuilder
    private func one(_ p: HPerson, _ ppl: [HPerson]) -> some View {
        let ui = HuongUi.shared
        let famView = ui.family(people: ppl, live: prefs.family.live.map { $0.sorted().joined(separator: ",") }, host: prefs.family.host, cook: prefs.family.cook)
        let host = famView.host ?? ppl.first { $0.id == "me" }
        let owner = host ?? p
        let cook = ui.cook(people: ppl, main: p, fam: famView, picked: cookSel)
        let desk = ui.resolve(people: ppl, id: deskSel) ?? p
        let q: HPerson = room == .bep ? cook : room == .banLamViec ? desk : p
        let item = Premium.item(.huong, room.name)
        let full = ui.free(r: room) || premium.open(item)
        let house = prefs.house
        let houseDir: Int32? = house?.dir
        let spot = prefs.spots[room.code]
        let spotDeg: Float? = spot.map { $0.deg }
        let kitchen: HuongHopTuoi.KitchenAdvice? = room == .bep ? ui.kitchen(owner: owner, cook: cook, houseDir: houseDir ?? -1, bepDeg: spotDeg ?? -1, todayJd: AppZone.todayJd()) : nil
        let roomPick: Int32? = (houseDir == nil || room == .bep || room == .nha) ? nil : HuongHousePlanKt.roomWallPick(p: q, room: room, houseDir: houseDir!, cell: nil)
        let strip = ui.strip(p: p)

        PersonStrip(title: strip.first as String? ?? "", sub: strip.second as String? ?? "", action: "Đổi người") { form = true }
        RoomTabs(on: room) { room = $0; cell = nil }
        if full {
            if room == .bep {
                let guessed = cookSel == nil && prefs.family.cook == nil
                WhoCard(title: "Ai nấu chính?", p: cook, people: ppl + (owner.quick ? [owner] : []),
                        hint: ui.cookHint(cook: cook, owner: owner, guessed: guessed),
                        lines: ui.cookCardLines(cook: cook, host: owner, houseDir: houseDir ?? -1, bepDeg: spotDeg ?? -1), lead: "Hướng bếp theo người nấu,") { ck in
                    let f = prefs.family
                    let liveIds = Set(famView.live.map(\.id))
                    let live: Set<String>? = (ck.quick || liveIds.contains(ck.id)) ? f.live : liveIds.union([ck.id])
                    prefs.family = HuongStore.Family(live: live, host: f.host, cook: ck.id)
                    cookSel = ck.id
                }
            }
            if room == .banLamViec {
                WhoCard(title: "Ai ngồi bàn này?", p: desk, people: ppl + (p.quick ? [p] : []), hint: ui.deskHint(desk: desk, p: p), lines: [], lead: "Đang xem theo") { d in
                    deskSel = d.id == p.id ? nil : d.id
                }
            }
            let pick: Int32? = kitchen.map { $0.pick.mouth } ?? roomPick.map { HuongHopTuoi.shared.dirFromWall(room: room, wall: $0) }
            let pickNote: String? = kitchen.flatMap { ui.heroKitchen(k: $0) } ?? roomPick.flatMap { HuongWallsKt.roomPickNote(p: q, room: room, houseDir: houseDir!, pickWall: $0, cell: nil) }
            HeroCard(p: q, room: room, hero: ui.hero(p: q, room: room, pick: ki(pick), pickNote: pickNote, houseDir: room == .nha ? nil : ki(houseDir)),
                     picked: room == .nha ? houseDir : nil, grid: dts >= .xLarge, hostNote: ui.hostNote(p: q, room: room, host: host),
                     onHost: { if let h = host { sel = h.id } }, onCell: { cell = $0 })
            if room == .nha {
                CheckCard(p: p, house: house) { d in prefs.house = d.map { HuongStore.House(dir: $0, deg: nil, jd: nil, time: nil) } }.qaAnchor("check")
                FixCard(p: p, startOpen: house.map { !HuongModelKt.star(p: p, d: $0.dir).good } ?? false)
                let others = ppl.filter { $0.id != p.id && !p.quick }
                if !others.isEmpty { HuongFamilyCard(p: p, others: others, host: host) { sel = $0.id } }
            } else {
                if room == .giuong { CoupleCard(p: p, people: ppl, host: host) }
                HowCard(how: ui.how(p: q, room: room, host: owner, kitchen: kitchen, roomPick: ki(roomPick), houseDir: ki(houseDir)), room: room).qaAnchor("how")
                WallCard(p: q, owner: owner, room: room, houseDir: houseDir, roomPick: roomPick, kitchenMouth: kitchen?.pick.mouth, spot: spot).qaAnchor("wall")
                if room == .bep { PickDayRow(text: "Chọn ngày sửa bếp", sub: "Ngày, giờ tốt theo \(cook.tuoi), người nấu chính", code: "DAT_BEP") }
                AvoidCard(room: room, title: ui.avoidTitle(r: room, locked: false))
            }
            MeaningCard(p: room == .nha ? p : q, room: room,
                        current: room == .nha ? houseDir : spotDeg.map { BatTrach.shared.directionIndex(deg: $0) },
                        tag: room == .nha ? "nhà bạn" : "đang kê").qaAnchor("meaning")
        } else {
            AvoidCard(room: room, title: ui.avoidTitle(r: room, locked: true))
            if room == .bep || room == .giuong {
                PickDayRow(text: room == .bep ? "Chọn ngày sửa bếp" : "Chọn ngày kê giường", sub: "Ngày, giờ tốt theo \(q.tuoi)", code: room == .bep ? "DAT_BEP" : "KE_GIUONG")
            }
            PlusInvite(title: ui.inviteTitle(r: room), text: ui.inviteBody(p: q, r: room), items: ui.fullItems(r: room), note: premium.trialNote(.huong)) {
                if premium.canTry(item, .huong) { ask = UnlockAsk(trial: .huong, item: item, what: "hướng \(ui.noun(r: room))") }
                else { plusSoon = true }
            }
        }
        NavigationLink(value: "laban:match:\(q.year):\(q.male ? "m" : "f"):\(q.quick ? "" : q.name)") {
            OutlineLabel(text: "Xem trên la bàn", icon: "safari")
        }
        .buttonStyle(.plain)
        Text("Theo Bát Trạch Minh Cảnh. Phong thủy để tham khảo, sắp xếp sao cho gia đình thấy thuận tiện, dễ chịu là chính.")
            .font(LAType.secondary).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity, alignment: .leading)
            .alert(cellTitle(q), isPresented: Binding(get: { cell != nil }, set: { if !$0 { cell = nil } })) {
                Button("Đã hiểu", role: .cancel) {}
            } message: {
                Text(cell.map { ui.cellDialog(q: q, room: room, d: $0).second as String? ?? "" } ?? "")
            }
    }

    private func cellTitle(_ q: HPerson) -> String {
        cell.map { HuongUi.shared.cellDialog(q: q, room: room, d: $0).first as String? ?? "" } ?? ""
    }
}

private extension View {
    /// Mốc cuộn cho CI (qa_huong_at), cách đầu thẻ một chút.
    func qaAnchor(_ k: String) -> some View {
        overlay(alignment: .top) { Color.clear.frame(height: 1).id("qa-" + k).padding(.top, -12).allowsHitTesting(false) }
    }
}

// MARK: - chọn người

private struct PersonForm: View {
    let people: [HPerson]
    let current: HPerson?
    let onDone: (HPerson) -> Void
    @State private var pick: String = ""
    @State private var yearText = ""
    @State private var male: Int = -1

    var body: some View {
        let ly = Int(yearText).flatMap { (1900...2100).contains($0) ? $0 : nil }
        let chosen: HPerson? = pick == "other" ? (ly != nil && male >= 0 ? HuongUi.shared.quick(year: Int32(ly!), male: male == 0) : nil) : people.first { $0.id == pick }
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Xem cho ai")
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(people, id: \.id) { p in
                    Chip2(title: p.title, sub: "\(p.year) · \(p.male ? "Nam" : "Nữ")", on: pick == p.id) { pick = p.id }
                }
                Chip2(title: "Tuổi khác", sub: nil, on: pick == "other", dashed: true) { pick = "other" }
            }
            if pick == "other" {
                Text("Năm sinh âm lịch").font(LAType.bodyStrong).foregroundColor(LAColor.ink2)
                HuongYearInput(text: $yearText, placeholder: "VD: 1975")
                Text("Sinh tháng 1, tháng 2 dương lịch thì xem ngày sinh đã qua Tết chưa: chưa qua Tết thì lấy năm trước.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink3)
                Text("Giới tính").font(LAType.bodyStrong).foregroundColor(LAColor.ink2)
                DetailSegmented(options: ["Nam", "Nữ"], selected: $male)
            }
            if let c = chosen {
                md(HuongUi.shared.formInfo(p: c)).foregroundColor(LAColor.ink)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            } else {
                Text("Nhập năm sinh âm lịch và chọn Nam / Nữ").font(LAType.label).foregroundColor(LAColor.ink3)
            }
        }
        .card()
        .onAppear {
            if pick.isEmpty {
                if let c = current, c.quick { pick = "other"; yearText = String(c.year); male = c.male ? 0 : 1 }
                else { pick = current?.id ?? people.first?.id ?? "other" }
            }
        }
        VStack(alignment: .leading, spacing: 10) {
            Button { if let c = chosen { onDone(c) } } label: {
                Text("Xem hướng hợp tuổi").font(LAType.bodyStrong).foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(PT.accFill))
            }
            .buttonStyle(.plain).opacity(chosen == nil ? 0.5 : 1).disabled(chosen == nil)
            Text("Tính theo Bát Trạch, dựa vào năm sinh âm lịch và giới tính. Mỗi tuổi có 4 hướng tốt và 4 hướng chưa hợp.")
                .font(LAType.secondary).foregroundColor(LAColor.ink3)
        }
    }
}

private struct HuongYearInput: View {
    @Binding var text: String
    let placeholder: String
    var body: some View {
        let ly = Int(text).flatMap { (1900...2100).contains($0) ? $0 : nil }
        HStack {
            TextField(placeholder, text: $text).keyboardType(.numberPad).font(LAType.body).foregroundColor(LAColor.ink)
                .onChange(of: text) { v in
                    let f = String(v.filter(\.isNumber).prefix(4))
                    if f != v { text = f }
                }
            if let y = ly { Text(ProfileFacts.shared.canChi(year: Int32(y))).font(LAType.secondaryStrong).foregroundColor(LAColor.ink2) }
        }
        .padding(.horizontal, 14).frame(minHeight: 52)
        .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1))
    }
}

private struct Chip2: View {
    let title: String
    let sub: String?
    let on: Bool
    var dashed = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text((dashed && !on ? "+ " : "") + title).font(LAType.secondaryStrong)
                    .foregroundColor(on ? .white : dashed ? PT.acc : LAColor.ink)
                if let s = sub { Text(s).font(LAType.label).foregroundColor(on ? Color.white.opacity(0.88) : LAColor.ink2) }
            }
            .padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: 52)
            .background(Capsule().fill(on ? PT.accFill : LAColor.paper))
            .overlay(Capsule().stroke(on ? PT.accFill : PT.accLine, lineWidth: 1.5))
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

private struct SmallPill: View {
    let text: String
    var on = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.secondaryStrong).foregroundColor(on ? .white : PT.acc).lineLimit(1)
                .padding(.horizontal, 16).frame(minHeight: 48)
                .background(Capsule().fill(on ? PT.accFill : LAColor.paper))
                .overlay(Capsule().stroke(on ? PT.accFill : PT.accLine, lineWidth: 1.5))
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

private struct PersonStrip: View {
    let title: String
    let sub: String
    let action: String
    let onAction: () -> Void
    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                Text(sub).font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
            SmallPill(text: action, action: onAction)
        }
        .padding(.leading, 16).padding(.trailing, 6).padding(.vertical, 6).frame(minHeight: 60)
        .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(LAColor.line, lineWidth: 1))
    }
}

private struct RoomTabs: View {
    let on: HuongHopTuoi.Room
    let onPick: (HuongHopTuoi.Room) -> Void
    var body: some View {
        HStack(spacing: 6) {
            ForEach(HuongUi.shared.ROOMS, id: \.code) { r in
                let act = r == on
                Button { onPick(r) } label: {
                    VStack(spacing: 2) {
                        Image(systemName: roomIcon(r)).font(.system(size: 18, weight: .medium)).foregroundColor(act ? .white : PT.acc)
                        Text(HuongUi.shared.tab(r: r)).font(LAType.labelStrong).foregroundColor(act ? .white : LAColor.ink)
                            .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 60).padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 16).fill(act ? PT.accFill : LAColor.paper))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(act ? PT.accFill : LAColor.line, lineWidth: 1.5))
                }
                .buttonStyle(.plain).accessibilityAddTraits(act ? [.isSelected] : [])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - đầu màn

private struct HeroCard: View {
    let p: HPerson
    let room: HuongHopTuoi.Room
    let hero: HuongUi.Hero
    let picked: Int32?
    let grid: Bool
    let hostNote: KotlinPair<NSString, NSString>?
    let onHost: () -> Void
    let onCell: (Int32) -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Text(hero.eyebrow.uppercased()).font(LAType.caps).kerning(1.2).foregroundColor(HubGold).multilineTextAlignment(.center)
                Text(hero.dir).font(LAType.heroWord).foregroundColor(HubCream).multilineTextAlignment(.center)
                Text(hero.seal).font(LAType.bodyStrong).foregroundColor(HubCream).multilineTextAlignment(.center)
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 10).fill(sealRed))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(HubGold.opacity(0.7), lineWidth: 1))
                if let n = hero.note {
                    Text(n).font(LAType.body).foregroundColor(HubCream.opacity(0.8)).multilineTextAlignment(.center).padding(.top, 2)
                } else {
                    if !hero.also.isEmpty {
                        (Text("Cũng tốt: ").font(LAType.body).foregroundColor(HubCream.opacity(0.8))
                         + hero.also.enumerated().reduce(Text("")) { acc, e in
                            acc + Text(e.offset > 0 ? " · " : "").font(LAType.body).foregroundColor(HubCream.opacity(0.8))
                                + Text(e.element).font(LAType.bodyStrong).foregroundColor(HubCream)
                         })
                        .multilineTextAlignment(.center).padding(.top, 2)
                    }
                    if let w = hero.alsoWhy { Text(w).font(LAType.secondary).foregroundColor(HubCream.opacity(0.8)).multilineTextAlignment(.center) }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(22)
            .background(LacquerBackground(fill: HubTone.phongThuy.fill, corner: 24, clouds: false))
            .accessibilityElement(children: .combine)

            VStack(alignment: .leading, spacing: 10) {
                let cells = HuongUi.shared.cells(p: p)
                if grid { DirGrid(cells: cells, best: hero.best, picked: picked, icon: roomIcon(room), tag: hero.tag, onCell: onCell) }
                else { OctDial(cells: cells, best: hero.best, picked: picked, icon: roomIcon(room), tag: hero.tag, onCell: onCell) }
                Legend()
                Text("\(HuongUi.shared.what(r: room)). Chạm một ô để xem nghĩa hướng đó.").font(LAType.secondary).foregroundColor(LAColor.ink3)
                if let h = hostNote {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(h.first as String? ?? "").font(LAType.secondary).foregroundColor(LAColor.ink)
                        SmallPill(text: h.second as String? ?? "", action: onHost)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 14).fill(LAColor.paper2))
                }
            }
            .padding(18)
        }
        .background(LAColor.paper)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }
}

/// Mặt bát quái 8 hướng (Bắc ở trên): ô hình thang quanh lõi bát giác, tốt nền đỏ son nhạt, chưa hợp nền xám.
private struct OctDial: View {
    let cells: [HuongUi.Cell]
    let best: Int32
    let picked: Int32?
    let icon: String
    let tag: String
    let onCell: (Int32) -> Void

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, 340)
            let R = side / 2
            ZStack {
                Canvas { ctx, size in draw(&ctx, size) }
                VStack(spacing: 0) {
                    Image(systemName: icon).font(.system(size: 22)).foregroundColor(PT.acc)
                    Text("Bắc ở trên").font(LAType.meta).foregroundColor(LAColor.ink3)
                }
                .accessibilityHidden(true)
                ForEach(cells, id: \.dir) { c in
                    let a = Double(c.dir) * .pi / 4
                    let rad = R * (c.dir % 2 == 0 ? 0.62 : 0.64)
                    let t: String? = c.dir == best ? tag : c.dir == picked ? "nhà bạn" : nil
                    Button { onCell(c.dir) } label: {
                        VStack(spacing: 0) {
                            if let t {
                                Text(t).font(LAType.caps).foregroundColor(LAColor.paper).lineLimit(1)
                                    .padding(.horizontal, 6).background(RoundedRectangle(cornerRadius: 7).fill(c.dir == best ? goodColor : LAColor.ink))
                                    .padding(.bottom, 2)
                            }
                            Text(c.name).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).lineLimit(1)
                            Text(c.star).font(LAType.metaStrong).foregroundColor(c.good ? goodColor : LAColor.ink).lineLimit(1)
                            Text(c.good ? "tốt" : "chưa hợp").font(LAType.meta).foregroundColor(c.good ? goodColor : LAColor.ink2).lineLimit(1)
                        }
                        .padding(.horizontal, 4).padding(.vertical, 2).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(c.a11y + (t.map { ", \($0)" } ?? ""))
                    .offset(x: rad * CGFloat(sin(a)), y: -rad * CGFloat(cos(a)))
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 340)
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize) {
        let cx = size.width / 2, cy = size.height / 2
        let r = min(size.width, size.height) / 2
        let aOut = r * 0.90, aIn = r * 0.30
        let k = cos(Double.pi / 8)
        let vOut = aOut / k, vIn = aIn / k
        func pt(_ rad: CGFloat, _ deg: Double) -> CGPoint {
            let a = deg * .pi / 180
            return CGPoint(x: cx + rad * CGFloat(sin(a)), y: cy - rad * CGFloat(cos(a)))
        }
        func trap(_ d: Int32, _ i0: CGFloat, _ o0: CGFloat, _ pad: Double) -> Path {
            let a0 = Double(d) * 45 - 22.5 + pad, a1 = Double(d) * 45 + 22.5 - pad
            var p = Path()
            p.move(to: pt(i0, a0)); p.addLine(to: pt(o0, a0)); p.addLine(to: pt(o0, a1)); p.addLine(to: pt(i0, a1)); p.closeSubpath()
            return p
        }
        func oct(_ apothem: CGFloat) -> Path {
            let rr = apothem / k
            var p = Path()
            for i in 0..<8 {
                let q = pt(rr, Double(i) * 45 + 22.5)
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            p.closeSubpath()
            return p
        }
        for c in cells {
            let path = trap(c.dir, vIn, vOut, 0)
            ctx.fill(path, with: .color(c.good ? goodColor.opacity(0.14) : LAColor.paper2))
            ctx.stroke(path, with: .color(LAColor.paper), lineWidth: 3)
        }
        var marks: [(Int32, Color)] = [(best, goodColor)]
        if let pk = picked, pk != best { marks.append((pk, LAColor.ink)) }
        for (d, col) in marks {
            ctx.stroke(trap(d, vIn + 4, vOut - 4, 2.2), with: .color(col), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        }
        ctx.stroke(oct(aOut + 5), with: .color(LAColor.gold.opacity(0.75)), lineWidth: 1.2)
        ctx.stroke(oct(aOut + 9), with: .color(LAColor.gold.opacity(0.35)), lineWidth: 0.8)
        ctx.fill(oct(aIn - 3), with: .color(LAColor.paper))
        ctx.stroke(oct(aIn - 3), with: .color(LAColor.gold.opacity(0.8)), lineWidth: 1.2)
        let ny = cy - aOut - 9
        var north = Path()
        north.move(to: CGPoint(x: cx, y: ny - 9)); north.addLine(to: CGPoint(x: cx + 6, y: ny + 1)); north.addLine(to: CGPoint(x: cx - 6, y: ny + 1)); north.closeSubpath()
        ctx.fill(north, with: .color(goodColor))
    }
}

/// Ô 3×3 như bản đồ (Bắc ở trên), dùng khi chữ lớn.
private struct DirGrid: View {
    let cells: [HuongUi.Cell]
    let best: Int32
    let picked: Int32?
    let icon: String
    let tag: String
    let onCell: (Int32) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { row in
                HStack(alignment: .top, spacing: 8) {
                    ForEach(GRID[row], id: \.self) { d in
                        if d < 0 {
                            VStack(spacing: 0) {
                                Image(systemName: icon).font(.system(size: 24)).foregroundColor(LAColor.ink3)
                                Text("Bắc ở trên").font(LAType.meta).foregroundColor(LAColor.ink3).multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 76).padding(.top, 8)
                        } else {
                            let c = cells[Int(d)]
                            let t: String? = d == best ? tag : d == picked ? "nhà bạn" : nil
                            let border = d == best ? goodColor : d == picked ? LAColor.ink : LAColor.line
                            Button { onCell(d) } label: {
                                VStack(spacing: 0) {
                                    Text(c.name).font(LAType.bodyStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center)
                                    Text(c.star).font(LAType.metaStrong).foregroundColor(c.good ? goodColor : LAColor.ink).multilineTextAlignment(.center)
                                    Text(c.good ? "tốt" : "chưa hợp").font(LAType.meta).foregroundColor(c.good ? goodColor : LAColor.ink2)
                                }
                                .padding(.horizontal, 2).padding(.top, t != nil ? 18 : 6).padding(.bottom, 6)
                                .frame(maxWidth: .infinity, minHeight: 76)
                                .background(RoundedRectangle(cornerRadius: 14).fill(c.good ? goodBg : LAColor.paper2))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(border, lineWidth: t != nil ? 2.5 : 1))
                                .overlay(alignment: .top) {
                                    if let t {
                                        Text(t).font(LAType.caps).foregroundColor(LAColor.paper).lineLimit(1).padding(.horizontal, 6)
                                            .background(RoundedRectangle(cornerRadius: 8).fill(d == best ? goodColor : LAColor.ink)).offset(y: -8)
                                    }
                                }
                                .padding(.top, 8)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(c.a11y + (t.map { ", \($0)" } ?? ""))
                        }
                    }
                }
            }
        }
        .padding(.top, 6)
    }
}

private struct Legend: View {
    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 6) { Circle().fill(goodColor).frame(width: 12, height: 12); Text("Đỏ: hướng tốt").font(LAType.label).foregroundColor(LAColor.ink2) }
            HStack(spacing: 6) { Circle().fill(LAColor.ink3).frame(width: 12, height: 12); Text("Xám: chưa hợp").font(LAType.label).foregroundColor(LAColor.ink2) }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - nhà bạn đang hướng gì

private struct CheckCard: View {
    let p: HPerson
    let house: HuongStore.House?
    let onPick: (Int32?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Nhà bạn đang hướng gì?")
            Text("Chọn hướng cửa chính bạn đã biết, app cho biết có hợp \(p.tuoi) không.").font(LAType.body).foregroundColor(LAColor.ink2)
            VStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(GRID[row], id: \.self) { d in
                            if d < 0 {
                                Text("Bắc ở trên").font(LAType.meta).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity, minHeight: 52)
                            } else {
                                let on = house?.dir == d
                                Button { onPick(on ? nil : d) } label: {
                                    Text(HuongModelKt.DIRS[Int(d)]).font(LAType.bodyStrong).foregroundColor(on ? LAColor.paper : LAColor.ink)
                                        .multilineTextAlignment(.center).padding(4)
                                        .frame(maxWidth: .infinity, minHeight: 52)
                                        .background(RoundedRectangle(cornerRadius: 14).fill(on ? LAColor.ink : LAColor.paper))
                                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(on ? LAColor.ink : PT.accLine, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
                            }
                        }
                    }
                }
            }
            NavigationLink(value: "laban:house") { OutlineLabel(text: "Đo bằng la bàn", icon: "safari") }
                .buttonStyle(.plain)
            if let h = house {
                let ck = HuongUi.shared.check(p: p, h: h, todayJd: AppZone.todayJd(), timeLabel: h.time)
                VStack(alignment: .leading, spacing: 4) {
                    Text(ck.src).font(LAType.label).foregroundColor(LAColor.ink3)
                    (Text(ck.head).foregroundColor(LAColor.ink) + Text(ck.starName).foregroundColor(ck.good ? goodColor : LAColor.ink)).font(LAType.title)
                    Text(ck.verdict).font(LAType.body).foregroundColor(LAColor.ink)
                    if let f = ck.fix { md(f).foregroundColor(LAColor.ink) }
                    if ck.boundary { Text("Gần ranh giới hai hướng, nên đo lại ở giữa cửa.").font(LAType.secondary).foregroundColor(LAColor.ink2) }
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(ck.good ? goodBg : LAColor.paper2))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(ck.good ? goodColor : LAColor.control, lineWidth: 1.5))
            } else {
                Text("Chưa biết hướng? Đo bằng la bàn, khóa hướng rồi bấm “Dùng hướng này”; app nhớ cho lần sau.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink3)
            }
        }
        .card()
    }
}

private struct Collapsible<C: View>: View {
    let title: String
    let sub: String
    let open: Bool
    let onToggle: () -> Void
    @ViewBuilder let content: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onToggle) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(title).font(LAType.title).foregroundColor(LAColor.ink).multilineTextAlignment(.leading)
                        if !open { Text(sub).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.leading) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.ink2)
                }
                .frame(minHeight: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(title), \(open ? "thu gọn" : "mở")")
            if open { content() }
        }
        .card()
    }
}

private struct FixCard: View {
    let p: HPerson
    let startOpen: Bool
    @State private var toggled: Bool?
    var body: some View {
        let open: Bool = toggled ?? startOpen
        Collapsible(title: "Nhà chưa hợp hướng thì sao?", sub: "3 cách sắp xếp lại, không cần sửa nhà", open: open, onToggle: { toggled = !open }) {
            Text("Hướng nhà chỉ là một phần. Sắp xếp bên trong hợp tuổi là đã cải thiện nhiều.").font(LAType.body).foregroundColor(LAColor.ink2)
            ForEach(Array(HuongUi.shared.fixSteps(p: p).enumerated()), id: \.offset) { i, s in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(LAType.secondaryStrong).foregroundColor(PT.acc)
                        .frame(width: 26, height: 26).background(Circle().fill(PT.accContainer))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(s.first as String? ?? "").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        Text(s.second as String? ?? "").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    }
                }
            }
        }
        .id(p.id)
    }
}

private struct HuongFamilyCard: View {
    let p: HPerson
    let others: [HPerson]
    let host: HPerson?
    let onPerson: (HPerson) -> Void
    var body: some View {
        let best = HuongHopTuoi.shared.best(cung: p.kua, room: .nha).first?.int32Value ?? 0
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "Người trong nhà với hướng \(HuongModelKt.DIRS[Int(best)])")
            (Text("Chủ nhà: ").font(LAType.body) + Text(host?.title ?? "chưa chọn").font(LAType.bodyStrong)).foregroundColor(LAColor.ink)
                .frame(minHeight: 40)
            ForEach(others, id: \.id) { o in
                let s = HuongModelKt.star(p: o, d: best)
                Button { onPerson(o) } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(o.title) · cung \(o.kua) · \(o.cung.group)").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            (Text("\(HuongModelKt.DIRS[Int(best)]) là ").foregroundColor(LAColor.ink2)
                             + Text(s.label).font(LAType.secondaryStrong).foregroundColor(s.good ? goodColor : LAColor.ink)
                             + Text(" · \(s.good ? "hợp" : "chưa hợp")").foregroundColor(LAColor.ink2)).font(LAType.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.ink2)
                    }
                    .padding(.vertical, 6).frame(minHeight: 60).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            let diff = others.filter { $0.dong != p.dong }
            if !diff.isEmpty {
                Text("\(p.title) và \(HuongModelKt.names(xs: diff.map(\.mid))) khác nhóm (Đông tứ mệnh, Tây tứ mệnh) nên không có hướng hợp \(diff.count > 1 ? "tất cả" : "cả hai"). Cửa chính, bàn thờ theo tuổi chủ nhà; bếp theo người nấu chính; giường, bàn làm việc theo người dùng.")
                    .font(LAType.body).foregroundColor(LAColor.ink).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            }
            Text("Chạm vào một người để xem hướng theo tuổi người đó.").font(LAType.secondary).foregroundColor(LAColor.ink3)
        }
        .card()
    }
}

// MARK: - người trong tab

private struct PersonChips: View {
    let people: [HPerson]
    let selected: String?
    var none: String? = nil
    var onNone: () -> Void = {}
    let onPick: (HPerson) -> Void
    @State private var other = false
    @State private var yearText = ""
    @State private var male = -1

    var body: some View {
        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
            if let n = none { SmallPill(text: n, on: selected == nil && !other) { other = false; onNone() } }
            ForEach(people, id: \.id) { q in SmallPill(text: q.title, on: q.id == selected && !other) { other = false; onPick(q) } }
            SmallPill(text: "+ Tuổi khác", on: other) { other.toggle() }
        }
        if other {
            let ly = Int(yearText).flatMap { (1900...2100).contains($0) ? $0 : nil }
            HuongYearInput(text: $yearText, placeholder: "Năm sinh âm lịch")
            DetailSegmented(options: ["Nam", "Nữ"], selected: $male)
            let ok = ly != nil && male >= 0
            OutlineAction(text: "Xem theo tuổi này") { if ok { other = false; onPick(HuongUi.shared.quick(year: Int32(ly!), male: male == 0)) } }
            if !ok { Text("Nhập năm sinh âm lịch và chọn Nam / Nữ").font(LAType.label).foregroundColor(LAColor.ink3) }
        }
    }
}

/// Nhãn nút viền (như OutlineAction) dùng trong NavigationLink.
private struct OutlineLabel: View {
    let text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let i = icon { Image(systemName: i).font(.system(size: 17)) }
            Text(text).font(LAType.bodyStrong).multilineTextAlignment(.center)
        }
        .foregroundColor(PT.acc).padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(Capsule().fill(LAColor.paper)).overlay(Capsule().stroke(PT.accLine, lineWidth: 1.5))
        .contentShape(Capsule())
    }
}

private struct OutlineAction: View {
    let text: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let i = icon { Image(systemName: i).font(.system(size: 17)) }
                Text(text).font(LAType.bodyStrong).multilineTextAlignment(.center)
            }
            .foregroundColor(PT.acc).padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Capsule().fill(LAColor.paper)).overlay(Capsule().stroke(PT.accLine, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

private struct WhoCard: View {
    let title: String
    let p: HPerson
    let people: [HPerson]
    let hint: String?
    let lines: [String]
    let lead: String
    let onPick: (HPerson) -> Void
    var body: some View {
        let chips = people.enumerated().filter { e in !people[..<e.offset].contains { $0.id == e.element.id } }.map(\.element)
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: title)
            PersonChips(people: p.quick && !chips.contains { $0.id == p.id } ? chips + [p] : chips, selected: p.id, onPick: onPick)
            Text(HuongUi.shared.whoLine(lead: lead, p: p)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            if let h = hint { Text(h).font(LAType.secondary).foregroundColor(LAColor.ink3) }
            if !lines.isEmpty {
                VStack(alignment: .leading, spacing: 8) { ForEach(lines, id: \.self) { md($0).foregroundColor(LAColor.ink) } }
                    .padding(.horizontal, 14).padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 14).fill(LAColor.paper2))
            }
        }
        .card()
    }
}

private struct CoupleCard: View {
    let p: HPerson
    let people: [HPerson]
    let host: HPerson?
    @State private var partnerId: String??

    var body: some View {
        let candidates = people.filter { $0.id != p.id }
        let pid: String? = partnerId ?? HuongUi.shared.defaultPartner(p: p, people: people)
        let partner: HPerson? = pid.flatMap { id in candidates.first { $0.id == id } ?? HPerson.companion.parseQuick(id: id) }
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Ngủ cùng ai?")
            PersonChips(people: partner?.quick == true ? candidates + [partner!] : candidates, selected: partner?.id,
                        none: "Ngủ một mình", onNone: { partnerId = .some(nil) }, onPick: { partnerId = .some($0.id) })
            if let b = partner {
                let adv = HuongWallsKt.coupleAdvice(a: p, b: b, host: host)
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(p.title) và \(b.mid)").font(LAType.label).foregroundColor(LAColor.ink3)
                    Text(adv.headline).font(LAType.title).foregroundColor(goodColor)
                    ForEach(adv.lines, id: \.self) { md(HuongUi.shared.bold(t: $0)).foregroundColor(LAColor.ink) }
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(goodBg))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(goodColor, lineWidth: 1.5))
            } else {
                Text("Nằm một mình thì theo hướng tốt nhất của \(p.tuoi) ở trên. Giường đôi thì chọn người nằm cùng để xem hướng hợp cả hai.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink3)
            }
            PickDayRow(text: "Chọn ngày kê giường", sub: partner.map { "Ngày, giờ không xung tuổi \(p.mid) và \($0.mid)" } ?? "Ngày, giờ tốt theo \(p.tuoi)", code: "KE_GIUONG")
        }
        .card()
        .id(p.id)
    }
}

// MARK: - cách kê, theo tường, nên tránh

private struct HowCard: View {
    let how: HuongUi.How
    let room: HuongHopTuoi.Room
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: how.title)
            if room == .bep { RoomDrawing(stove: true, face: how.drawFace, dir: how.drawDir) }
            else if room == .giuong { RoomDrawing(stove: false, face: how.drawFace, dir: how.drawDir) }
            Bullets(items: how.items)
        }
        .card()
    }
}

private struct Bullets: View {
    let items: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, t in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Circle().fill(PT.acc).frame(width: 8, height: 8).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 1 }
                    md(t).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

/// Bếp / giường nhìn từ trên, Bắc ở trên: mũi tên chỉ đúng hướng (StoveDrawing, BedDrawing Android).
private struct RoomDrawing: View {
    let stove: Bool
    let face: String
    let dir: Int32
    var body: some View {
        Canvas { ctx, size in
            let k = size.width / 326
            let ink2 = LAColor.ink2, red = goodColor
            // mũi Bắc
            var n = Path()
            n.move(to: CGPoint(x: 14 * k, y: 30 * k)); n.addLine(to: CGPoint(x: 20 * k, y: 14 * k)); n.addLine(to: CGPoint(x: 26 * k, y: 30 * k)); n.addLine(to: CGPoint(x: 20 * k, y: 26 * k)); n.closeSubpath()
            ctx.fill(n, with: .color(ink2))
            label(&ctx, "Bắc", CGPoint(x: 20 * k, y: 40 * k), LAType.metaStrong, ink2, size)
            let cx = 163 * k, cy = (stove ? 125 : 118) * k
            let a = Double(dir) * .pi / 4
            let ux = CGFloat(sin(a)), uy = -CGFloat(cos(a))
            if stove {
                let z: CGFloat = 1.35
                func pt(_ al: CGFloat, _ ac: CGFloat) -> CGPoint { CGPoint(x: cx + (ux * al - uy * ac) * k * z, y: cy + (uy * al + ux * ac) * k * z) }
                func quad(_ a1: CGFloat, _ a2: CGFloat, _ w: CGFloat) -> Path {
                    var p = Path(); p.move(to: pt(a1, -w)); p.addLine(to: pt(a1, w)); p.addLine(to: pt(a2, w)); p.addLine(to: pt(a2, -w)); p.closeSubpath(); return p
                }
                let wall = quad(-72, -64, 58); ctx.fill(wall, with: .color(LAColor.paper2)); ctx.stroke(wall, with: .color(LAColor.ink3), lineWidth: k)
                let st = quad(-60, -34, 32); ctx.fill(st, with: .color(LAColor.paper)); ctx.stroke(st, with: .color(ink2), lineWidth: 1.6 * k)
                for ac: CGFloat in [-14, 14] { ctx.stroke(circle(pt(-47, ac), 8 * k * z), with: .color(ink2), lineWidth: 1.5 * k) }
                ctx.fill(circle(pt(-16, 0), 9 * k * z), with: .color(PT.accContainer))
                ctx.stroke(circle(pt(-16, 0), 9 * k * z), with: .color(PT.acc), lineWidth: 1.5 * k)
                ctx.stroke(line(pt(-3, -15), pt(-3, 15)), with: .color(PT.acc), lineWidth: 2 * k)
                ctx.stroke(line(pt(4, 0), pt(30, 0)), with: .color(red), lineWidth: 3.5 * k)
                ctx.fill(tri(pt(42, 0), pt(28, 8), pt(28, -8)), with: .color(red))
                let lp = pt(62, 0)
                label(&ctx, face, CGPoint(x: lp.x, y: lp.y - 8 * k), LAType.bodyStrong, red, size)
                label(&ctx, "hướng bếp", CGPoint(x: lp.x, y: lp.y + 10 * k), LAType.meta, ink2, size)
                label(&ctx, "bếp", pt(-47, 52), LAType.meta, ink2, size)
                label(&ctx, "người nấu", pt(-16, -40), LAType.meta, ink2, size)
            } else {
                let L = 40 * k, W = 26 * k
                func pt(_ al: CGFloat, _ ac: CGFloat) -> CGPoint { CGPoint(x: cx + ux * al - uy * ac, y: cy + uy * al + ux * ac) }
                func rect(_ a1: CGFloat, _ a2: CGFloat, _ w1: CGFloat, _ w2: CGFloat) -> Path {
                    var p = Path(); p.move(to: pt(a1, w1)); p.addLine(to: pt(a1, w2)); p.addLine(to: pt(a2, w2)); p.addLine(to: pt(a2, w1)); p.closeSubpath(); return p
                }
                let bed = rect(L, -L, W, -W); ctx.fill(bed, with: .color(LAColor.paper)); ctx.stroke(bed, with: .color(ink2), lineWidth: 1.6 * k)
                let pil = rect(L - 4 * k, L - 20 * k, W - 6 * k, -W + 6 * k); ctx.fill(pil, with: .color(PT.accContainer)); ctx.stroke(pil, with: .color(PT.acc), lineWidth: 1.2 * k)
                ctx.stroke(line(pt(L + 6 * k, 0), pt(L + 26 * k, 0)), with: .color(red), lineWidth: 3.5 * k)
                ctx.fill(tri(pt(L + 36 * k, 0), pt(L + 24 * k, 7 * k), pt(L + 24 * k, -7 * k)), with: .color(red))
                let lp = pt(L + 62 * k, 0)
                label(&ctx, face, CGPoint(x: lp.x, y: lp.y - 8 * k), LAType.bodyStrong, red, size)
                label(&ctx, "đỉnh đầu", CGPoint(x: lp.x, y: lp.y + 10 * k), LAType.meta, ink2, size)
            }
        }
        .aspectRatio(stove ? 326 / 250 : 326 / 236, contentMode: .fit)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel(stove ? "Hình bếp nhìn từ trên: sau lưng người nấu là \(face), đó là hướng bếp" : "Hình giường nhìn từ trên: đỉnh đầu chỉ về \(face)")
    }

    private func circle(_ c: CGPoint, _ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)) }
    private func line(_ a: CGPoint, _ b: CGPoint) -> Path { var p = Path(); p.move(to: a); p.addLine(to: b); return p }
    private func tri(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> Path { var p = Path(); p.move(to: a); p.addLine(to: b); p.addLine(to: c); p.closeSubpath(); return p }
    private func label(_ ctx: inout GraphicsContext, _ s: String, _ at: CGPoint, _ font: Font, _ col: Color, _ size: CGSize) {
        let r = ctx.resolve(Text(s).font(font).foregroundColor(col))
        let w = r.measure(in: size).width
        let x = min(max(at.x, w / 2), size.width - w / 2)
        ctx.draw(r, at: CGPoint(x: x, y: at.y))
    }
}

private struct WallCard: View {
    let p: HPerson
    let owner: HPerson
    let room: HuongHopTuoi.Room
    let houseDir: Int32?
    let roomPick: Int32?
    let kitchenMouth: Int32?
    let spot: HuongStore.Spot?
    @State private var diagonal: Bool?

    var body: some View {
        let ui = HuongUi.shared
        let spotDir: Int32? = spot.map { BatTrach.shared.directionIndex(deg: $0.deg) }
        let start: Bool = houseDir.map { $0 % 2 == 1 } ?? HuongWallsKt.diagonalDefault(spotDir: ki(spotDir), houseDir: nil, pickDir: ki(kitchenMouth))
        let chosen: Bool = diagonal ?? start
        let diag: Bool = houseDir.map { $0 % 2 == 1 } ?? chosen
        let rows = ui.rows(p: p, owner: owner, room: room, diag: diag, spotDir: ki(spotDir), houseDir: ki(houseDir), roomPick: ki(roomPick))
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: HuongWallsKt.wallTitle(room: room))
            Text(HuongWallsKt.wallIntro(room: room)).font(LAType.secondary).foregroundColor(LAColor.ink2)
            if let h = houseDir {
                Text(ui.wallHouseLine(room: room, houseDir: h, diag: diag)).font(LAType.secondary).foregroundColor(LAColor.ink3)
            } else {
                DetailSegmented(options: ["Bắc, Nam, Đông, Tây", "Nhà xéo góc"], selected: Binding(get: { diag ? 1 : 0 }, set: { diagonal = $0 == 1 }))
                if diag { Text("Nhà xéo góc: các bức tường quay về Đông Bắc, Đông Nam, Tây Nam, Tây Bắc.").font(LAType.secondary).foregroundColor(LAColor.ink3) }
            }
            VStack(spacing: 8) {
                ForEach(rows, id: \.wall) { w in
                    let tag: String? = w.current ? "đang kê" : w.pick ? "nên chọn" : nil
                    VStack(alignment: .leading, spacing: 2) {
                        if let t = tag {
                            Text(t).font(LAType.labelStrong).foregroundColor(LAColor.paper).lineLimit(1)
                                .padding(.horizontal, 8).padding(.vertical, 1)
                                .background(RoundedRectangle(cornerRadius: 7).fill(w.current ? LAColor.ink : goodColor)).padding(.bottom, 2)
                        }
                        md(ui.bold(t: w.label)).foregroundColor(LAColor.ink)
                        Text(w.text).font(LAType.secondaryStrong).foregroundColor(w.star.good ? goodColor : LAColor.ink2)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 14).fill(w.star.good ? goodBg : LAColor.paper2))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(w.current ? LAColor.ink : w.pick ? goodColor : LAColor.line, lineWidth: w.pick || w.current ? 2 : 1))
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .card()
        .id("\(room.code)-\(houseDir ?? -1)")
    }
}

private struct AvoidCard: View {
    let room: HuongHopTuoi.Room
    let title: String
    var body: some View {
        let list = HuongUi.shared.avoid(r: room)
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                SectionTitle(text: title).padding(.bottom, 6)
                ForEach(Array(list.enumerated()), id: \.offset) { _, e in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(e.first as String? ?? "").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        Text(e.second as String? ?? "").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    }
                    .padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
                }
            }
            .card()
        }
    }
}

/// Dòng mở Chọn ngày đúng việc (sửa bếp, kê giường).
private struct PickDayRow: View {
    let text: String
    let sub: String
    let code: String
    var body: some View {
        NavigationLink(value: code) {
            HStack(spacing: 10) {
                Image(systemName: "calendar").font(.system(size: 19)).foregroundColor(PT.acc)
                VStack(alignment: .leading, spacing: 0) {
                    Text(text).font(LAType.secondaryStrong).foregroundColor(PT.acc)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(PT.acc)
            }
            .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 56)
            .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(PT.accLine, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - nghĩa 8 hướng

private struct MeaningCard: View {
    let p: HPerson
    let room: HuongHopTuoi.Room
    let current: Int32?
    let tag: String
    @State private var toggled: Bool?

    var body: some View {
        let lines = HuongWallsKt.starLines(p: p, room: room)
        let good = (lines.first as? [StarLine]) ?? []
        let bad = (lines.second as? [StarLine]) ?? []
        let open: Bool = toggled ?? (current.map { !HuongModelKt.star(p: p, d: $0).good } ?? false)
        let groups = HuongUi.shared.meaningGroups(room: room)
        Collapsible(title: HuongWallsKt.meaningTitle(room: room), sub: HuongUi.shared.meaningSub(room: room), open: open, onToggle: { toggled = !open }) {
            Text(HuongWallsKt.meaningIntro(p: p, room: room)).font(LAType.secondary).foregroundColor(LAColor.ink2)
            ForEach([(groups.first as String? ?? "", good), (groups.second as String? ?? "", bad)], id: \.0) { t, list in
                Text(t).font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.top, 4)
                ForEach(list, id: \.dir) { ln in
                    let now = ln.dir == current
                    HStack(alignment: .top, spacing: 10) {
                        Text(HuongModelKt.DIRS[Int(ln.dir)]).font(LAType.bodyStrong).foregroundColor(LAColor.ink).frame(width: 96, alignment: .leading)
                        VStack(alignment: .leading, spacing: 4) {
                            if now {
                                Text(tag).font(LAType.labelStrong).foregroundColor(LAColor.paper).padding(.horizontal, 8).padding(.vertical, 1)
                                    .background(RoundedRectangle(cornerRadius: 7).fill(LAColor.ink))
                            }
                            Text(HuongModelKt.starName(s: ln.star)).font(LAType.bodyStrong).foregroundColor(ln.star.good ? goodColor : LAColor.ink)
                            Text(ln.text).font(LAType.body).foregroundColor(LAColor.ink)
                            if let f = ln.fix {
                                (Text("Không dời chỗ: ").font(LAType.secondaryStrong) + Text(f.now).font(LAType.secondary)).foregroundColor(LAColor.ink2)
                                (Text("Khi tiện: ").font(LAType.secondaryStrong) + md(HuongUi.shared.bold(t: f.later), LAType.secondary, bold: LAType.secondaryStrong)).foregroundColor(LAColor.ink2)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, now ? 10 : 0).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 14).fill(now ? LAColor.paper2 : .clear))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(now ? LAColor.ink : .clear, lineWidth: 1.5))
                    .accessibilityElement(children: .combine)
                }
            }
            Text(HuongStarText.shared.NOTE).font(LAType.secondary).foregroundColor(LAColor.ink3).padding(.top, 4)
        }
        .id("\(p.id)-\(room.code)-\(current ?? -1)")
    }
}

// MARK: - năm, cách xem

private struct YearDirectionsCard: View {
    var body: some View {
        let years = HuongUi.shared.years(todayJd: AppZone.todayJd())
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Động thổ, sửa nhà theo năm")
            ForEach(Array(years.enumerated()), id: \.offset) { i, y in
                VStack(alignment: .leading, spacing: 2) {
                    Text(HuongUi.shared.yearHead(years: years, i: Int32(i))).font(LAType.secondaryStrong).foregroundColor(PT.acc)
                    (Text("Hạn chế đục phá, sửa lớn ở phía ").font(LAType.secondary) + Text(y.shaLine).font(LAType.secondaryStrong) + Text(".").font(LAType.secondary))
                        .foregroundColor(LAColor.ink)
                    Text(y.starLine + " Hai phía này cũng nên hạn chế sửa lớn trong năm.").font(LAType.label).foregroundColor(LAColor.ink2)
                }
            }
            Text("Chỉ lưu ý khi động thổ, sửa chữa. Cửa, giường, bàn thờ, bàn làm việc vẫn theo hướng hợp tuổi ở trên.").font(LAType.label).foregroundColor(LAColor.ink3)
        }
        .card()
    }
}

private struct InfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Theo Bát Trạch, dựa vào năm sinh âm lịch và giới tính.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    ForEach(HuongUi.shared.INFO, id: \.self) { Text($0).font(LAType.body).foregroundColor(LAColor.ink) }
                }
                .padding(20)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Cách xem hướng hợp tuổi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Đã hiểu") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
