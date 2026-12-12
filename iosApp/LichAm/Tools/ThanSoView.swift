import SwiftUI
import LichAmCore

// Thần số học (Android ui/thanso/ThanSoPage): nhập họ tên khai sinh và ngày sinh dương lịch, xem số chủ đạo, năm và tháng cá nhân;
// bản đầy đủ (Lịch Âm Plus, SPEC-033) thêm chân dung, chương năm, bộ số cốt lõi, chỉ số thêm, biểu đồ ngày sinh, 4 đỉnh cao.
// Hợp đôi: so với người thứ hai, miễn phí tên kiểu cặp số và câu tóm.

/// Một người được xem: [kind] mã kiểu quan hệ gợi ý cho Hợp đôi; [saved] có trong danh sách đã xem (xóa được).
struct TSPerson: Identifiable, Equatable {
    let name: String
    let d: Int, m: Int, y: Int
    var label = ""
    var kind: String? = nil
    var saved = false
    var id: String { ThanSoUi.shared.keyOf(name: name, d: Int32(d), m: Int32(m), y: Int32(y)) }
    var short: String { ThanSoUi.shared.short(name: name) }
    var encoded: String { "\(name)|\(d)|\(m)|\(y)" }
    func same(_ o: TSPerson) -> Bool { id == o.id }

    static func decode(_ s: String) -> TSPerson? {
        let p = s.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard p.count >= 4, let d = Int(p[1]), let m = Int(p[2]), let y = Int(p[3]) else { return nil }
        return TSPerson(name: p[0], d: d, m: m, y: y, label: ThanSoUi.shared.short(name: p[0]), kind: p.count > 4 && !p[4].isEmpty ? p[4] : nil)
    }
}

/// Người đã xem (lưu 8 người trên máy) và người điền sẵn lần sau, cùng khóa với prefs "thanso" Android.
enum TSStore {
    private static let d = UserDefaults.standard
    static func saved() -> [TSPerson] {
        (d.string(forKey: "thanso.people") ?? "").split(separator: "\n").compactMap { TSPerson.decode(String($0)) }.map { (q: TSPerson) -> TSPerson in var p = q; p.saved = true; return p }
    }
    static func remember(_ p: TSPerson, last: Bool = true) {
        var seen = Set<String>()
        let list = ([p] + saved()).filter { seen.insert($0.id).inserted }.prefix(8)
        d.set(list.map(\.encoded).joined(separator: "\n"), forKey: "thanso.people")
        if last { d.set(p.encoded, forKey: "thanso.last") }
    }
    static func forget(_ p: TSPerson) {
        d.set(saved().filter { !$0.same(p) }.map(\.encoded).joined(separator: "\n"), forKey: "thanso.people")
        if let l = d.string(forKey: "thanso.last").flatMap(TSPerson.decode), l.same(p) { d.removeObject(forKey: "thanso.last") }
    }
    static var last: TSPerson? { d.string(forKey: "thanso.last").flatMap(TSPerson.decode) }
}

/// Vòng số: viền vàng hai lớp, số xanh (≤ 28); [solid]: ấn sơn mài (đỉnh đang ở).
struct TSRing: View {
    let text: String
    let size: CGFloat
    var big = false
    var solid = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Group {
            if solid {
                LacquerSeal(fill: zChiem, size: size) { Text(text).font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (text.count > 2 ? 14 : 18))).foregroundColor(HubCream) }
            } else {
                ZStack {
                    Circle().fill(LAColor.paper)
                    Circle().fill(LAColor.gold.opacity(scheme == .dark ? 0.20 : 0.14))
                    Circle().strokeBorder(LAColor.gold, lineWidth: 3)
                    if big { Circle().inset(by: 7).stroke(LAColor.gold.opacity(0.5), lineWidth: 1) }
                    Text(text).font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (!big ? (text.count > 2 ? 14 : 18) : (text.count > 2 ? 22 : 28)))).foregroundColor(LAColor.acc)
                }
                .frame(width: size, height: size)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Nút viền kem trên nền sơn mài (LacquerPill Android).
struct TSPill: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.labelStrong).foregroundColor(HubCream).padding(.horizontal, 14).frame(minHeight: 40)
                .overlay(Capsule().stroke(HubCream.opacity(0.55), lineWidth: 1.2))
                .frame(minHeight: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Vạch màu bên trái (LeftBar Android).
private struct TSBar<C: View>: View {
    let color: Color
    @ViewBuilder let content: () -> C
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 3)
            VStack(alignment: .leading, spacing: 3, content: content).frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct TSMore: View {
    let open: Bool
    let closed: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(open ? "Thu gọn" : closed).font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.acc)
            }
            .frame(maxWidth: .infinity, minHeight: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private func tsT(_ s: String, _ f: Font = LAType.secondary, _ c: Color = LAColor.ink) -> some View {
    Text(s).font(f).foregroundColor(c).fixedSize(horizontal: false, vertical: true)
}

private var tsMuted: Color { LAColor.ink3 }

struct ThanSoView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var family = FamilyStore.shared
    @State private var showing: TSPerson?
    @State private var pairing = false
    @State private var partner: TSPerson?
    @State private var savedRev = 0

    init() {
        let d = UserDefaults.standard
        // CI: qa_ts_person "Họ tên|ngày|tháng|năm" mở thẳng kết quả; qa_ts_pair "Họ tên|ngày|tháng|năm|kiểu" mở Hợp đôi.
        _showing = State(initialValue: d.string(forKey: "qa_ts_person").flatMap(TSPerson.decode))
        _partner = State(initialValue: d.string(forKey: "qa_ts_pair").flatMap(TSPerson.decode))
    }

    private var quick: [TSPerson] {
        _ = savedRev
        var list: [TSPerson] = []
        for m in family.members where m.hasDate && !m.name.isEmpty {
            let rel = Family.shared.relation(code: m.relation).label
            list.append(TSPerson(name: m.name, d: Int(m.dd), m: Int(m.dm), y: Int(m.dy), label: "\(m.name) · \(rel.lowercased())",
                                 kind: ThanSoUi.shared.kindOfRelation(code: m.relation)?.code))
        }
        list += TSStore.saved()
        var seen = Set<String>()
        return list.filter { seen.insert($0.id).inserted }
    }

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: partner != nil ? "Hợp đôi" : "Thần số học") {
                if partner != nil || pairing { partner = nil; pairing = false }
                else if showing != nil { showing = nil }
                else { dismiss() }
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Color.clear.frame(height: 0).id("top")
                        if let p = showing {
                            if let o = partner {
                                TSPairView(a: p, b: o, onKind: { k in var n = o; n.kind = k; partner = n }, onChange: { partner = nil }, onBack: { partner = nil; pairing = false })
                            } else if pairing {
                                TSInput(quick: quick.filter { !$0.same(p) }, pairWith: p, onBack: { pairing = false }, onForget: forget) { n in
                                    TSStore.remember(n, last: false); partner = n
                                }
                            } else {
                                TSResult(p: p, onChange: { showing = nil }, onPair: { pairing = true })
                            }
                        } else {
                            TSInput(quick: quick, onForget: forget) { n in TSStore.remember(n); showing = n }
                        }
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
                }
                .onChange(of: showing?.id) { _ in proxy.scrollTo("top") }
                .onChange(of: pairing) { _ in proxy.scrollTo("top") }
                .onChange(of: partner?.id) { _ in proxy.scrollTo("top") }
                .onAppear {
                    // CI: qa_ts_at core | chart | pin cuộn tới một thẻ của bản đầy đủ.
                    if let at = UserDefaults.standard.string(forKey: "qa_ts_at") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { proxy.scrollTo("ts-" + at, anchor: .top) }
                    }
                }
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .innerStackNav(depth: partner != nil || pairing || showing != nil ? 2 : 1) {
            if partner != nil || pairing { partner = nil; pairing = false } else if showing != nil { showing = nil }
        }
        .thayFloat("Thần số học", suggestions: ["Số chủ đạo của tôi nói gì?", "Năm cá nhân này nên làm gì?", "Điểm nào tôi nên rèn thêm?"],
                   extra: { "Đang ở trang Thần số học." })
    }

    private func forget(_ p: TSPerson) { TSStore.forget(p); savedRev += 1 }
}

// MARK: - Nhập

private struct TSInput: View {
    let quick: [TSPerson]
    var pairWith: TSPerson? = nil
    var onBack: (() -> Void)? = nil
    let onForget: (TSPerson) -> Void
    let onGo: (TSPerson) -> Void
    @State private var name = ""
    @State private var date = ""
    @State private var picking = false
    @State private var forgetting: TSPerson?
    @FocusState private var focus: Bool
    private let ui = ThanSoUi.shared

    init(quick: [TSPerson], pairWith: TSPerson? = nil, onBack: (() -> Void)? = nil, onForget: @escaping (TSPerson) -> Void, onGo: @escaping (TSPerson) -> Void) {
        self.quick = quick; self.pairWith = pairWith; self.onBack = onBack; self.onForget = onForget; self.onGo = onGo
        if pairWith == nil, let l = TSStore.last {
            _name = State(initialValue: l.name)
            _date = State(initialValue: ThanSoUi.shared.dmy(d: Int32(l.d), m: Int32(l.m), y: Int32(l.y)))
        }
    }

    private var parsed: (Int, Int, Int)? {
        let p = ui.parseDate(s: date, todayJd: AppZone.todayJd()).map { $0.intValue }
        return p.count == 3 ? (p[0], p[1], p[2]) : nil
    }

    var body: some View {
        let pd = parsed
        let same = pairWith != nil && pd != nil && pairWith!.same(TSPerson(name: name, d: pd!.0, m: pd!.1, y: pd!.2))
        let valid = ui.valid(name: name) && pd != nil && !same
        ZLacquerCard(header: {
            if let w = pairWith {
                HStack {
                    ZEyebrow(text: "Hợp đôi · Thần số học")
                    Spacer()
                    if let b = onBack { TSPill(text: "Quay lại", action: b) }
                }
                Text("Hợp đôi với ai?").font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                Text("So số chủ đạo của \(w.short) với một người: người thương, bạn bè, đồng nghiệp hay người nhà.").font(LAType.secondary).foregroundColor(zCream2)
            } else {
                ZEyebrow(text: "Thần số học · Pythagoras")
                Text("Những con số của bạn").font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                Text("Từ họ tên khai sinh và ngày sinh, tìm điểm mạnh, điều nên rèn và nhịp của năm nay.").font(LAType.secondary).foregroundColor(zCream2)
            }
        }, content: {
            if !quick.isEmpty {
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(quick) { p in
                        let on = pd.map { ui.same(a: p.name, da: Int32(p.d), ma: Int32(p.m), ya: Int32(p.y), b: name, db: Int32($0.0), mb: Int32($0.1), yb: Int32($0.2)) } ?? false
                        let chip = ZChip(text: p.label, on: on) { name = p.name; date = ui.dmy(d: Int32(p.d), m: Int32(p.m), y: Int32(p.y)); focus = false }
                        if p.saved {
                            chip.contextMenu { Button(role: .destructive) { forgetting = p } label: { Label("Xóa khỏi danh sách đã xem", systemImage: "trash") } }
                        } else { chip }
                    }
                }
            }
            if quick.contains(where: \.saved) { tsT("Chạm giữ tên một người đã xem để xóa khỏi danh sách.", LAType.label, tsMuted) }
            field("Họ và tên khai sinh") {
                TextField("Ví dụ: Nguyễn Văn An", text: $name)
                    .font(LAType.body).foregroundColor(LAColor.ink).textInputAutocapitalization(.words).autocorrectionDisabled()
                    .focused($focus).submitLabel(.next)
                    .onChange(of: name) { v in if v.count > 60 { name = String(v.prefix(60)) } }
            }
            field("Ngày sinh dương lịch", trailing: AnyView(
                Button { focus = false; picking = true } label: {
                    Image(systemName: "calendar").font(.system(size: 20)).foregroundColor(LAColor.ink2).frame(width: 48, height: 48)
                }
                .buttonStyle(.plain).accessibilityLabel("Chọn trên lịch")
            )) {
                TextField("ngày/tháng/năm", text: $date)
                    .font(LAType.body).foregroundColor(LAColor.ink).keyboardType(.numberPad).focused($focus)
                    .onChange(of: date) { v in let f = ui.formatDate(raw: v); if f != v { date = f } }
                    .accessibilityLabel("Ngày sinh dương lịch, ngày tháng năm")
            }
            if let p = pd { tsT(ui.lunarLine(d: Int32(p.0), m: Int32(p.1), y: Int32(p.2)), LAType.label, LAColor.lunar) }
            Button {
                guard valid, let p = pd else { return }
                focus = false
                var n = TSPerson(name: name.trimmingCharacters(in: .whitespaces), d: p.0, m: p.1, y: p.2)
                n.kind = quick.first { $0.same(n) }?.kind
                onGo(n)
            } label: {
                Text(valid ? (pairWith != nil ? "Xem hợp đôi" : "Xem các con số") : same ? "Chọn một người khác" : "Nhập đủ tên và ngày sinh")
                    .font(LAType.bodyStrong).foregroundColor(valid ? .white : LAColor.ink2)
                    .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(valid ? LAColor.accFill : LAColor.paper2))
            }
            .buttonStyle(.plain)
            tsT("Có dấu hay không dấu đều được. Dùng tên đầy đủ trên giấy khai sinh, không dùng tên gọi ở nhà. Chỉ nhớ ngày âm thì bấm biểu tượng lịch để xem ngày dương tương ứng.", LAType.label, tsMuted)
        })
        .sheet(isPresented: $picking) {
            let start = pd.map { LunarCalendar.shared.jdFromDate(day: Int32($0.0), month: Int32($0.1), year: Int32($0.2)) } ?? LunarCalendar.shared.jdFromDate(day: 1, month: 1, year: 1990)
            ZBirthSheet(start: start, showSign: false, action: "Chọn ngày này") { jd in
                picking = false
                let s = LunarCalendar.shared.jdToDate(jd: jd)
                date = ui.dmy(d: s.day, m: s.month, y: s.year)
            }
        }
        .alert("Xóa khỏi danh sách?", isPresented: Binding(get: { forgetting != nil }, set: { if !$0 { forgetting = nil } }), presenting: forgetting) { p in
            Button("Hủy", role: .cancel) {}
            Button("Xóa", role: .destructive) {
                if let pd, ui.same(a: p.name, da: Int32(p.d), ma: Int32(p.m), ya: Int32(p.y), b: name, db: Int32(pd.0), mb: Int32(pd.1), yb: Int32(pd.2)) { name = ""; date = "" }
                onForget(p)
            }
        } message: { p in
            Text("Xóa \(p.name) (sinh \(ui.dmy(d: Int32(p.d), m: Int32(p.m), y: Int32(p.y)))) khỏi danh sách người đã xem trên máy này. Muốn xem lại thì nhập lại tên và ngày sinh.")
        }
    }

    private func field<C: View>(_ label: String, trailing: AnyView? = nil, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            HStack(spacing: 0) {
                content().padding(.vertical, 12)
                if let trailing { trailing }
            }
            .padding(.leading, 16).padding(.trailing, 4).frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
        }
    }
}

// MARK: - Kết quả

private struct TSRowPick: Identifiable { let id: Int; let row: ThanSoUi.CoreRow }

private struct TSResult: View {
    let p: TSPerson
    let onChange: () -> Void
    let onPair: () -> Void
    @Environment(\.dynamicTypeSize) private var dts
    @ObservedObject private var premium = Premium.shared
    @State private var more = false
    @State private var sheet: TSRowPick?
    @State private var chapterYear: Int
    @State private var offer: PaywallOffer?
    private let ui = ThanSoUi.shared

    init(p: TSPerson, onChange: @escaping () -> Void, onPair: @escaping () -> Void) {
        self.p = p; self.onChange = onChange; self.onPair = onPair
        let t = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd())
        _chapterYear = State(initialValue: Int(t.month == 12 ? t.year + 1 : t.year))
    }

    var body: some View {
        let todayJd = AppZone.todayJd()
        let t = LunarCalendar.shared.jdToDate(jd: todayJd)
        let year = Int(t.year), month = Int(t.month)
        let nextYear = month == 12 ? year + 1 : 0
        let r = ui.read(name: p.name, d: Int32(p.d), m: Int32(p.m), y: Int32(p.y), todayJd: todayJd)
        let lp = ui.main(n: r.lifePath)
        let full = premium.open("thanso." + p.id)
        Group {
            head(r, lp).keepPlus("thanso." + p.id, full)
            yearCard(r, year: year, month: month, nextYear: nextYear, full: full)
            if full {
                TSPortrait(r: r)
                TSChapter(r: r, year: $chapterYear, thisYear: year, thisMonth: month)
                coreCard(r).id("ts-core")
                TSExtra(r: r)
                TSChart(r: r).id("ts-chart")
                pinCard(r).id("ts-pin")
                // TS5: ảnh dài của bản đầy đủ (bản miễn phí không có nút này).
                ThanSoReportButton(sub: "Một ảnh dài: các số chính, biểu đồ ngày sinh, chân dung, năm \(String(chapterYear)) theo quý. Lưu vào máy hoặc gửi Zalo.",
                                   text: "Báo cáo thần số học · \(p.name.trimmingCharacters(in: .whitespaces))\nLịch Âm · thần số học để tham khảo",
                                   key: "\(p.id)-\(chapterYear)") { lv in
                    ThanSoReportIos.shared.person(name: p.name, d: Int32(p.d), m: Int32(p.m), y: Int32(p.y), r: r, year: Int32(chapterYear), level: lv)
                }
            } else {
                PlusInvite(title: "Xem đầy đủ thần số học", text: ui.offerBody(who: p.short, year: Int32(year), nextYear: Int32(nextYear)),
                           items: ui.offerItems(who: p.short, year: Int32(year), nextYear: Int32(nextYear))) {
                    offer = PaywallOffer(title: "Xem đầy đủ thần số học của \(p.short)", body: ui.offerBody(who: p.short, year: Int32(year), nextYear: Int32(nextYear)),
                                         includes: ui.offerItems(who: p.short, year: Int32(year), nextYear: Int32(nextYear)), traditional: false)
                }
            }
            ZCard(gap: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "person.2").font(.system(size: 18)).foregroundColor(LAColor.acc)
                    Text("Hợp đôi").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                }
                tsT("So số chủ đạo của \(p.short) với một người khác: người thương, bạn bè, đồng nghiệp hay người nhà.", LAType.secondary, LAColor.ink2)
                Button(action: onPair) {
                    Text("Chọn người để hợp đôi").font(LAType.bodyStrong).foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                }
                .buttonStyle(.plain)
            }
            TSHow()
            // Thẻ ảnh 9:16 chỉ phần miễn phí (kể cả khi đang xem đầy đủ); chữ đi kèm như trước.
            ShareImageButton(label: "Gửi kết quả", title: "Thần số học", text: ui.shareText(name: p.name, r: r, year: Int32(year), nextYear: Int32(nextYear), full: full)) {
                ThanSoShareCard(name: p.name, lifePath: r.lifePath, personalYear: r.personalYear, year: year)
            }
            .id("share")
            tsT("Thần số học để tham khảo, giúp hiểu mình và người thân hơn; việc lớn vẫn nên cân nhắc kỹ. Kết quả gửi đi không kèm ngày sinh.", LAType.label, tsMuted)
                .padding(.horizontal, 4)
        }
        .sheet(item: $sheet) { s in
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    TSRing(text: ui.label(n: s.row.n), size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.row.name).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text(s.row.source).font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                }
                tsT(s.row.text)
                TSBar(color: LAColor.line) {
                    Text("Cách tính").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                    tsT(s.row.how, LAType.label, LAColor.ink2)
                }
                Spacer(minLength: 0)
            }
            .padding(20).padding(.top, 8)
            .presentationDetents([.medium, .large])
            .background(LAColor.paper.ignoresSafeArea())
        }
        .paywall($offer)
    }

    private func head(_ r: ThanSo.Result, _ lp: ThanSoText.Main?) -> some View {
        let large = dts >= .xxLarge
        let seal: CGFloat = large ? 120 : 104
        let master = ui.isMaster(n: r.lifePath)
        return ZLacquerCard(header: {
            if large {
                who(r)
                TSPill(text: "Đổi người", action: onChange)
            } else {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) { who(r) }
                    Spacer()
                    TSPill(text: "Đổi người", action: onChange)
                }
            }
            let row = Group {
                LacquerSeal(fill: zChiem, size: seal) {
                    let t = ui.label(n: r.lifePath)
                    Text(t).font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (t.count > 2 ? 22 : 28))).foregroundColor(HubCream)
                }
                VStack(alignment: .leading, spacing: 4) {
                    ZEyebrow(text: master ? "Số chủ đạo · bậc thầy" : "Số chủ đạo")
                    Text(lp?.title ?? "").font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                    Text(ui.keywordLine(k: lp?.keywords ?? [])).font(LAType.label).foregroundColor(zCream2)
                }
            }
            if large { VStack(alignment: .leading, spacing: 14) { row }.padding(.top, 10) }
            else { HStack(spacing: 18) { row }.padding(.top, 10) }
        }, content: {
            tsT(lp?.summary ?? "")
            if let m = ui.master(n: r.lifePath) {
                TSBar(color: LAColor.acc.opacity(0.7)) {
                    Text(ui.masterHead(n: r.lifePath)).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    tsT(m)
                }
            }
            TSBar(color: LAColor.gold) {
                Text("Lời khuyên").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                tsT(lp?.advice ?? "")
            }
            if more, let lp {
                Text("Điểm mạnh").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                ZBullets(items: lp.strengths)
                Text("Nên lưu ý").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                ZBullets(items: lp.care, dot: LAColor.ink3)
                Text("Công việc, học tập").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                tsT(lp.work)
                Text("Tình cảm").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                tsT(lp.love)
            }
            TSMore(open: more, closed: "Điểm mạnh, điều nên lưu ý") { more.toggle() }
        })
    }

    @ViewBuilder
    private func who(_ r: ThanSo.Result) -> some View {
        Text(p.name).font(LAType.bodyStrong).foregroundColor(HubCream)
        Text("\(ui.dmy(d: Int32(p.d), m: Int32(p.m), y: Int32(p.y))) · \(r.age) tuổi").font(LAType.label).foregroundColor(zCream2)
    }

    private func yearCard(_ r: ThanSo.Result, year: Int, month: Int, nextYear: Int, full: Bool) -> some View {
        let py = Int(r.personalYear)
        return ZCard(gap: 12) {
            HStack {
                Text("Năm cá nhân \(String(year))").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("Chu kỳ 9 năm").font(LAType.label).foregroundColor(LAColor.ink2)
            }
            ZStack {
                Rectangle().fill(LAColor.gold.opacity(0.45)).frame(height: 1.5).padding(.horizontal, 16)
                HStack(spacing: 0) {
                    ForEach(1...9, id: \.self) { i in
                        let now = i == py
                        Text("\(i)").font(LAType.labelStrong).foregroundColor(now ? HubCream : LAColor.ink2)
                            .frame(width: now ? 34 : 28, height: now ? 34 : 28)
                            .background(Circle().fill(now ? zChiem : (i < py ? LAColor.gold.opacity(0.25) : LAColor.paper)))
                            .overlay(Circle().stroke(now ? HubGold : (i < py ? .clear : LAColor.line), lineWidth: now ? 2 : 1.5))
                        if i < 9 { Spacer(minLength: 0) }
                    }
                }
            }
            .accessibilityElement().accessibilityLabel("Năm thứ \(py) trong chu kỳ 9 năm")
            Text("Năm \(py) · \(ui.yearTheme(n: Int32(py)))").font(LAType.emphasis).foregroundColor(LAColor.ink)
            tsT(ui.yearText(n: Int32(py)))
            if let a = ui.yearAdvice(n: Int32(py)) { tsT("Lời khuyên: \(a)") }
            TSBar(color: LAColor.acc.opacity(0.7)) {
                Text("Tháng \(month) · số \(r.personalMonth)").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                tsT(ui.monthLine(py: Int32(py), month: Int32(month)))
            }
            if nextYear > 0 {
                let nn = ui.personalYear(d: Int32(p.d), m: Int32(p.m), year: Int32(nextYear))
                TSBar(color: LAColor.gold) {
                    Text("Năm \(String(nextYear)) · số \(nn) · \(ui.yearTheme(n: nn))").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    tsT(ui.yearAhead(n: nn))
                }
            }
            if !full { tsT("Chương năm \(String(nextYear > 0 ? nextYear : year)) riêng theo số chủ đạo, bốn quý và 12 tháng có trong bản đầy đủ.", LAType.label, tsMuted).padding(.top, 4) }
            tsT("Tính theo năm dương lịch, từ 1/1.", LAType.label, tsMuted)
        }
    }

    private func coreCard(_ r: ThanSo.Result) -> some View {
        let rows = ui.coreRows(r: r)
        let cols = dts >= .xxLarge ? 2 : 3
        let masters = ui.coreMasters(r: r)
        return ZCard(gap: 8) {
            Text("Bộ số cốt lõi").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: cols), spacing: 8) {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    Button { sheet = TSRowPick(id: i, row: row) } label: {
                        VStack(spacing: 4) {
                            TSRing(text: ui.label(n: row.n), size: 48)
                            if let k = row.keyword { Text(k).font(LAType.labelStrong).foregroundColor(LAColor.acc).multilineTextAlignment(.center) }
                            Text(row.name).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center).padding(.top, 4)
                            Text(row.source).font(LAType.meta).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 6).padding(.vertical, 12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(LAColor.line, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(row.name) \(ui.label(n: row.n)), \(row.source)")
                    .accessibilityHint("Xem ý nghĩa")
                }
            }
            tsT("Chạm một số để xem ý nghĩa và cách tính.", LAType.label, tsMuted).padding(.top, 2)
            if !masters.isEmpty {
                TSBar(color: LAColor.gold) {
                    Text("Số chủ trong bộ số").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    ForEach(masters, id: \.self) { tsT($0) }
                }
            }
        }
    }

    private func pinCard(_ r: ThanSo.Result) -> some View {
        let pins = ui.pins(r: r)
        return ZCard(gap: 0) {
            Text("4 đỉnh cao cuộc đời").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            tsT("Mỗi giai đoạn một chủ đề và một điều cần rèn. Tuổi tính theo dương lịch.", LAType.label, LAColor.ink2).padding(.top, 4).padding(.bottom, 12)
            ForEach(Array(pins.enumerated()), id: \.offset) { i, pin in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 4) {
                        if pin.n > 0 { TSRing(text: ui.label(n: pin.n), size: 44, solid: pin.now) }
                        else { Circle().fill(LAColor.ink3).frame(width: 8, height: 8).frame(width: 44, height: 44).overlay(Circle().stroke(LAColor.line, lineWidth: 1.5)) }
                        if i < pins.count - 1 { Rectangle().fill(LAColor.line).frame(width: 2).frame(maxHeight: .infinity) }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(pin.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        HStack(spacing: 8) {
                            Text(pin.years).font(LAType.label).foregroundColor(LAColor.ink2)
                            if pin.now {
                                Text("Bạn đang ở đây").font(LAType.labelStrong).foregroundColor(HubCream).padding(.horizontal, 8).padding(.vertical, 1)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(zChiem))
                            }
                        }
                        tsT(pin.text)
                        if let tr = pin.train { tsT(tr, LAType.label, LAColor.ink2) }
                    }
                    .padding(.bottom, i == pins.count - 1 ? 0 : 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct TSPortrait: View {
    let r: ThanSo.Result
    var body: some View {
        let ui = ThanSoUi.shared
        let pt = ui.portrait(r: r)
        ZCard(gap: 12) {
            Text("Chân dung các con số").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Chủ đạo \(ui.label(n: r.lifePath)) · Linh hồn \(ui.label(n: r.name.soul)) · Nhân cách \(ui.label(n: r.name.personality))")
                .font(LAType.labelStrong).foregroundColor(LAColor.acc)
            tsT(pt.inner.joined(separator: " "))
            tsT(pt.outer.joined(separator: " "))
            tsT(pt.chart.joined(separator: " "))
            TSBar(color: LAColor.gold) {
                Text("Hai việc làm ngay").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                ZBullets(items: pt.actions)
            }
            tsT("Ghép số chủ đạo với số linh hồn (điều bạn mong bên trong) và số nhân cách (vẻ người khác thấy), thêm mũi tên trong biểu đồ ngày sinh và đỉnh bạn đang ở.", LAType.label, tsMuted)
        }
    }
}

private struct TSChapter: View {
    let r: ThanSo.Result
    @Binding var year: Int
    let thisYear: Int
    let thisMonth: Int
    @State private var months = false
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let ui = ThanSoUi.shared
        let ch = ui.chapter(r: r, year: Int32(year))
        ZCard(gap: 12) {
            Text("Năm \(String(year)) của bạn").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                ForEach([thisYear, thisYear + 1], id: \.self) { y in ZChip(text: y == thisYear ? "Năm nay \(String(y))" : "Năm \(String(y))", on: year == y) { year = y } }
            }
            Text("Năm cá nhân số \(ch.personalYear) · \(ui.yearTheme(n: ch.personalYear)) · theo số chủ đạo \(ui.label(n: r.lifePath))").font(LAType.labelStrong).foregroundColor(LAColor.acc)
            tsT(ch.meaning)
            if let m = ch.master { tsT(m) }
            TSBar(color: LAColor.acc.opacity(0.7)) { Text("Điều dễ").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(ch.easy) }
            TSBar(color: LAColor.line) { Text("Điều khó").font(LAType.labelStrong).foregroundColor(LAColor.ink2); tsT(ch.hard) }
            TSBar(color: LAColor.gold) { Text("Nên dồn sức").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(ch.focus) }
            if let pn = ch.pinnacle { TSBar(color: LAColor.gold) { Text("Chặng mới trong năm").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(pn) } }
            if year != thisYear { tsT("Lời khuyên: \(ch.advice)") }
            Text("Bốn quý").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6).accessibilityAddTraits(.isHeader)
            ForEach(Array(ch.quarters.enumerated()), id: \.offset) { _, q in
                let now = year == thisYear && ui.quarterNow(q: q, month: Int32(thisMonth))
                TSBar(color: now ? LAColor.acc : LAColor.line) {
                    Text(ui.quarterHead(q: q, now: now)).font(LAType.labelStrong).foregroundColor(now ? LAColor.acc : LAColor.ink2)
                    tsT(ui.quarterNums(q: q), LAType.label, LAColor.ink2)
                    tsT("Nên làm: \(q.todo)")
                    tsT("Nên giữ: \(q.keep)")
                    tsT("Riêng số chủ đạo \(ui.label(n: r.lifePath)): \(q.own)")
                }
            }
            Text("12 tháng").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6).accessibilityAddTraits(.isHeader)
            if months {
                ForEach(Array(ch.months.enumerated()), id: \.offset) { _, m in
                    let now = year == thisYear && Int(m.month) == thisMonth
                    let tag = ui.tagName(m: m)
                    let head = VStack(alignment: .leading, spacing: 1) {
                        Text("Tháng \(m.month) · số \(m.number)").font(LAType.labelStrong).foregroundColor(now ? LAColor.acc : LAColor.ink2)
                        if let tag { Text(tag).font(LAType.label).foregroundColor(LAColor.acc) }
                    }
                    let txt = tsT(m.text, LAType.label, now || tag != nil ? LAColor.ink : LAColor.ink2)
                    if dts >= .xxLarge { VStack(alignment: .leading, spacing: 2) { head; txt } }
                    else { HStack(alignment: .top, spacing: 12) { head.frame(minWidth: 96, alignment: .leading); txt.frame(maxWidth: .infinity, alignment: .leading) } }
                }
            }
            TSMore(open: months, closed: "Xem 12 tháng năm \(String(year))") { months.toggle() }
            tsT(ui.chapterFoot(lifePath: r.lifePath), LAType.label, tsMuted)
        }
    }
}

private struct TSExtra: View {
    let r: ThanSo.Result
    var body: some View {
        let e = ThanSoUi.shared.extra(r: r)
        ZCard(gap: 12) {
            Text("Chỉ số thêm").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            TSBar(color: LAColor.line) {
                Text("Bảng chữ của tên").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                tsT(e.letters, LAType.label, LAColor.ink2)
                tsT(e.counts, LAType.label, LAColor.ink2)
            }
            Text("Số thiếu trong tên").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            tsT(e.missingHow, LAType.label, tsMuted)
            if let n = e.missingNone { tsT(n) } else { ZBullets(items: e.missingItems, dot: LAColor.ink3) }
            if let n = e.missingNote { tsT(n) }
            Text("Đam mê ẩn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4).accessibilityAddTraits(.isHeader)
            tsT(e.hiddenHow, LAType.label, tsMuted)
            ForEach(e.hidden, id: \.self) { tsT($0) }
            Text("Số cầu nối").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4).accessibilityAddTraits(.isHeader)
            tsT(e.bridgeHow, LAType.label, tsMuted)
            ForEach(Array(e.bridges.enumerated()), id: \.offset) { _, b in
                TSBar(color: LAColor.acc.opacity(0.7)) {
                    Text(b.head).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    tsT(b.text)
                    tsT(b.how, LAType.label, tsMuted)
                }
            }
            Text("Bài học lặp lại").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4).accessibilityAddTraits(.isHeader)
            tsT(e.lessonHow, LAType.label, tsMuted)
            if let n = e.noLesson { tsT(n) }
            ForEach(Array(e.lessons.enumerated()), id: \.offset) { _, l in
                TSBar(color: LAColor.gold) {
                    Text(l.head).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    tsT(l.how, LAType.label, LAColor.ink2)
                    tsT(l.text)
                }
            }
            tsT(e.sources, LAType.label, tsMuted)
        }
    }
}

/// Khay sơn mài 3×3 dùng chung cho biểu đồ ngày sinh và biểu đồ ghép: nhãn hàng bên trái, ô do [cell] vẽ.
private struct TSTray<Cell: View>: View {
    var legend: AnyView? = nil
    @ViewBuilder let cell: (Int) -> Cell
    var body: some View {
        VStack(spacing: 8) {
            if let legend { legend }
            ForEach([("Trí tuệ", [3, 6, 9]), ("Cảm xúc", [2, 5, 8]), ("Thể chất", [1, 4, 7])], id: \.0) { label, row in
                HStack(spacing: 8) {
                    Text(label).font(LAType.meta).foregroundColor(zCream2).frame(width: 62, alignment: .leading)
                    ForEach(row, id: \.self) { d in cell(d).frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit) }
                }
            }
        }
        .padding(16)
        .background(LacquerBackground(fill: zChiem, corner: 22, clouds: false))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .frame(maxWidth: 340).frame(maxWidth: .infinity)
    }
}

private struct TSChart: View {
    let r: ThanSo.Result
    @State private var digits = false
    var body: some View {
        let ui = ThanSoUi.shared
        let have = Set(ui.arrowCells(r: r).map { $0.intValue })
        let arrows = ui.arrows(r: r)
        ZCard(gap: 12) {
            Text("Biểu đồ ngày sinh").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            TSTray { d in
                let n = Int(ui.count(r: r, d: Int32(d)))
                let inArrow = have.contains(d)
                Text(ui.cellText(r: r, d: Int32(d)))
                    .font(n > 0 ? .custom("BeVietnamPro-Bold", size: LAType.textScale * (n > 2 ? 16 : 22)) : LAType.secondary)
                    .foregroundColor(inArrow ? HubGold : (n > 0 ? HubCream : HubCream.opacity(0.32)))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 14).fill(n > 0 || inArrow ? Color.white.opacity(0.10) : .clear))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(inArrow ? HubGold : HubCream.opacity(n > 0 ? 0.22 : 0.16), lineWidth: inArrow ? 1.5 : 1))
                    .accessibilityLabel(n > 0 ? "Số \(d), \(n) lần" : "Số \(d), không có")
            }
            tsT(ui.chartNote(r: r), LAType.label, tsMuted)
            ForEach(Array(arrows.enumerated()), id: \.offset) { _, a in
                TSBar(color: a.have ? LAColor.gold : LAColor.line) {
                    Text(a.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    tsT(a.text, LAType.secondary, LAColor.ink2)
                }
            }
            if arrows.isEmpty { tsT("Ngày sinh này không tạo mũi tên đủ 3 số hay vắng đủ 3 số; xem ý nghĩa từng số bên dưới.", LAType.secondary, LAColor.ink2) }
            if digits {
                ForEach(1...9, id: \.self) { d in
                    let n = ui.count(r: r, d: Int32(d))
                    HStack(alignment: .top, spacing: 12) {
                        Text(ui.digitLabel(r: r, d: Int32(d))).font(LAType.labelStrong).foregroundColor(n > 0 ? LAColor.acc : LAColor.ink2).frame(minWidth: 84, alignment: .leading)
                        tsT(ui.digitText(r: r, d: Int32(d)), LAType.label, LAColor.ink2).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            TSMore(open: digits, closed: "Ý nghĩa từng số") { digits.toggle() }
        }
    }
}

private struct TSHow: View {
    @State private var open = false
    var body: some View {
        ZCard(gap: 8) {
            Button { open.toggle() } label: {
                HStack {
                    Text("Cách tính").font(LAType.emphasis).foregroundColor(LAColor.ink)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2).rotationEffect(.degrees(open ? 90 : 0))
                }
                .frame(minHeight: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if open { ForEach(ThanSoUi.shared.HOW, id: \.self) { s in TSBar(color: LAColor.line) { tsT(s, LAType.secondary, LAColor.ink2) } } }
        }
    }
}

// MARK: - Hợp đôi

private struct TSPairView: View {
    let a: TSPerson
    let b: TSPerson
    let onKind: (String?) -> Void
    let onChange: () -> Void
    let onBack: () -> Void
    @ObservedObject private var premium = Premium.shared
    @Environment(\.dynamicTypeSize) private var dts
    @State private var pairYear: Int
    @State private var offer: PaywallOffer?
    @State private var allNotes = false
    private let ui = ThanSoUi.shared

    init(a: TSPerson, b: TSPerson, onKind: @escaping (String?) -> Void, onChange: @escaping () -> Void, onBack: @escaping () -> Void) {
        self.a = a; self.b = b; self.onKind = onKind; self.onChange = onChange; self.onBack = onBack
        let t = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd())
        _pairYear = State(initialValue: Int(t.month == 12 ? t.year + 1 : t.year))
    }

    var body: some View {
        let todayJd = AppZone.todayJd()
        let t = LunarCalendar.shared.jdToDate(jd: todayJd)
        let year = Int(t.year), month = Int(t.month)
        let nextYear = month == 12 ? year + 1 : 0
        let ra = ui.read(name: a.name, d: Int32(a.d), m: Int32(a.m), y: Int32(a.y), todayJd: todayJd)
        let rb = ui.read(name: b.name, d: Int32(b.d), m: Int32(b.m), y: Int32(b.y), todayJd: todayJd)
        let names = ui.shortNames(a: a.name, b: b.name)
        let na = names[0], nb = names[1]
        let kind = ui.kindOf(code: b.kind)
        let match = ui.match(a: ra.lifePath, b: rb.lifePath, kind: kind)
        let say = { (s: String) in ui.say(t: s, a: ra.lifePath, na: na, b: rb.lifePath, nb: nb) }
        let full = premium.open("thanso." + ui.pairKey(a: a.id, b: b.id))
        let seal: CGFloat = dts >= .xxLarge ? 88 : 72
        Color.clear.frame(height: 0).keepPlus("thanso." + ui.pairKey(a: a.id, b: b.id), full)
        Group {
            ZLacquerCard(header: {
                HStack {
                    ZEyebrow(text: "Hợp đôi · Thần số học")
                    Spacer()
                    TSPill(text: "Quay lại", action: onBack)
                }
                HStack(alignment: .top, spacing: 12) {
                    ForEach([(na, ra.lifePath), (nb, rb.lifePath)], id: \.0) { n, lp in
                        VStack(spacing: 4) {
                            LacquerSeal(fill: zChiem, size: seal) {
                                let s = ui.label(n: lp)
                                Text(s).font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (s.count > 2 ? 18 : 24))).foregroundColor(HubCream)
                            }
                            Text(n).font(LAType.bodyStrong).foregroundColor(HubCream).multilineTextAlignment(.center).padding(.top, 4)
                            Text(ui.main(n: lp)?.title ?? "").font(LAType.label).foregroundColor(zCream2).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.top, 8)
                Text(match.name).font(LAType.title).foregroundColor(HubCream).padding(.top, 8).accessibilityAddTraits(.isHeader)
            }, content: {
                tsT(say(match.summary))
                let mh = ui.pairMasterHead(a: ra.lifePath, na: na, b: rb.lifePath, nb: nb)
                if !mh.isEmpty { tsT(mh, LAType.label, LAColor.ink2) }
                Text("Hai người là").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4).accessibilityAddTraits(.isHeader)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(ui.KINDS, id: \.code) { k in ZChip(text: k.label, on: kind == k) { onKind(kind == k ? nil : k.code) } }
                }
                tsT(ui.kindNote(kind: kind), LAType.label, tsMuted)
            })
            if full {
                fourCard(ra, rb, na, nb)
                ZCard(gap: 12) {
                    Text("Số chủ đạo").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text("\(na) \(ui.label(n: ra.lifePath)) · \(nb) \(ui.label(n: rb.lifePath)) · \(match.name)").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    Text("Điểm hút nhau").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                    tsT(say(match.draw))
                    Text("Chỗ dễ va").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                    tsT(say(match.clash))
                    TSBar(color: LAColor.acc.opacity(0.7)) { Text("Cách làm").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(say(match.ease)) }
                    TSBar(color: LAColor.gold) { Text("Lời khuyên khi ở cùng").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(say(match.advice)) }
                }
                ForEach(Array(ui.lenses(ra: ra, na: na, rb: rb, nb: nb, kind: kind).enumerated()), id: \.offset) { _, l in
                    ZCard(gap: 12) {
                        Text(ui.lensTitle(l: l)).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text(ui.lensNums(l: l, na: na, nb: nb)).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                        tsT(ui.lensDef(l: l), LAType.label, LAColor.ink2)
                        TSBar(color: LAColor.acc.opacity(0.7)) { Text("Chỗ hợp").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(l.fit) }
                        TSBar(color: LAColor.line) { Text("Chỗ dễ va").font(LAType.labelStrong).foregroundColor(LAColor.ink2); tsT(l.clash) }
                        TSBar(color: LAColor.gold) { Text("Cách bù nhau").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(l.mend) }
                        if let br = l.bridge { TSBar(color: LAColor.acc) { Text("Đọc cùng thẻ \(br.with)").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(br.text) } }
                    }
                }
                pairChart(ui.composite(ra: ra, na: na, rb: rb, nb: nb, kind: kind), na, nb)
                pairYearCard(na, nb, kind, thisYear: year, thisMonth: month)
                ThanSoReportButton(sub: "Một ảnh dài: bốn số của hai người, biểu đồ ghép, năm \(String(pairYear)) theo quý. Lưu vào máy hoặc gửi Zalo.",
                                   text: "Hợp đôi thần số học · \(na) và \(nb)\nLịch Âm · thần số học để tham khảo",
                                   key: "\(a.id)-\(b.id)-\(pairYear)-\(kind?.name ?? "")") { lv in
                    ThanSoReportIos.shared.pair(a: ThanSoReport.Side(name: a.name, d: Int32(a.d), m: Int32(a.m), y: Int32(a.y), r: ra), na: na,
                                                b: ThanSoReport.Side(name: b.name, d: Int32(b.d), m: Int32(b.m), y: Int32(b.y), r: rb), nb: nb,
                                                year: Int32(pairYear), thisYear: Int32(year), level: lv, kind: kind)
                }
                if let k = kind {
                    ZCard(gap: 10) {
                        Text(k.heading).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        ZBullets(items: ui.kindTips(kind: k, a: ra.lifePath, na: na, b: rb.lifePath, nb: nb))
                    }
                }
            } else {
                PlusInvite(title: "Hợp đôi đầy đủ", text: ui.pairOfferBody(na: na, nb: nb, year: Int32(year), nextYear: Int32(nextYear)),
                           items: ui.pairOfferItems(year: Int32(year), nextYear: Int32(nextYear))) {
                    offer = PaywallOffer(title: "Hợp đôi đầy đủ: \(na) và \(nb)", body: ui.pairOfferBody(na: na, nb: nb, year: Int32(year), nextYear: Int32(nextYear)),
                                         includes: ui.pairOfferItems(year: Int32(year), nextYear: Int32(nextYear)), traditional: false)
                }
            }
            ShareImageButton(label: "Gửi ảnh", title: "Hợp đôi thần số", text: ui.pairShare(na: na, a: ra.lifePath, nb: nb, b: rb.lifePath, m: match, full: full)) {
                ThanSoPairShareCard(na: na, a: ra.lifePath, nb: nb, b: rb.lifePath, kind: match.name, summary: say(match.summary))
            }
            Button(action: onChange) {
                Text("Hợp đôi với người khác").font(LAType.bodyStrong).foregroundColor(LAColor.acc).frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.plain)
            tsT("Hợp đôi để tham khảo, giúp hai người hiểu nhau hơn; mối quan hệ nào cũng do hai người cùng vun đắp. Kết quả gửi đi không kèm ngày sinh.", LAType.label, tsMuted)
                .padding(.horizontal, 4)
        }
        .paywall($offer)
    }

    private func fourCard(_ ra: ThanSo.Result, _ rb: ThanSo.Result, _ na: String, _ nb: String) -> some View {
        let col: CGFloat = dts >= .xxLarge ? 84 : 64
        let masters = ui.pairMasters(ra: ra, na: na, rb: rb, nb: nb)
        return ZCard(gap: 10) {
            Text("So bốn số").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            tsT(ui.fourDef(), LAType.label, LAColor.ink2)
            HStack(alignment: .bottom) {
                Spacer()
                ForEach([na, nb], id: \.self) { Text($0).font(LAType.labelStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center).frame(width: col) }
            }
            .accessibilityHidden(true)
            ForEach(Array(ui.four(ra: ra, rb: rb).enumerated()), id: \.offset) { _, f in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(f.name).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        if f.same { Text("cùng số").font(LAType.label).foregroundColor(LAColor.acc) }
                    }
                    Spacer()
                    TSRing(text: ui.label(n: f.a), size: 44).frame(width: col)
                    TSRing(text: ui.label(n: f.b), size: 44).frame(width: col)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(f.name): \(na) \(ui.label(n: f.a)), \(nb) \(ui.label(n: f.b))" + (f.same ? ", cùng số" : ""))
            }
            tsT("Ba số sau tính từ họ tên khai sinh.", LAType.label, tsMuted)
            if !masters.isEmpty {
                TSBar(color: LAColor.gold) {
                    Text("Số chủ của hai người").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    ForEach(masters, id: \.self) { tsT($0) }
                }
            }
        }
    }

    private func dot(_ c: Color, _ on: Bool) -> some View {
        Circle().fill(on ? c : .clear).overlay(Circle().stroke(c.opacity(on ? 0 : 0.45), lineWidth: 1)).frame(width: 10, height: 10)
    }

    private func pairChart(_ cp: HopDoiSau.Composite, _ na: String, _ nb: String) -> some View {
        let notes = cp.notes
        let shown = allNotes ? notes : Array(notes.prefix(5))
        let legend = AnyView(HStack(spacing: 16) {
            ForEach([(na, HubCream), (nb, HubGold)], id: \.0) { n, c in HStack(spacing: 6) { dot(c, true); Text(n).font(LAType.label).foregroundColor(zCream2) } }
            Spacer()
        }.accessibilityHidden(true))
        return ZCard(gap: 12) {
            Text("Biểu đồ ghép").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            tsT(ui.chartDef(), LAType.label, LAColor.ink2)
            TSTray(legend: legend) { d in
                let cell = cp.cells[d - 1]
                let any = cell.a > 0 || cell.b > 0
                VStack(spacing: 4) {
                    Text("\(d)").font(any ? .custom("BeVietnamPro-Bold", size: LAType.textScale * (22)) : LAType.secondary).foregroundColor(any ? HubCream : HubCream.opacity(0.32))
                    HStack(spacing: 6) { dot(HubCream, cell.a > 0); dot(HubGold, cell.b > 0) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: 14).fill(any ? Color.white.opacity(0.10) : .clear))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(HubCream.opacity(any ? 0.22 : 0.16), lineWidth: 1))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Số \(d): \(na) \(cell.a > 0 ? "có" : "không có"), \(nb) \(cell.b > 0 ? "có" : "không có")")
            }
            ForEach(Array(shown.enumerated()), id: \.offset) { _, n in
                let bar = ui.noteBar(n: n)
                TSBar(color: bar == 0 ? LAColor.gold : bar == 1 ? LAColor.acc.opacity(0.7) : LAColor.line) {
                    if !n.head.isEmpty { Text(n.head).font(LAType.labelStrong).foregroundColor(LAColor.acc) }
                    tsT(ui.noteText(n: n))
                }
            }
            if notes.count > 5 { TSMore(open: allNotes, closed: "Xem thêm \(notes.count - 5) ý") { allNotes.toggle() } }
            tsT("Biểu đồ đếm các chữ số trong ngày sinh dương lịch (ngày, tháng, năm); số 0 không tính.", LAType.label, tsMuted)
        }
    }

    private func pairYearCard(_ na: String, _ nb: String, _ kind: HopDoi.Kind?, thisYear: Int, thisMonth: Int) -> some View {
        let yp = ui.pairYear(year: Int32(pairYear), na: na, dA: Int32(a.d), mA: Int32(a.m), nb: nb, dB: Int32(b.d), mB: Int32(b.m), thisYear: Int32(thisYear), kind: kind)
        return ZCard(gap: 12) {
            Text("Năm \(String(pairYear)) của hai người").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                ForEach([thisYear, thisYear + 1], id: \.self) { y in ZChip(text: y == thisYear ? "Năm nay \(String(y))" : "Năm \(String(y))", on: pairYear == y) { pairYear = y } }
            }
            Text("\(na) năm cá nhân số \(yp.pyA) · \(nb) năm cá nhân số \(yp.pyB)").font(LAType.labelStrong).foregroundColor(LAColor.acc)
            tsT(yp.together)
            TSBar(color: LAColor.gold) { Text("Nhịp chung").font(LAType.labelStrong).foregroundColor(LAColor.acc); tsT(yp.rhythm) }
            Text("Bốn quý").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6).accessibilityAddTraits(.isHeader)
            tsT(ui.yearDef(), LAType.label, LAColor.ink2)
            ForEach(Array(yp.quarters.enumerated()), id: \.offset) { _, q in
                let now = pairYear == thisYear && ui.pairQuarterNow(q: q, month: Int32(thisMonth))
                TSBar(color: now ? LAColor.acc : LAColor.line) {
                    Text(ui.pairQuarterHead(q: q, now: now)).font(LAType.labelStrong).foregroundColor(now ? LAColor.acc : LAColor.ink2)
                    tsT(ui.pairQuarterNums(q: q, na: na, nb: nb), LAType.label, LAColor.ink2)
                    tsT("Cùng làm: \(q.text)")
                }
            }
            tsT("Năm cá nhân tính theo năm dương lịch, từ 1/1; tháng cá nhân = năm cá nhân + tháng.", LAType.label, tsMuted)
        }
    }
}
