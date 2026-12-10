import SwiftUI
import LichAmCore

/// Tab Cá nhân (PersonalScreen Android), đợt đầu: thẻ bản mệnh (sơn theo mệnh ngũ hành, ấn con giáp, mệnh, cung phi, tuổi hợp),
/// lối vào sự kiện và công cụ của bạn, cài đặt (giao diện, cỡ chữ, nhắc Rằm, Mùng 1, giờ nhắc), sao lưu, quyền riêng tư, góp ý.
/// Gia đình (người thân, nhắc sinh nhật). Thẻ năm (Kim Lâu, Tam Tai, Thái Tuế) làm ở đợt sau.
struct PersonalView: View {
    @ObservedObject private var profile = ProfileStore.shared
    @ObservedObject private var events = EventStore.shared
    @ObservedObject private var reminders = HolidayReminderStore.shared
    @AppStorage("settings.theme") private var theme = "system"
    @AppStorage("settings.text") private var textSize = "system"
    @State private var editing = false
    @State private var fact: String?
    @State private var privacy = false
    @State private var path: [String] = []
    @State private var addingMember = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let by = profile.birthYear { ProfileCard(year: by, onEdit: { editing = true }, onFact: { fact = $0 }) }
                    else { guestCard }
                    FamilyCard { addingMember = true }
                    group("Của bạn") {
                        let mine = events.events.count
                        row("bell", "Sự kiện của bạn", sub: mine > 0 ? "Giỗ, sinh nhật, ngày riêng · nhắc trước" : "Chưa có sự kiện · thêm giỗ, sinh nhật",
                            value: mine > 0 ? String(mine) : nil, ink: LAColor.lunar) {
                            NotificationCenter.default.post(name: .openTab, object: 1)
                        }
                        link("arrow.left.arrow.right", "Đổi ngày âm dương", sub: "Ngày giỗ, sinh nhật âm các năm tới", route: "convert")
                        link("book.closed", "Văn khấn", sub: "Bài khấn đã ghim, thông tin người khấn", route: "vk", ink: LAColor.lunar)
                    }
                    group("Cài đặt") {
                        menuRow("circle.lefthalf.filled", "Giao diện", value: Self.themes.first { $0.0 == theme }?.1 ?? "Theo máy") {
                            ForEach(Self.themes, id: \.0) { t in Button { theme = t.0 } label: { check(t.1, theme == t.0) } }
                        }
                        menuRow("textformat.size", "Cỡ chữ", value: Self.sizes.first { $0.0 == textSize }?.1 ?? "Theo máy") {
                            ForEach(Self.sizes, id: \.0) { t in Button { textSize = t.0 } label: { check(t.1, textSize == t.0) } }
                        }
                        toggleRow("moon", "Nhắc ngày Rằm", isOn: Binding(get: { reminders.ram }, set: { reminders.setRam($0) }))
                        toggleRow("moon.stars", "Nhắc Mùng 1", isOn: Binding(get: { reminders.mungMot }, set: { reminders.setMungMot($0) }))
                        HStack(spacing: 12) {
                            icon("clock")
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Giờ nhắc ngày lễ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                Text("Báo hôm trước, theo giờ trên máy").font(LAType.label).foregroundColor(LAColor.ink3)
                            }
                            Spacer()
                            DatePicker("", selection: Binding(get: { reminders.atDate }, set: { reminders.setAt($0) }), displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                        .padding(.vertical, 8).frame(minHeight: 52)
                    }
                    group("Dữ liệu") {
                        NavigationLink(value: "data") {
                            rowLabel("externaldrive", "Sao lưu & chuyển máy", sub: "Mang hồ sơ, sự kiện sang máy mới, iPhone hay Android")
                        }
                        .buttonStyle(.plain)
                    }
                    group("Lịch Âm") {
                        ShareLink(item: "Lịch Âm: xem ngày âm, ngày tốt, nhắc giỗ.") { rowLabel("square.and.arrow.up", "Chia sẻ cho người thân") }
                            .buttonStyle(.plain)
                        Divider().overlay(LAColor.line2)
                        row("lock.shield", "Quyền riêng tư") { privacy = true }
                        if let mail = URL(string: "mailto:\(Self.feedback)?subject=G%C3%B3p%20%C3%BD%20L%E1%BB%8Bch%20%C3%82m%20iOS%20\(Self.version)") {
                            Divider().overlay(LAColor.line2)
                            Link(destination: mail) { rowLabel("bubble.left", "Góp ý, báo lỗi") }.buttonStyle(.plain)
                        }
                    }
                    Text("Lịch Âm \(Self.version)").font(LAType.label).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16).padding(.vertical, 16)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { r in
                if r == "convert" { ConvertView() }
                else if r == "vk" { VanKhanView() }
                else if r == "data" { DataView() }
                else if r.hasPrefix("member:") { MemberDetailView(id: String(r.dropFirst(7))) }
                else if r.hasPrefix("day:"), let jd = Int32(r.dropFirst(4)) { DayDetailView(jd: jd, todayJd: AppZone.todayJd()) }
            }
        }
        .sheet(isPresented: $editing) { EditProfileSheet() }
        .sheet(isPresented: $privacy) { PrivacySheet() }
        .sheet(isPresented: $addingMember) { MemberSheet(initial: nil) }
        .alert(fact.map { ProfileFacts.shared.infoTitle(key: $0, year: Int32(profile.birthYear ?? 0), gender: Int32(profile.genderCode)) } ?? "",
               isPresented: Binding(get: { fact != nil }, set: { if !$0 { fact = nil } })) {
            Button("Đã hiểu", role: .cancel) { fact = nil }
        } message: {
            Text(fact.map { ProfileFacts.shared.infoBody(key: $0, year: Int32(profile.birthYear ?? 0), gender: Int32(profile.genderCode)) } ?? "")
        }
        .onAppear {
            // CI chụp màn: qa_profile = "edit" mở bảng sửa hồ sơ, "data" mở Sao lưu.
            switch UserDefaults.standard.string(forKey: "qa_profile") {
            case "edit": editing = true
            case "data": path = ["data"]
            case "member": addingMember = true
            default: break
            }
        }
    }

    static let themes = [("system", "Theo máy"), ("light", "Sáng"), ("dark", "Tối")]
    static let sizes = [("system", "Theo máy"), ("large", "Lớn hơn"), ("xlarge", "Rất lớn")]
    static let feedback = "gianghuynh.niit2@gmail.com"
    static var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    // MARK: thẻ khách

    private var guestCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Image(systemName: "person.crop.circle.badge.plus").font(.system(size: 28, weight: .semibold)).foregroundColor(LacquerTone.gold)
                    .frame(width: 56, height: 56).background(Circle().fill(LacquerTone.cream.opacity(0.12)))
                Text("Bạn sinh năm nào?").font(LAType.greeting).foregroundColor(LacquerTone.cream).accessibilityAddTraits(.isHeader)
            }
            Text("Để Lịch Âm xem ngày hợp tuổi, mệnh, cung phi và tuổi hợp cho bạn.").font(LAType.secondary).foregroundColor(LacquerTone.cream2)
                .fixedSize(horizontal: false, vertical: true)
            Button { editing = true } label: {
                Text("Nhập năm sinh").font(LAType.bodyStrong).foregroundColor(LacquerTone.ink)
                    .frame(maxWidth: .infinity, minHeight: 50).background(Capsule().fill(LacquerTone.cream))
            }
            .buttonStyle(.plain)
            Text("Chỉ cần năm sinh âm lịch · lưu trên máy bạn").font(LAType.label).foregroundColor(LacquerTone.cream2).frame(maxWidth: .infinity)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LinearGradient(colors: [LacquerTone.top, LacquerTone.bottom], startPoint: .top, endPoint: .bottom)))
    }

    // MARK: hàng danh sách

    private func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(LAType.title).foregroundColor(LAColor.ink).padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content() }
                .padding(.horizontal, 14).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.paper))
        }
    }

    private func icon(_ name: String, _ ink: Color = LAColor.acc) -> some View {
        Image(systemName: name).font(.system(size: 16, weight: .semibold)).foregroundColor(ink)
            .frame(width: 34, height: 34).background(Circle().fill(ink == LAColor.lunar ? LAColor.gold.opacity(0.16) : LAColor.accContainer))
    }

    private func rowLabel(_ ic: String, _ title: String, sub: String? = nil, value: String? = nil, ink: Color = LAColor.acc, chevron: Bool = true) -> some View {
        HStack(spacing: 12) {
            icon(ic, ink)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                if let sub { Text(sub).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 8)
            if let value { Text(value).font(LAType.secondary).foregroundColor(LAColor.ink2) }
            if chevron { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink3) }
        }
        .padding(.vertical, 8).frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    private func row(_ ic: String, _ title: String, sub: String? = nil, value: String? = nil, ink: Color = LAColor.acc, action: @escaping () -> Void) -> some View {
        Button(action: action) { rowLabel(ic, title, sub: sub, value: value, ink: ink) }.buttonStyle(.plain)
    }

    private func link(_ ic: String, _ title: String, sub: String, route: String, ink: Color = LAColor.acc) -> some View {
        VStack(spacing: 0) {
            Divider().overlay(LAColor.line2)
            NavigationLink(value: route) { rowLabel(ic, title, sub: sub, ink: ink) }.buttonStyle(.plain)
        }
    }

    private func menuRow<C: View>(_ ic: String, _ title: String, value: String, @ViewBuilder _ items: () -> C) -> some View {
        VStack(spacing: 0) {
            if title != "Giao diện" { Divider().overlay(LAColor.line2) }
            Menu { items() } label: { rowLabel(ic, title, value: value, chevron: false) }.buttonStyle(.plain)
        }
    }

    private func check(_ t: String, _ on: Bool) -> some View {
        if on { return AnyView(Label(t, systemImage: "checkmark")) } else { return AnyView(Text(t)) }
    }

    private func toggleRow(_ ic: String, _ title: String, isOn: Binding<Bool>) -> some View {
        VStack(spacing: 0) {
            Divider().overlay(LAColor.line2)
            Toggle(isOn: isOn) {
                HStack(spacing: 12) { icon(ic, LAColor.lunar); Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) }
            }
            .tint(LAColor.accFill)
            .padding(.vertical, 8).frame(minHeight: 52)
        }
    }
}

extension Notification.Name {
    /// Đổi tab chính (object: số tab).
    static let openTab = Notification.Name("lichAm.openTab")
}

// MARK: - Thẻ bản mệnh

/// Màu sơn theo mệnh ngũ hành (MenhTone Android): Kim xám ghi, Mộc xanh mạ, Thủy then đen, Hỏa son ấm, Thổ nâu cánh gián.
enum MenhTone {
    static func fill(_ element: String) -> Color {
        switch element {
        case "Kim": return LAColor.dyn(0x4A4946, 0x52504C)
        case "Mộc": return LAColor.dyn(0x2F6B2A, 0x2E6329)
        case "Thủy": return LAColor.dyn(0x2B2622, 0x3A332D)
        case "Hỏa": return LAColor.dyn(0x9C2A1C, 0xA3321F)
        default: return LAColor.dyn(0x7A4A22, 0x805026)
        }
    }
    static func gilt(_ element: String) -> Color { element == "Kim" ? Color(hex: 0xD9D6CC) : LacquerTone.gold }
}

private struct ProfileCard: View {
    let year: Int
    let onEdit: () -> Void
    let onFact: (String) -> Void
    @ObservedObject private var profile = ProfileStore.shared
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let pf = ProfileFacts.shared
        let y = Int32(year)
        let element = pf.element(year: y)
        let fill = MenhTone.fill(element)
        let gilt = MenhTone.gilt(element)
        let gender = profile.genderCode
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("CÁ NHÂN · \(pf.canChi(year: y).uppercased())" + (gender < 0 ? "" : gender == 0 ? " · NAM" : " · NỮ"))
                            .font(LAType.caps).tracking(1).foregroundColor(gilt).accessibilityAddTraits(.isHeader)
                        Text(profile.name.isEmpty ? "Hồ sơ của bạn" : profile.name).font(LAType.greeting).foregroundColor(LacquerTone.cream)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Mệnh \(element) · \(pf.napAm(year: y))").font(LAType.secondary).foregroundColor(LacquerTone.cream2)
                    }
                    Spacer(minLength: 0)
                    ZStack {
                        Circle().fill(fill).overlay(Circle().stroke(gilt, lineWidth: 1.5)).overlay(Circle().inset(by: 5).stroke(gilt.opacity(0.45), lineWidth: 1))
                        VStack(spacing: 0) {
                            Text(String(year)).font(LAType.meta).foregroundColor(LacquerTone.cream2)
                            Text(pf.chiName(year: y)).font(LAType.title).foregroundColor(LacquerTone.cream)
                        }
                    }
                    .frame(width: 76, height: 76)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Tuổi \(pf.canChi(year: y)), sinh năm \(year)")
                }
                Button(action: onEdit) {
                    Label("Sửa hồ sơ", systemImage: "pencil").font(LAType.secondaryStrong).foregroundColor(LacquerTone.cream)
                        .padding(.horizontal, 14).frame(minHeight: 40)
                        .background(Capsule().stroke(gilt.opacity(0.7), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(18)
            .background(fill)

            VStack(alignment: .leading, spacing: 12) {
                if gender < 0 { genderAsk }
                let facts = pf.facts(year: y, gender: Int32(gender))
                LazyVGrid(columns: dts >= .xxLarge ? [GridItem(.flexible())] : [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(facts, id: \.key) { f in
                        Button { onFact(f.key) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.cap).font(LAType.label).foregroundColor(LAColor.ink3)
                                Text(f.value).font(LAType.emphasis).foregroundColor(LAColor.ink)
                                Text(f.sub).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Xem giải thích")
                    }
                }
            }
            .padding(16)
            .background(LAColor.paper)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var genderAsk: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Bạn là Nam hay Nữ?").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
            Text("Để tính cung phi, hướng tốt và Kim Lâu đúng cho bạn.").font(LAType.label).foregroundColor(LAColor.ink2)
            HStack(spacing: 10) {
                ForEach([(false, "Nam"), (true, "Nữ")], id: \.1) { f, t in
                    Button { profile.female = f } label: {
                        Text(t).font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                            .frame(maxWidth: .infinity, minHeight: 44).background(Capsule().fill(LAColor.accContainer))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(LAColor.gold.opacity(0.5), lineWidth: 1))
    }
}

// MARK: - Sửa hồ sơ

struct EditProfileSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ProfileStore.shared.name
    @State private var gender = ProfileStore.shared.genderCode
    @State private var year = ProfileStore.shared.birthYear.map(String.init) ?? ""
    @FocusState private var yearFocus: Bool

    var body: some View {
        let y = Int(year) ?? 0
        let valid = y >= 1900 && y <= 2100
        NavigationStack {
            Form {
                Section("Tên") {
                    TextField("Tên của bạn (không bắt buộc)", text: $name).textInputAutocapitalization(.words)
                }
                Section {
                    Picker("Giới tính", selection: $gender) {
                        Text("Chưa chọn").tag(-1); Text("Nam").tag(0); Text("Nữ").tag(1)
                    }
                    .pickerStyle(.segmented)
                } header: { Text("Giới tính") } footer: { Text("Dùng để tính cung phi, hướng tốt và Kim Lâu.") }
                Section {
                    TextField("VD: 1990", text: $year).keyboardType(.numberPad).focused($yearFocus)
                    if valid {
                        Text("Tuổi \(ProfileFacts.shared.canChi(year: Int32(y))) · mệnh \(ProfileFacts.shared.element(year: Int32(y))) (\(ProfileFacts.shared.napAm(year: Int32(y))))")
                            .foregroundColor(LAColor.ink2)
                    }
                } header: { Text("Năm sinh âm lịch") } footer: { Text(ProfileFacts.shared.BIRTH_BEFORE_TET_NOTE) }
            }
            .scrollContentBackground(.hidden)
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Sửa hồ sơ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        let p = ProfileStore.shared
                        p.name = name.trimmingCharacters(in: .whitespaces)
                        p.female = gender < 0 ? nil : gender == 1
                        if valid { p.birthYear = y } else if year.isEmpty { p.birthYear = nil }
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(!year.isEmpty && !valid)
                }
            }
            .tint(LAColor.acc)
        }
        .onAppear { if year.isEmpty { yearFocus = true } }
    }
}

// MARK: - Quyền riêng tư

private struct PrivacySheet: View {
    @Environment(\.dismiss) private var dismiss
    private let paras: [(String, String)] = [
        ("Lưu trên máy bạn", "Hồ sơ, sự kiện, văn khấn đã ghim và thông tin điền trong bài đều nằm trên iPhone này. Lịch Âm không có tài khoản, không thu thập danh bạ, vị trí."),
        ("Số liệu dùng app", "Bản iPhone hiện chưa gửi số liệu dùng app hay báo lỗi đi đâu. Khi có, mục này sẽ ghi rõ gửi gì."),
        ("Sao lưu iCloud", "Nếu iPhone bật Sao lưu iCloud, dữ liệu Lịch Âm được sao lưu cùng máy vào iCloud của bạn, do Apple mã hóa."),
        ("Thông báo", "Nhắc ngày lễ, ngày giỗ được đặt ngay trên máy, không qua máy chủ."),
    ]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(paras, id: \.0) { t, b in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            Text(b).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(20)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Quyền riêng tư")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Đã hiểu") { dismiss() } } }
            .tint(LAColor.acc)
        }
    }
}
