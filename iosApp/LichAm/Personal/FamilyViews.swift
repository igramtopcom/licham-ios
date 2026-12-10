import SwiftUI
import LichAmCore

/// Người thân (ProfileStore.family Android): JSON cùng dạng trong UserDefaults "profile.family". Người có ngày sinh và bật nhắc
/// thì có sự kiện Sinh nhật đi kèm "fam-<id>" ở tab Sự kiện; sửa, xóa người thì sự kiện đi theo.
final class FamilyStore: ObservableObject {
    static let shared = FamilyStore()
    private let d = UserDefaults.standard
    private let key = "profile.family"
    @Published private(set) var members: [FamilyMember] = []
    /// Lần đầu bật nhắc mà tab Sự kiện đã có sinh nhật trùng ngày: hỏi gộp làm một hay giữ cả hai (rememberBirthdaySync Android).
    struct DupAsk: Identifiable { let id = UUID(); let m: FamilyMember; let old: UserEvent }
    @Published var dupAsk: DupAsk?

    private init() {
        members = Family.shared.read(raw: d.string(forKey: key))
        // CI chụp màn: qa_family = "demo" nạp vài người mẫu (không lưu).
        if d.string(forKey: "qa_family") == "demo" {
            let f = Family.shared
            members = [
                f.make(id: "d1", relation: "me", name: "Mẹ", gender: 1, year: 1962, dy: 1963, dm: 1, dd: 20, remind: true, remindLunar: true, hour: -1),
                f.make(id: "d2", relation: "vo", name: "Lan", gender: 1, year: 1993, dy: 0, dm: 0, dd: 0, remind: false, remindLunar: true, hour: -1),
                f.make(id: "d3", relation: "ct", name: "Bin", gender: 0, year: 2020, dy: 2020, dm: 8, dd: 2, remind: true, remindLunar: false, hour: -1),
            ].compactMap { $0 }
        }
    }

    var raw: String { Family.shared.write(list: members) }

    func member(id: String) -> FamilyMember? { members.first { $0.id == id } }

    func upsert(_ m: FamilyMember) {
        if let i = members.firstIndex(where: { $0.id == m.id }) { members[i] = m } else { members.append(m) }
        persist()
        syncBirthday(m)
    }

    func delete(id: String) {
        members.removeAll { $0.id == id }
        persist()
        if EventStore.shared.event(id: "fam-\(id)") != nil { EventStore.shared.delete(id: "fam-\(id)") }
    }

    /// Thêm người chưa có (theo id) từ tệp sao lưu; sự kiện sinh nhật đi kèm đã nằm trong phần sự kiện của tệp.
    func addMissing(_ list: [FamilyMember]) -> Int {
        var ids = Set(members.map(\.id))
        var added = 0
        for m in list where members.count < 200 && ids.insert(m.id).inserted { members.append(m); added += 1 }
        if added > 0 { persist() }
        return added
    }

    func deleteAll() {
        members = []
        persist()
    }

    private func persist() {
        if d.string(forKey: "qa_family") == "demo" { return }
        d.set(raw, forKey: key)
    }

    /// Giữ sự kiện Sinh nhật đi kèm cho khớp: bật nhắc và có ngày thì lưu (giữ mốc nhắc, giờ nhắc, ghi chú đã chỉnh); không thì xóa.
    private func syncBirthday(_ m: FamilyMember) {
        let cur = EventStore.shared.event(id: m.eventId)
        if cur == nil, let old = Family.shared.duplicate(m: m, events: EventStore.shared.events) {
            // Đợi tờ sửa đóng hẳn rồi mới hỏi (hai bảng cùng hiện thì bảng sau không lên).
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.dupAsk = DupAsk(m: m, old: old) }
            return
        }
        keep(m)
    }

    /// "Giữ cả hai": sinh nhật người thân thành sự kiện riêng.
    func keep(_ m: FamilyMember) {
        if let e = Family.shared.syncedEvent(m: m, cur: EventStore.shared.event(id: m.eventId)) { EventStore.shared.save(e) }
        else if EventStore.shared.event(id: m.eventId) != nil { EventStore.shared.delete(id: m.eventId) }
    }

    /// "Gộp làm một": bỏ sự kiện cũ, giữ cách nhắc và ghi chú của nó cho sinh nhật người thân.
    func merge(_ m: FamilyMember, _ old: UserEvent) {
        guard let e = Family.shared.merged(m: m, old: old) else { return }
        EventStore.shared.delete(id: old.id)
        EventStore.shared.save(e)
    }
}

// MARK: - Thẻ Gia đình

struct FamilyCard: View {
    @ObservedObject private var store = FamilyStore.shared
    let onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Gia đình").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                if !store.members.isEmpty { Text("\(store.members.count) người").font(LAType.label).foregroundColor(LAColor.ink3) }
            }
            .padding(.horizontal, 4)
            VStack(alignment: .leading, spacing: 0) {
                if store.members.isEmpty {
                    Text("Thêm bố mẹ, vợ chồng, người yêu, con cái để xem tuổi, mệnh từng người và nhắc sinh nhật.")
                        .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 10)
                }
                ForEach(Array(store.members.enumerated()), id: \.element.id) { i, m in
                    if i > 0 { Divider().overlay(LAColor.line2) }
                    NavigationLink(value: "member:" + m.id) { MemberRow(m: m) }.buttonStyle(.plain)
                }
                Divider().overlay(LAColor.line2)
                Button(action: onAdd) {
                    Label("Thêm người thân", systemImage: "plus").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14).padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.paper))
        }
    }
}

/// Ấn tuổi nhỏ: tròn màu mệnh, tên chi giữa.
struct ChiSeal: View {
    let year: Int
    var size: CGFloat = 48
    var body: some View {
        let element = ProfileFacts.shared.element(year: Int32(year))
        let gilt = MenhTone.gilt(element)
        ZStack {
            Circle().fill(MenhTone.fill(element)).overlay(Circle().stroke(gilt, lineWidth: 1.2))
            Text(ProfileFacts.shared.chiName(year: Int32(year))).font(size > 56 ? LAType.title : LAType.secondaryStrong).foregroundColor(LacquerTone.cream)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct MemberRow: View {
    let m: FamilyMember
    var body: some View {
        let rel = Family.shared.relation(code: m.relation).label
        HStack(spacing: 12) {
            ChiSeal(year: Int(m.year))
            VStack(alignment: .leading, spacing: 1) {
                (Text(Family.shared.display(m: m)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                 + Text(m.name.isEmpty || m.name == rel ? "" : " · \(rel)").font(LAType.body).foregroundColor(LAColor.ink3))
                Text(Family.shared.factLine(m: m)).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(2)
                Text(Family.shared.dateLine(m: m)).font(LAType.label).foregroundColor(LAColor.ink3)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.acc)
        }
        .padding(.vertical, 8).frame(minHeight: 60)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Chi tiết người thân

struct MemberDetailView: View {
    let id: String
    @ObservedObject private var store = FamilyStore.shared
    @State private var editing = false
    @State private var confirmDelete = false
    @State private var fact: String?
    @State private var compat = false
    @ObservedObject private var profile = ProfileStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if let m = store.member(id: id) { content(m) } else {
                Text("Người này không còn trong danh sách.").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(20)
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle("Người thân")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LAColor.bg, for: .navigationBar)
    }

    @ViewBuilder private func content(_ m: FamilyMember) -> some View {
        let g = Int32(Family.shared.genderOf(m: m))
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    ChiSeal(year: Int(m.year), size: 64)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Family.shared.relation(code: m.relation).label.uppercased()).font(LAType.caps).tracking(1).foregroundColor(LAColor.lunar)
                        Text(Family.shared.display(m: m)).font(LAType.greeting).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text(Family.shared.dateLine(m: m)).font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(ProfileFacts.shared.facts(year: m.year, gender: g), id: \.key) { f in
                        Button { fact = f.key } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.cap).font(LAType.label).foregroundColor(LAColor.ink3)
                                Text(f.value).font(LAType.emphasis).foregroundColor(LAColor.ink)
                                Text(f.sub).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper))
                        }
                        .buttonStyle(.plain)
                    }
                }
                linksCard(m, gender: g)
                birthdayCard(m)
                HStack(spacing: 12) {
                    Button { editing = true } label: {
                        Label("Sửa", systemImage: "pencil").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                            .frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(LAColor.accContainer))
                    }
                    Button { confirmDelete = true } label: {
                        Label("Xóa", systemImage: "trash").font(LAType.bodyStrong).foregroundColor(LAColor.red)
                            .frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(LAColor.redContainer))
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .sheet(isPresented: $editing) { MemberSheet(initial: m) }
        .confirmationDialog("Xóa \(Family.shared.display(m: m))?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Xóa", role: .destructive) { store.delete(id: m.id); dismiss() }
            Button("Hủy", role: .cancel) {}
        } message: { Text(m.remind ? "Nhắc sinh nhật ở tab Sự kiện cũng bị xóa." : "Không hoàn tác được.") }
        .alert(fact.map { ProfileFacts.shared.infoTitle(key: $0, year: m.year, gender: g) } ?? "",
               isPresented: Binding(get: { fact != nil }, set: { if !$0 { fact = nil } })) {
            Button("Đã hiểu", role: .cancel) { fact = nil }
        } message: { Text(fact.map { ProfileFacts.shared.infoBody(key: $0, year: m.year, gender: g) } ?? "") }
        .alert(compatLines(m).first ?? "", isPresented: $compat) {
            Button("Đóng", role: .cancel) {}
        } message: { Text(compatLines(m).dropFirst().joined(separator: "\n") + "\n\n" + MemberUi.shared.COMPAT_NOTE) }
    }

    private func compatLines(_ m: FamilyMember) -> [String] {
        guard let my = profile.birthYear else { return [] }
        return MemberUi.shared.compat(myYear: Int32(my), year: m.year)
    }

    /// Nhóm "Xem cho …": ngày theo tuổi, tìm ngày tốt, hướng, la bàn, hợp tuổi với chủ máy (PersonDetailScreen Android).
    private func linksCard(_ m: FamilyMember, gender g: Int32) -> some View {
        let label = Family.shared.display(m: m)
        let cc = MemberUi.shared.canChi(year: m.year)
        return VStack(alignment: .leading, spacing: 0) {
            Text("Xem cho \(label)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.bottom, 6)
            VStack(spacing: 0) {
                NavigationLink { DayDetailView(jd: AppZone.todayJd(), todayJd: AppZone.todayJd(), forYear: Int(m.year)) } label: {
                    linkRow("calendar", "Ngày tốt xấu theo tuổi \(cc)", "Hôm nay, và chọn ngày khác")
                }
                Divider().padding(.leading, 52)
                NavigationLink { MemberPurposeList(year: Int(m.year), label: label) } label: {
                    linkRow("magnifyingglass", "Tìm ngày tốt cho việc…", "Cưới hỏi, khai trương, làm nhà…")
                }
                Divider().padding(.leading, 52)
                NavigationLink { HuongView(roomCode: "nha") } label: {
                    linkRow("house", "Hướng hợp tuổi", MemberUi.shared.huongSub(gender: g))
                }
                Divider().padding(.leading, 52)
                NavigationLink { CompassView(start: MemberUi.shared.compassStart(year: m.year, gender: g, name: m.name)) } label: {
                    linkRow("safari", "La bàn hợp tuổi \(label)", MemberUi.shared.compassSub(year: m.year, gender: g))
                }
                if let my = profile.birthYear {
                    Divider().padding(.leading, 52)
                    Button { compat = true } label: {
                        linkRow("person.2", "Tuổi \(label) hợp với bạn không?", "\(cc) và \(MemberUi.shared.canChi(year: Int32(my)))")
                    }
                }
            }
            .buttonStyle(.plain)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper))
        }
    }

    private func linkRow(_ icon: String, _ title: String, _ sub: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 18, weight: .medium)).foregroundColor(LAColor.acc).frame(width: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(LAType.bodyStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                Text(sub).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink3)
        }
        .padding(.horizontal, 12).padding(.vertical, 10).frame(minHeight: 56).contentShape(Rectangle())
    }

    /// Sinh nhật: bật nhắc, lần tới, nhắc theo âm hay dương (đồng bộ sự kiện Sinh nhật ở tab Sự kiện).
    private func birthdayCard(_ m: FamilyMember) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Sinh nhật")
            if !m.hasDate {
                Text("Chưa có ngày sinh nên chưa nhắc được. Bấm \"Sửa\" để thêm ngày sinh.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Toggle(isOn: Binding(get: { m.remind }, set: { on in update(m, remind: on, lunar: m.remindLunar) })) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Nhắc sinh nhật").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        if let n = MemberUi.shared.nextBirthday(m: m, today: AppZone.todayJd()) {
                            Text(n).font(LAType.label).foregroundColor(LAColor.ink3)
                        }
                    }
                }
                .tint(LAColor.accFill)
                if m.remind {
                    Text("Nhắc theo").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                    DetailSegmented(options: ["Âm lịch", "Dương lịch"], selected: Binding(get: { m.remindLunar ? 0 : 1 }, set: { i in
                        update(m, remind: true, lunar: i == 0)
                    }))
                }
            }
        }
        .card()
    }

    private func update(_ m: FamilyMember, remind: Bool, lunar: Bool) {
        if let n = Family.shared.make(id: m.id, relation: m.relation, name: m.name, gender: m.gender, year: m.year, dy: m.dy, dm: m.dm, dd: m.dd,
                                      remind: remind, remindLunar: lunar, hour: m.hour) {
            store.upsert(n)
        }
    }
}

/// "Tìm ngày tốt cho việc…" của một người thân: chọn việc rồi xem ngày theo tuổi người đó.
struct MemberPurposeList: View {
    let year: Int
    let label: String
    var body: some View {
        List {
            Section {
                ForEach(PurposeCardUi.shared.allPurposes().filter { $0.code != "TOT_XAU_CHUNG" }, id: \.code) { p in
                    NavigationLink(p.shortName) { PickDaysView(purpose: p, forYear: year) }
                        .font(LAType.body).foregroundColor(LAColor.ink)
                }
            } footer: {
                Text("Xem theo tuổi \(label) (\(MemberUi.shared.canChi(year: Int32(year))) \(String(year))).").font(LAType.label)
            }
        }
        .navigationTitle("Tìm ngày tốt cho \(label)")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Thêm, sửa người thân

struct MemberSheet: View {
    let initial: FamilyMember?
    @Environment(\.dismiss) private var dismiss
    @State private var relation = ""
    @State private var name = ""
    @State private var gender = -1
    @State private var yearText = ""
    @State private var full = false
    @State private var date = Calendar.current.date(from: DateComponents(year: 1970, month: 1, day: 1)) ?? Date()
    @State private var remind = true
    @State private var remindLunar = true
    @State private var loaded = false
    /// Ảnh chụp lúc mở tờ: khác đi là đã sửa, vuốt xuống hay Hủy thì hỏi "Bỏ thay đổi?" (FormSheet Android).
    @State private var base = ""
    @State private var askDiscard = false
    private var sig: String { "\(relation)|\(name)|\(gender)|\(yearText)|\(full)|\(date.timeIntervalSince1970)|\(remind)|\(remindLunar)" }
    private var dirty: Bool { loaded && sig != base }

    private var relGender: Int { relation.isEmpty ? -1 : Int(Family.shared.relation(code: relation).gender) }
    private var parts: (Int, Int, Int) {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return (c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }
    private var year: Int? {
        if full { let p = parts; return Int(Family.shared.lunarYearOf(y: Int32(p.0), m: Int32(p.1), d: Int32(p.2))) }
        return Int(yearText).flatMap { (1900...2100).contains($0) ? $0 : nil }
    }
    private var hint: String? {
        if relation.isEmpty { return "Chọn quan hệ để lưu." }
        if year == nil { return "Nhập năm sinh để lưu." }
        if relGender < 0 && gender < 0 { return "Chọn giới tính để lưu." }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Quan hệ") {
                    FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                        ForEach(Family.shared.RELATIONS, id: \.code) { r in
                            let on = relation == r.code
                            Button { relation = r.code } label: {
                                Text(r.label).font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink)
                                    .padding(.horizontal, 14).frame(minHeight: 40)
                                    .background(Capsule().fill(on ? LAColor.accFill : LAColor.paper2))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }
                if !relation.isEmpty && relGender < 0 {
                    Section("Giới tính") {
                        Picker("Giới tính", selection: $gender) { Text("Nam").tag(0); Text("Nữ").tag(1) }.pickerStyle(.segmented)
                    }
                }
                Section("Tên gọi") {
                    TextField("VD: Mẹ, Lan, Bin", text: $name).textInputAutocapitalization(.words)
                }
                Section {
                    Toggle("Nhớ cả ngày sinh", isOn: $full.animation()).tint(LAColor.accFill)
                    if full {
                        DatePicker("Ngày sinh (dương lịch)", selection: $date, in: Self.range, displayedComponents: .date)
                            .environment(\.locale, Locale(identifier: "vi_VN"))
                        if let y = year { Text("Tuổi \(ProfileFacts.shared.canChi(year: Int32(y))) (năm âm \(String(y)))").foregroundColor(LAColor.ink2) }
                    } else {
                        TextField("Năm sinh âm lịch, VD: 1962", text: $yearText).keyboardType(.numberPad)
                        if let y = year { Text("Tuổi \(ProfileFacts.shared.canChi(year: Int32(y))) · mệnh \(ProfileFacts.shared.element(year: Int32(y)))").foregroundColor(LAColor.ink2) }
                    }
                } header: { Text("Ngày sinh") } footer: { Text(ProfileFacts.shared.BIRTH_BEFORE_TET_NOTE) }
                if full {
                    Section {
                        Toggle("Nhắc sinh nhật", isOn: $remind).tint(LAColor.accFill)
                        if remind {
                            Picker("Nhắc theo", selection: $remindLunar) { Text("Âm lịch").tag(true); Text("Dương lịch").tag(false) }.pickerStyle(.segmented)
                        }
                    } footer: { Text("Hiện ở tab Sự kiện, nhắc đúng ngày lúc 7:00 sáng.") }
                }
            }
            .scrollContentBackground(.hidden)
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle(initial == nil ? "Thêm người thân" : "Sửa người thân")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { if dirty { askDiscard = true } else { dismiss() } } }
                ToolbarItem(placement: .confirmationAction) { Button("Lưu") { save() }.fontWeight(.bold).disabled(hint != nil) }
                ToolbarItem(placement: .bottomBar) { if let hint { Text(hint).font(LAType.label).foregroundColor(LAColor.ink3) } }
            }
            .tint(LAColor.acc)
            .confirmationDialog("Bỏ thay đổi?", isPresented: $askDiscard, titleVisibility: .visible) {
                Button("Bỏ", role: .destructive) { dismiss() }
                Button("Tiếp tục sửa", role: .cancel) {}
            } message: { Text("Những gì bạn vừa nhập sẽ không được lưu.") }
        }
        .interactiveDismissDisabled(dirty)
        .onAppear(perform: load)
    }

    private static let range: ClosedRange<Date> = {
        let c = Calendar.current
        return c.date(from: DateComponents(year: 1900, month: 1, day: 31))!...c.date(from: DateComponents(year: 2100, month: 12, day: 31))!
    }()

    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let m = initial else { base = sig; return }
        relation = m.relation; name = m.name; gender = Int(m.gender); yearText = String(m.year)
        full = m.hasDate; remind = m.hasDate ? m.remind : true; remindLunar = m.remindLunar
        if m.hasDate, let d = Calendar.current.date(from: DateComponents(year: Int(m.dy), month: Int(m.dm), day: Int(m.dd))) { date = d }
        base = sig
    }

    private func save() {
        guard hint == nil, let y = year else { return }
        let p = parts
        let g = relGender >= 0 ? relGender : gender
        if let m = Family.shared.make(id: initial?.id ?? UUID().uuidString.lowercased(), relation: relation, name: name, gender: Int32(g), year: Int32(y),
                                      dy: Int32(full ? p.0 : 0), dm: Int32(full ? p.1 : 0), dd: Int32(full ? p.2 : 0),
                                      remind: full && remind, remindLunar: remindLunar, hour: initial?.hour ?? -1) {
            FamilyStore.shared.upsert(m)
        }
        dismiss()
    }
}
