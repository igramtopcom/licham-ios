import SwiftUI
import LichAmCore

/// Nền nâu đồng nhạt của nhóm Tử vi (bronzeTint Android: lerp(paper, lunar, 0.11 / tối 0.22) × độ đậm).
enum TVInk {
    static let tint = LAColor.dyn(0xF8EDE0, 0x423720)
    static let tintStrong = LAColor.dyn(0xF4E4CF, 0x55451F)
    static let rule = LAColor.dyn(0xDCC69C, 0x7B6A42)
    static let on = LAColor.dyn(0xFFFFFF, 0x161512)
    static let tone = Tone(acc: LAColor.lunar, accFill: LAColor.lunar, accContainer: tintStrong, solar: LAColor.solar, bind: LAColor.bind, thread: nil)
}

private let swatch: [String: Color] = [
    "Trắng": Color(hex: 0xF7F5EF), "Xám": Color(hex: 0x9A9A9A), "Vàng": Color(hex: 0xE2B93B), "Nâu": Color(hex: 0x8B5A2B),
    "Đỏ": Color(hex: 0xD03A2F), "Hồng": Color(hex: 0xE88FA6), "Tím": Color(hex: 0x7D4BA8), "Xanh lá": Color(hex: 0x3E9A4A),
    "Đen": Color(hex: 0x222222), "Xanh dương": Color(hex: 0x2F6FC0),
]

/// Thẻ giấy chung của nhóm Tử vi (SectionCard Android).
struct TVCard<C: View>: View {
    var gap: CGFloat = 12
    @ViewBuilder let content: () -> C
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: gap, content: content)
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper))
            .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }
}

struct TVRule: View { var body: some View { Rectangle().fill(TVInk.rule).frame(height: 1) } }

struct TVButton: View {
    let text: String
    var filled = true
    let action: () -> Void
    var body: some View {
        Button(action: action) { TVButtonLabel(text: text, filled: filled) }.buttonStyle(.plain)
    }
}

struct TVButtonLabel: View {
    let text: String
    var filled = true
    var body: some View {
        Text(text).font(LAType.bodyStrong).foregroundColor(filled ? TVInk.on : LAColor.lunar)
            .frame(maxWidth: .infinity, minHeight: 48).padding(.vertical, 2)
            .background(Capsule().fill(filled ? LAColor.lunar : .clear))
            .overlay(Capsule().stroke(filled ? .clear : LAColor.lunar, lineWidth: 1.5))
            .contentShape(Capsule())
    }
}

struct TVChip: View {
    let text: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.secondaryStrong).foregroundColor(on ? LAColor.lunar : LAColor.ink2).lineLimit(1)
                .padding(.horizontal, 16).frame(minHeight: 48)
                .background(Capsule().fill(on ? TVInk.tintStrong : .clear))
                .overlay(Capsule().stroke(on ? LAColor.lunar : LAColor.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

/// Đầu màn tự vẽ: nút quay lại "‹" màu chủ đạo (cùng hình nút của thanh điều hướng hệ thống), tên màn giữa.
struct TVHeader: View {
    let title: String
    let back: () -> Void
    var body: some View {
        HStack(spacing: 4) {
            Button(action: back) {
                Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold)).foregroundColor(LAColor.acc)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel("Quay lại")
            Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1).frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8).frame(minHeight: 60)
    }
}

/// Người đang xem: [id] "me", "fam:<id>", "y:<năm>".
struct TVWho: Identifiable, Equatable { let id: String; let chip: String; let year: Int }

/// Danh sách người xem: bạn, người nhà, tuổi khác.
func tvPeople(birth: Int?, family: [FamilyMember], other: Int) -> [TVWho] {
    var p: [TVWho] = []
    if let b = birth { p.append(TVWho(id: "me", chip: "Bạn · \(TuViUi.shared.canChiYear(y: Int32(b)))", year: b)) }
    for m in family {
        let rel = Family.shared.relation(code: m.relation).label
        p.append(TVWho(id: "fam:\(m.id)", chip: "\(m.name.isEmpty ? rel : m.name) · \(rel.lowercased())", year: Int(m.year)))
    }
    if other > 0 && other != birth { p.append(TVWho(id: "y:\(other)", chip: "Tuổi \(TuViUi.shared.canChiYear(y: Int32(other)))", year: other)) }
    return p
}

// MARK: - Tử vi hôm nay

struct TuViView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dts
    @ObservedObject private var profile = ProfileStore.shared
    @ObservedObject private var family = FamilyStore.shared
    @State private var sel: String
    @State private var other: Int
    @State private var pick: String?
    @State private var viewJd: Int32
    @State private var openYear = false
    @State private var openDay: Int32?
    @State private var goDay = false
    @State private var now = Date()
    private static let d = UserDefaults.standard
    private let ui = TuViUi.shared
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    init() {
        let today = AppZone.todayJd()
        _sel = State(initialValue: Self.d.integer(forKey: "tuvi.selJd") == Int(today) ? (Self.d.string(forKey: "tuvi.sel") ?? "me") : "me")
        _other = State(initialValue: Self.d.integer(forKey: "tuvi.other"))
        let off = Self.d.integer(forKey: "qa_tuvi_day")
        _viewJd = State(initialValue: today + Int32(off))
    }

    private var today: Int32 { AppZone.todayJd(now: now) }
    private var people: [TVWho] { tvPeople(birth: profile.birthYear, family: family.members, other: other) }
    private var who: TVWho? { people.first { $0.id == sel } ?? people.first { $0.id == "me" } ?? people.first }
    private func select(_ id: String) { sel = id; Self.d.set(id, forKey: "tuvi.sel"); Self.d.set(Int(today), forKey: "tuvi.selJd") }

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: "Tử vi hôm nay") { dismiss() }
            ScrollViewReader { proxy in ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Color.clear.frame(height: 0).id("top")
                    if !people.isEmpty || profile.birthYear == nil { peopleRow }
                    if let w = who { content(w, proxy) } else { askYear }
                    Text(ui.FOOTER).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.horizontal, 4)
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            } }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, TVInk.tone)
        .toolbar(.hidden, for: .navigationBar)
        .onReceive(timer) { now = $0 }
        .sheet(item: Binding(get: { pick.map { TVPick(id: $0) } }, set: { pick = $0?.id })) { p in
            let me = p.id == "me"
            YearPickerSheet(title: me ? "Năm sinh của bạn" : "Xem cho tuổi khác",
                            note: me ? "Năm sinh âm lịch. Sinh tháng 1, tháng 2 dương lịch trước Tết thì tính năm trước." : "Chọn năm sinh âm lịch của người cần xem. Năm sinh của bạn không đổi.",
                            year: (me ? profile.birthYear : (other > 0 ? other : nil)) ?? 1990) { y in
                if me { profile.birthYear = y; select("me") } else { other = y; Self.d.set(y, forKey: "tuvi.other"); select("y:\(y)") }
            }
        }
        .navigationDestination(isPresented: $openYear) { TuViNamView() }
        .navigationDestination(isPresented: $goDay) { if let j = openDay { DayDetailView(jd: j, todayJd: AppZone.todayJd()) } }
    }

    private struct TVPick: Identifiable { let id: String }

    private var peopleRow: some View {
        HStack(spacing: 8) {
            ScrollViewReader { sp in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(people) { p in TVChip(text: p.chip, on: p.id == who?.id) { select(p.id) }.id(p.id) }
                        if profile.birthYear == nil { TVChip(text: "+ Năm sinh của bạn", on: false) { pick = "me" } }
                    }
                    .padding(.horizontal, 1)
                }
                .onAppear { if let w = who { sp.scrollTo(w.id) } }
            }
            .fixedSize(horizontal: false, vertical: true)
            TVChip(text: "+ Tuổi khác", on: false) { pick = "other" }
        }
    }

    private var askYear: some View {
        TVCard {
            Text("Năm sinh của bạn").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Mỗi ngày Thầy luận theo tuổi: ngày hợp hay xung với tuổi, thần trực hoàng đạo hay hắc đạo, sao tốt xấu, việc nên làm và chưa nên làm, giờ tốt, hướng xuất hành.")
                .font(LAType.secondary).foregroundColor(LAColor.ink)
            Text("Chọn năm sinh âm lịch. Sinh tháng 1, tháng 2 dương lịch trước Tết thì tính năm trước, ví dụ sinh 20/1/1990 là tuổi Kỷ Tỵ (1989).")
                .font(LAType.secondary).foregroundColor(LAColor.ink2)
            TVButton(text: "Chọn năm sinh") { pick = "me" }
            Text("Năm sinh chỉ lưu trên máy, dùng chung với trang chủ và Xem ngày.").font(LAType.label).foregroundColor(LAColor.ink3)
        }
    }

    @ViewBuilder private func content(_ w: TVWho, _ proxy: ScrollViewProxy) -> some View {
        let y = Int32(w.year)
        let r = ui.reading(jd: viewJd, year: y)
        let isToday = viewJd == today
        let hour = AppZone.hour(now: now)
        let sec = Int32(hour) * 3600 + AppZone.minute(now: now) * 60 + Int32(Calendar.current.component(.second, from: now)) + 1
        let level = ui.grade(r: r, year: y)
        let text = ui.daily(r: r, level: level, isToday: isToday, hour: hour, secOfDay: sec)
        let best = ui.best(today: today, year: y)
        verdict(r, w, level: level, isToday: isToday, hour: hour, sec: sec, best: level <= 2 && best != viewJd ? best : 0) {
            viewJd = today; withAnimation { proxy.scrollTo("top", anchor: .top) }
        }
        luan(r, text)
        nenTranh(r, level)
        luck(r)
        week(y, best: best) { j in viewJd = j; withAnimation { proxy.scrollTo("top", anchor: .top) } }
        TVCard(gap: 4) {
            Button { openYear = true } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ui.yearLinkTitle(today: today)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        Text(ui.yearLinkSub(birthYear: y)).font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.lunar)
                }
                .frame(minHeight: 56).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func seal(_ label: String, _ big: String, _ sub: String) -> some View {
        VStack(spacing: 2) {
            Text(label).font(LAType.label).foregroundColor(LAColor.ink2)
            Text(big).font(LAType.title).foregroundColor(LAColor.lunar).multilineTextAlignment(.center)
            Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func verdict(_ r: DailyTuVi.Reading, _ w: TVWho, level: Int32, isToday: Bool, hour: Int32, sec: Int32, best: Int32, onToday: @escaping () -> Void) -> some View {
        let large = dts >= .xxLarge
        let pill = Text(ui.elementPill(r: r)).font(LAType.labelStrong).foregroundColor(LAColor.lunar).multilineTextAlignment(.center)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.gold, lineWidth: 1.5))
        return TVCard(gap: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ui.dateLine(r: r)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(ui.lunarLine(r: r)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !isToday {
                    Button(action: onToday) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold))
                            Text("Hôm nay").font(LAType.labelStrong)
                        }
                        .foregroundColor(LAColor.lunar).padding(.horizontal, 14).frame(minHeight: 48)
                        .background(Capsule().fill(TVInk.tintStrong))
                    }
                    .buttonStyle(.plain)
                }
            }
            if large {
                VStack(spacing: 8) {
                    HStack { seal("Tuổi", r.birth.label, ui.birthNapAm(r: r)); seal("Ngày", r.day.canChiDay.label, ui.dayNapAm(r: r)) }
                    pill
                }
                .frame(maxWidth: .infinity)
            } else {
                HStack { seal("Tuổi", r.birth.label, ui.birthNapAm(r: r)); pill; seal("Ngày", r.day.canChiDay.label, ui.dayNapAm(r: r)) }
            }
            TVRule()
            Button { openDay = r.jd; goDay = true } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Đánh giá ngày với tuổi \(r.birth.label)").font(LAType.label).foregroundColor(LAColor.ink2)
                        HStack(spacing: 8) {
                            Circle().fill(LAColor.grade(level)).frame(width: 10, height: 10)
                            Text(ui.gradeLabel(level: level)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        }
                        Text(ui.reason(r: r, level: level, best: best)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.ink3)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Xem chi tiết ngày")
            if isToday {
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(ui.hasNextGood(r: r, hour: hour) ? LAColor.gold : LAColor.ink3).frame(width: 8, height: 8).padding(.top, 7)
                    Text(ui.hourLine(r: r, hour: hour, secOfDay: sec)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func topic(_ label: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func luan(_ r: DailyTuVi.Reading, _ t: TuViText.Daily) -> some View {
        TVCard {
            Text("Thầy luận ngày").font(LAType.emphasis).foregroundColor(LAColor.lunar).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.title).font(LAType.title).foregroundColor(LAColor.ink)
                Text(t.gloss).font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            Text(t.luan).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            Text(t.sky).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            TVTerms(terms: TuViText.shared.glossary(r: r)).id("\(r.jd):\(r.birth.label)")
            TVRule()
            topic(t.workLabel, t.work)
            topic("Tài lộc", t.money)
            topic("Gia đạo", t.family)
            topic("Sức khỏe", t.health)
            if !t.today.isEmpty { topic("Việc hợp trong ngày", t.today) }
            TVRule()
            VStack(alignment: .leading, spacing: 4) {
                Text("Lời Thầy dặn").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                Text(t.loiDan).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            }
            ShareLink(item: ui.shareText(r: r, t: t)) { TVButtonLabel(text: "Chia sẻ lời luận", filled: false) }
        }
    }

    @ViewBuilder private func nenTranh(_ r: DailyTuVi.Reading, _ level: Int32) -> some View {
        let n = ui.nen(r: r, level: level)
        if !n.good.isEmpty || !n.bad.isEmpty {
            TVCard(gap: 10) {
                HStack {
                    Text("Nên và chưa nên").font(LAType.emphasis).foregroundColor(LAColor.lunar).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text("Theo trực \(n.truc)").font(LAType.label).foregroundColor(LAColor.ink2)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nên").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                    Text(n.good.joined(separator: ", ") + ".").font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Chưa nên").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2)
                    Text(n.bad.joined(separator: ", ") + ".").font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
                if !n.note.isEmpty { Text(n.note).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            }
        }
    }

    private func fact(_ label: String, _ value: String, _ sub: String, _ colors: [Color] = []) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(LAType.label).foregroundColor(LAColor.ink2)
            HStack(spacing: 6) {
                ForEach(Array(colors.enumerated()), id: \.offset) { _, c in Circle().fill(c).frame(width: 14, height: 14).overlay(Circle().stroke(LAColor.line, lineWidth: 1)) }
                Text(value).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func luck(_ r: DailyTuVi.Reading) -> some View {
        let cols = r.colors
        let f1 = fact("Giờ tốt hợp tuổi", ui.goodHoursText(r: r), ui.goodRangesText(r: r))
        let f2 = fact("Hướng xuất hành", "Hỷ thần: \(r.hyThan)", "Tài thần: \(r.taiThan)")
        let f3 = fact("Màu hợp mệnh", cols.joined(separator: ", "), ui.colorSub(r: r), cols.compactMap { swatch[$0] })
        let f4 = fact("Người tuổi hợp ngày này", ui.helpersText(r: r), ui.helpersSub(r: r))
        return TVCard(gap: 14) {
            Text("Giờ tốt, hướng tốt").font(LAType.emphasis).foregroundColor(LAColor.lunar).accessibilityAddTraits(.isHeader)
            if dts >= .xxLarge { f1; f2; f3; f4 }
            else {
                HStack(alignment: .top, spacing: 16) { f1; f2 }
                HStack(alignment: .top, spacing: 16) { f3; f4 }
            }
            if !r.colorNote.isEmpty { Text(r.colorNote).font(LAType.label).foregroundColor(LAColor.ink2) }
        }
    }

    private func week(_ y: Int32, best: Int32, onOpen: @escaping (Int32) -> Void) -> some View {
        TVCard(gap: 2) {
            Text("7 ngày tới").font(LAType.emphasis).foregroundColor(LAColor.lunar).padding(.bottom, 6).accessibilityAddTraits(.isHeader)
            ForEach(ui.weekJds(today: today).map { $0.int32Value }, id: \.self) { jd in
                TVWeekRow(jd: jd, year: y, on: jd == viewJd, best: jd == best) { onOpen(jd) }
            }
        }
    }
}

private struct TVWeekRow: View {
    let jd: Int32
    let year: Int32
    let on: Bool
    let best: Bool
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var dts
    @State private var taboo: Int?

    var body: some View {
        let ui = TuViUi.shared
        let r = ui.reading(jd: jd, year: year)
        let level = ui.grade(r: r, year: year)
        let taboos = ui.taboos(r: r)
        let s = LunarCalendar.shared.jdToDate(jd: jd)
        HStack(alignment: .center, spacing: 12) {
            VStack(spacing: 0) {
                Text(ui.weekdayShort(jd: jd)).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(1)
                Text("\(s.day)").font(LAType.emphasis).foregroundColor(LAColor.ink)
                Text("\(ui.lunarDm(jd: jd)) âm").font(LAType.label).foregroundColor(LAColor.lunar).lineLimit(1).fixedSize()
            }
            .frame(minWidth: dts >= .xxLarge ? 84 : 60)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top, spacing: 6) {
                    Circle().fill(LAColor.grade(level)).frame(width: 8, height: 8).padding(.top, 7)
                    Text(ui.weekLine(r: r, level: level)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
                FlowLayout(hSpacing: 6, vSpacing: 0, center: false) {
                    Text(ui.godChip(r: r)).font(LAType.label).foregroundColor(ui.isHoangDao(r: r) ? LAColor.lunar : LAColor.ink2).padding(.vertical, 4)
                    ForEach(Array(taboos.enumerated()), id: \.offset) { i, t in
                        Button { taboo = taboo == i ? nil : i } label: {
                            Text("· \(t)").font(LAType.label).underline().foregroundColor(taboo == i ? LAColor.lunar : LAColor.ink2).padding(.horizontal, 2).padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Xem nghĩa \(t)")
                    }
                }
                if let i = taboo { Text(ui.tabooGloss(r: r, i: Int32(i))).font(LAType.label).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                if best { Text("Gần nhất hợp việc lớn").font(LAType.labelStrong).foregroundColor(LAColor.lunar) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
        }
        .padding(8).frame(minHeight: 60)
        .background(RoundedRectangle(cornerRadius: 14).fill(on ? TVInk.tintStrong : .clear))
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .accessibilityAddTraits(on ? [.isSelected, .isButton] : [.isButton])
    }
}

/// Chữ khó trong lời luận: chip, chạm để hiện nghĩa.
private struct TVTerms: View {
    let terms: [TuViText.Term]
    @State private var open: String?
    var body: some View {
        if !terms.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Chạm vào chữ để xem nghĩa").font(LAType.label).foregroundColor(LAColor.ink2)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(terms, id: \.name) { t in
                        let on = open == t.name
                        Button { open = on ? nil : t.name } label: {
                            Text(t.name).font(LAType.label).foregroundColor(on ? LAColor.lunar : LAColor.ink2)
                                .padding(.horizontal, 14).frame(minHeight: 48)
                                .background(Capsule().fill(on ? TVInk.tintStrong : .clear))
                                .overlay(Capsule().stroke(on ? LAColor.lunar : LAColor.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? [.isSelected] : [])
                    }
                }
                if let t = terms.first(where: { $0.name == open }) {
                    Text("\(t.name): \(t.gloss)").font(LAType.secondary).foregroundColor(LAColor.ink)
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(TVInk.tint))
                }
            }
        }
    }
}
