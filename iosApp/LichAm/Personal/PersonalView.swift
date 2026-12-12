import SwiftUI
import WidgetKit
import LichAmCore

/// Tab Cá nhân (PersonalScreen Android), đợt đầu: thẻ bản mệnh (sơn theo mệnh ngũ hành, ấn con giáp, mệnh, cung phi, tuổi hợp),
/// lối vào sự kiện và công cụ của bạn, cài đặt (giao diện, cỡ chữ, nhắc Rằm, Mùng 1, giờ nhắc), sao lưu, quyền riêng tư, góp ý.
/// Gia đình (người thân, nhắc sinh nhật), thẻ năm (Kim Lâu, Hoang Ốc, Tam Tai, Thái Tuế, cả nhà đứng tên làm nhà).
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
    @AppStorage("settings.showThay") private var showThay = true
    @AppStorage("settings.vnTime") private var vnTime = false
    @ObservedObject private var thayMemory = ThayMemoryStore.shared
    @ObservedObject private var thayBook = ThayBookStore.shared
    @State private var memoryOpen = false
    @State private var bookOpen = false
    @State private var widgetHelp = UserDefaults.standard.string(forKey: "qa_profile") == "widget"
    @State private var yearInfo = UserDefaults.standard.string(forKey: "qa_profile") == "year"
    @ObservedObject private var family = FamilyStore.shared
    @ObservedObject private var pm = Premium.shared
    @ObservedObject private var store = Store.shared
    @State private var plusOffer: PaywallOffer? = UserDefaults.standard.string(forKey: "qa_paywall") == "general" ? .general : nil
    @State private var restoreNote: String?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let by = profile.birthYear {
                        ProfileCard(year: by, onEdit: { editing = true }, onFact: { fact = $0 })
                        let ly = Self.lunarNow()
                        YearCardView(y: PersonalYear.shared.selfCheck(birthYear: Int32(by), gender: Int32(profile.genderCode), family: family.members, lunarYear: ly)) { yearInfo = true }
                        if let h = PersonalYear.shared.household(birthYear: Int32(by), gender: Int32(profile.genderCode), family: family.members, lunarYear: ly) {
                            HouseholdLineView(text: h, lunarYear: Int(ly)) { path.append("tuvinam:\(ly)") }
                        }
                    }
                    else { guestCard }
                    FamilyCard { addingMember = true }
                    group("Của bạn") {
                        let mine = events.events.count
                        row("bell", "Sự kiện của bạn", sub: mine > 0 ? "Giỗ, sinh nhật, ngày riêng · nhắc trước" : "Chưa có sự kiện · thêm giỗ, sinh nhật",
                            value: mine > 0 ? String(mine) : nil, ink: LAColor.lunar) {
                            NotificationCenter.default.post(name: .openTab, object: 1)
                        }
                        let tvy = TuViNamUi.shared.defaultYear(today: AppZone.todayJd())
                        let g = Int32(profile.genderCode)
                        link("sparkles", MemberUi.shared.tuViNamTitle(lunarYear: tvy),
                             sub: MemberUi.shared.tuViNamSub(year: profile.birthYear.map { KotlinInt(int: Int32($0)) }, gender: g, lunarYear: tvy), route: "tuvinam:\(tvy)", ink: LAColor.lunar)
                        link("circle.grid.3x3", "Lá số tử vi", sub: LSStore.shared.list.isEmpty ? "Lập lá số từ ngày giờ sinh" : "Lá số đã lập · xem lại, luận giải", route: "laso", ink: LAColor.lunar)
                        link("house", "Hướng hợp tuổi", sub: profile.birthYear == nil ? "Nhập năm sinh để xem hướng hợp tuổi" : MemberUi.shared.huongSub(gender: g), route: "huong")
                        link("safari", "La bàn hợp tuổi",
                             sub: profile.birthYear.map { MemberUi.shared.compassSub(year: Int32($0), gender: g) } ?? "Nhập năm sinh để xem hướng hợp tuổi",
                             route: profile.birthYear.map { "laban:" + MemberUi.shared.compassStart(year: Int32($0), gender: g, name: "Bạn") } ?? "laban:auto")
                        link("arrow.left.arrow.right", "Đổi ngày âm dương", sub: "Ngày giỗ, sinh nhật âm các năm tới", route: "convert")
                        link("book.closed", "Văn khấn", sub: "Bài khấn đã ghim, thông tin người khấn", route: "vk", ink: LAColor.lunar)
                    }
                    group("Lịch trên màn hình chính") {
                        row("rectangle.on.rectangle", "Thêm tờ lịch ra màn hình chính", sub: "Ngày âm, ngày tốt, giỗ sắp tới; cả màn hình khóa") { widgetHelp = true }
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
                                Text(AppZone.vnTime ? "Báo hôm trước, theo giờ Việt Nam" : "Báo hôm trước, theo giờ trên máy").font(LAType.label).foregroundColor(LAColor.ink3)
                            }
                            Spacer()
                            DatePicker("", selection: Binding(get: { reminders.atDate }, set: { reminders.setAt($0) }), displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                        .padding(.vertical, 8).frame(minHeight: 52)
                        if AppZone.abroad || vnTime {
                            menuRow("globe.asia.australia", "Múi giờ", value: vnTime ? "Việt Nam" : "Ở đây") {
                                Button { setVnTime(false) } label: { check("Giờ ở đây", !vnTime) }
                                Button { setVnTime(true) } label: { check("Giờ Việt Nam", vnTime) }
                            }
                            Text(vnTime ? "Ngày hôm nay, giờ hoàng đạo, giờ nhắc theo giờ Việt Nam; giờ nhắc có thể báo vào ban đêm ở đây."
                                 : "Ngày âm, giỗ, rằm, Tết luôn theo lịch Việt Nam; hôm nay, giờ hoàng đạo, giờ nhắc theo đồng hồ ở đây. Chọn giờ Việt Nam nếu chỉ đi xa ít ngày.")
                                .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true).padding(.bottom, 8)
                        }
                    }
                    group("Thầy Lão Đại") {
                        Toggle(isOn: $showThay) {
                            HStack(spacing: 12) {
                                icon("bubble.left.and.text.bubble.right")
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Nút Thầy ở màn tra cứu").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                    Text("Chi tiết ngày, Xem ngày tốt, Tử vi…").font(LAType.label).foregroundColor(LAColor.ink3)
                                }
                            }
                        }
                        .tint(LAColor.accFill).padding(.vertical, 8).frame(minHeight: 52)
                        Divider().overlay(LAColor.line2)
                        row("bookmark", "Thầy ghi nhớ",
                            sub: !thayMemory.on ? "Đang tắt · Thầy chỉ biết hồ sơ và ngày đang xem"
                                : thayMemory.notes.isEmpty ? "Gia đình, sự kiện, điều bạn kể · lưu trên máy" : "Đang nhớ \(thayMemory.notes.count) điều · xem, xóa",
                            value: thayMemory.on ? nil : "Tắt") { memoryOpen = true }
                        Divider().overlay(LAColor.line2)
                        row("doc.text", "Sổ lời Thầy",
                            sub: thayBook.entries.isEmpty ? "Lời Thầy đã lưu · xem lại không cần mạng" : "\(thayBook.entries.count) lời đã lưu · theo người, theo việc") { bookOpen = true }
                    }
                    group("Dữ liệu") {
                        NavigationLink(value: "data") {
                            rowLabel("externaldrive", "Sao lưu & chuyển máy", sub: "Mang hồ sơ, gia đình, sự kiện, lời Thầy sang máy mới, iPhone hay Android")
                        }
                        .buttonStyle(.plain)
                    }
                    // Lịch Âm Plus đứng cuối phần miễn phí (sau Dữ liệu), không chen giữa các mục cài đặt (PlusSection Android).
                    group("Lịch Âm Plus") {
                        let alive = pm.plus != nil && pm.plusAlive
                        row("sparkles", alive ? pm.plus!.label : "Xem các gói", sub: plusStatusText(pm)) { if !alive { plusOffer = .general } }
                        if let o = ownedLine {
                            Divider().overlay(LAColor.line2)
                            rowLabel("checkmark", "Đã mua", sub: o, chevron: false)
                        }
                        Divider().overlay(LAColor.line2)
                        row("arrow.clockwise", store.restoring ? "Đang kiểm tra…" : "Lấy lại gói đã mua", sub: "Khi cài lại app hoặc đổi máy, cùng Apple ID") {
                            Task { await store.restore(); restoreNote = store.message; store.message = nil }
                        }
                        if pm.plus?.forever == false && alive {
                            Divider().overlay(LAColor.line2)
                            row("pin", "Quản lý gói", sub: "Gia hạn, hủy gói trong App Store") { openManageSubscriptions() }
                        }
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
                else if r.hasPrefix("tuvinam:") { TuViNamView(year: Int(r.dropFirst(8))) }
                else if r == "laso" { LaSoView() }
                else if r == "huong" { HuongView(roomCode: "nha") }
                else if r.hasPrefix("laban:") { CompassView(start: String(r.dropFirst(6))) }
                else if r == "house-days" { PickDaysView(purpose: Purpose.companion.ofCode(code: "DONG_THO")) }
            }
        }
        .sheet(isPresented: $editing) { EditProfileSheet() }
        .sheet(isPresented: $privacy) { PrivacySheet() }
        .paywall($plusOffer)
        .alert("Lịch Âm Plus", isPresented: Binding(get: { restoreNote != nil }, set: { if !$0 { restoreNote = nil } })) {
            Button("Đã hiểu", role: .cancel) {}
        } message: { Text(restoreNote ?? "") }
        .sheet(isPresented: $addingMember) { MemberSheet(initial: nil) }
        .sheet(isPresented: $memoryOpen) { ThayMemorySheet().presentationDetents([.medium, .large]) }
        .sheet(isPresented: $bookOpen) { ThayBookView() }
        .sheet(isPresented: $widgetHelp) { WidgetHelpSheet() }
        .sheet(isPresented: $yearInfo) {
            if let by = profile.birthYear {
                YearInfoSheet(birthYear: by, gender: profile.genderCode, family: family.members, lunarYear: Self.lunarNow()) {
                    yearInfo = false
                    path.append("house-days")
                }
            }
        }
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

    /// Đổi múi giờ: hẹn lại mọi nhắc theo giờ mới.
    private func setVnTime(_ v: Bool) {
        guard v != vnTime else { return }
        vnTime = v
        EventStore.shared.sync()
        HolidayReminderStore.shared.sync()
        TetBookStore.shared.sync()
        if GQStore.shared.remind { GQStore.shared.syncReminders() }
        NotificationCenter.default.post(name: .zoneChanged, object: nil)
    }

    /// Năm âm lịch hiện tại (thẻ năm xét năm đang sống, không theo năm mặc định của Tử vi năm).
    static func lunarNow() -> Int32 { LunarCalendar.shared.jdToLunar(dayNumber: AppZone.todayJd(), timeZone: 7.0).year }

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

    /// Món lẻ đã mua / đã giữ: "2 lá số · Chọn ngày 1 việc · Đặt tên cho con · còn 1 lượt mở lá số".
    private var ownedLine: String? {
        var parts: [String] = []
        let laso = pm.items.filter { $0.hasPrefix("laso:") }.count
        let pick = pm.items.filter { $0.hasPrefix("pick.") }.count
        if laso > 0 { parts.append("\(laso) lá số") }
        if pick > 0 { parts.append("Chọn ngày \(pick) việc") }
        if pm.owns(PItem.datten) { parts.append("Đặt tên cho con") }
        if pm.credit(StoreID.laso) > 0 { parts.append("còn \(pm.credit(StoreID.laso)) lượt mở lá số") }
        if pm.credit(StoreID.pick) > 0 { parts.append("còn \(pm.credit(StoreID.pick)) lượt chọn ngày") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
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
    /// Đổi Múi giờ ở Cá nhân: Trang chủ tính lại "hôm nay".
    static let zoneChanged = Notification.Name("lichAm.zoneChanged")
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
    @State private var askDiscard = false
    private var dirty: Bool {
        let p = ProfileStore.shared
        return name != p.name || gender != p.genderCode || year != (p.birthYear.map(String.init) ?? "")
    }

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
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { if dirty { askDiscard = true } else { dismiss() } } }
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
            .confirmationDialog("Bỏ thay đổi?", isPresented: $askDiscard, titleVisibility: .visible) {
                Button("Bỏ", role: .destructive) { dismiss() }
                Button("Tiếp tục sửa", role: .cancel) {}
            } message: { Text("Những gì bạn vừa nhập sẽ không được lưu.") }
        }
        .interactiveDismissDisabled(dirty)
        .onAppear { if year.isEmpty { yearFocus = true } }
    }
}

// MARK: - Quyền riêng tư

struct PrivacySheet: View {
    @Environment(\.dismiss) private var dismiss
    private let paras: [(String, String)] = [
        ("Lưu trên máy bạn", "Hồ sơ, sự kiện, văn khấn đã ghim và thông tin điền trong bài đều nằm trên iPhone này. Lịch Âm không có tài khoản, không thu thập danh bạ, vị trí."),
        ("Số liệu dùng app", "Bản iPhone hiện chưa gửi số liệu dùng app hay báo lỗi đi đâu. Khi có, mục này sẽ ghi rõ gửi gì."),
        ("Sao lưu iCloud", "Nếu iPhone bật Sao lưu iCloud, dữ liệu Lịch Âm được sao lưu cùng máy vào iCloud của bạn, do Apple mã hóa."),
        ("Thông báo", "Nhắc ngày lễ, ngày giỗ được đặt ngay trên máy, không qua máy chủ."),
        ("Mua trong app", "Thanh toán do Apple xử lý qua App Store. Lịch Âm chỉ nhận giao dịch đã mua, không thấy thẻ hay cách trả tiền của bạn."),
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

// MARK: - Lịch trên màn hình chính (WidgetSection Android)

/// iPhone không cho app tự đặt tiện ích: hướng dẫn ba bước cho màn hình chính và màn hình khóa, kèm cỡ tiện ích.
private struct WidgetHelpSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showMine = SharedStore.showMine
    private let home = [
        "Về màn hình chính, chạm và giữ vào một chỗ trống đến khi các biểu tượng rung.",
        "Chạm Sửa ở góc trên bên trái, chọn Thêm tiện ích.",
        "Tìm Lịch Âm trong danh sách, vuốt ngang chọn Tờ lịch, Hôm nay, Tuần hay Tháng rồi chạm Thêm tiện ích.",
    ]
    private let lock = [
        "Chạm và giữ màn hình khóa, chọn Tùy chỉnh rồi Màn hình khóa.",
        "Chạm ô tiện ích dưới đồng hồ (hay dòng chữ trên đồng hồ).",
        "Chọn Lịch Âm: ô tròn, ô chữ nhật hay một dòng ngày âm.",
    ]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Có bốn tiện ích: Tờ lịch (ô nhỏ: ngày dương, ngày âm, mức ngày), Hôm nay (ô vừa: thêm giờ tốt, giỗ, sinh nhật sắp tới), Tuần (ô vừa: bảy ngày từ hôm qua) và Tháng (ô lớn). Tiện ích tự đổi sang ngày mới lúc nửa đêm.")
                        .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    Toggle(isOn: $showMine) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Hiện giỗ, sinh nhật trên widget").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(showMine ? "Người khác nhìn màn hình cũng thấy" : "Widget chỉ hiện ngày lễ chung").font(LAType.label).foregroundColor(LAColor.ink3)
                        }
                    }
                    .tint(LAColor.accFill)
                    .padding(16).background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.paper))
                    .onChange(of: showMine) { on in
                        SharedStore.defaults?.set(on, forKey: SharedStore.showMineKey)
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                    steps("Màn hình chính", home)
                    steps("Màn hình khóa", lock)
                    Text("Chạm Tờ lịch để mở Lịch Âm ở ngày hôm nay; chạm một ngày trên Tuần, Tháng để xem chi tiết ngày đó; chạm giỗ, sinh nhật trên Hôm nay để mở thẳng sự kiện.").font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .padding(20)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Lịch trên màn hình chính").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { dismiss() } } }
        }
    }

    private func steps(_ title: String, _ list: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            ForEach(Array(list.enumerated()), id: \.offset) { i, t in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                        .frame(width: 28, height: 28).background(Circle().fill(LAColor.accContainer))
                    Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.paper))
    }
}

// MARK: - Thẻ năm (YearCard Android)

/// Thẻ năm: tuổi mụ, Kim Lâu / Hoang Ốc / Tam Tai / Thái Tuế mỗi thứ một dòng có chấm màu, lời khuyên ngắn, chạm xem chi tiết.
/// Lời dịu: điều cần lưu ý chấm vàng đất (không báo động), thuận chấm xanh, trẻ nhỏ chấm xám.
private struct YearCardView: View {
    let y: PersonalYear.Check
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var dts

    private static let heed = LAColor.dyn(0xA86A1E, 0xD9A55A)

    private func dot(_ tone: Int32) -> Color { tone == 1 ? Self.heed : tone == 2 ? LAColor.hac : LAColor.scoreGood }

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 6) {
                Text(PersonalYear.shared.eyebrow(y: y)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                ForEach(Array(PersonalYear.shared.rows(y: y).enumerated()), id: \.offset) { _, r in
                    let value = HStack(spacing: 10) {
                        Circle().fill(dot(r.tone)).frame(width: 10, height: 10)
                        (Text(r.verdict).bold() + Text(r.note.map { " · \($0)" } ?? "").foregroundColor(LAColor.ink3))
                            .font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    if dts.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 2) { Text(r.label).font(LAType.label).foregroundColor(LAColor.ink2); value }
                    } else {
                        HStack(spacing: 10) {
                            Text(r.label).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(1).frame(width: 84, alignment: .leading)
                            value
                        }
                        .frame(minHeight: 28)
                    }
                }
                Text(PersonalYear.shared.cardAdvice(y: y)).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 2) {
                    Text("Xem chi tiết năm").font(LAType.secondaryStrong)
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(LAColor.acc)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.gold.opacity(0.10)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(LAColor.gold.opacity(0.5), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// Khối "Cả nhà đứng tên làm nhà": ai đứng tên được, ai chưa nên, năm sớm nhất; lối sang Tử vi năm đúng năm đang xét.
private struct HouseholdLineView: View {
    let text: String
    let lunarYear: Int
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Cả nhà đứng tên làm nhà").font(LAType.labelStrong).foregroundColor(LAColor.ink2).accessibilityAddTraits(.isHeader)
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            Button(action: onOpen) {
                HStack {
                    Text("Xem kỹ từng người ở Tử vi năm \(String(lunarYear))").font(LAType.secondaryStrong)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(LAColor.acc).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.paper2))
    }
}

/// Hộp chi tiết năm: Kim Lâu, Hoang Ốc, Tam Tai, Thái Tuế, rồi các ý Cưới hỏi, Làm nhà, Tuổi mượn, Năm sớm nhất; nút xem ngày làm nhà.
private struct YearInfoSheet: View {
    let birthYear: Int
    let gender: Int
    let family: [FamilyMember]
    let lunarYear: Int32
    let onHouseDays: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let py = PersonalYear.shared
        let y = py.selfCheck(birthYear: Int32(birthYear), gender: Int32(gender), family: family, lunarYear: lunarYear)
        let lead: String? = py.household(birthYear: Int32(birthYear), gender: Int32(gender), family: family, lunarYear: lunarYear) != nil ? "Riêng bạn" : nil
        let home = py.detailFor(birthYear: Int32(birthYear), gender: Int32(gender), family: family, lunarYear: lunarYear)
        let items = py.infoItems(y: y, lead: lead, home: home)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    para("Kim Lâu", py.kimLauPara(y: y))
                    if !py.hoangOcPara(y: y).isEmpty { para("Hoang Ốc", py.hoangOcPara(y: y)) }
                    para("Tam Tai", py.tamTaiPara(y: y))
                    para("Thái Tuế", py.thaiTuePara(y: y, items: items))
                    if items.isEmpty {
                        Text(py.advicePara(y: y, lead: lead)).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    } else {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, it in para(it.title, it.body, strong: true) }
                    }
                    if !y.child {
                        Button(action: onHouseDays) {
                            Text(py.action(y: y)).font(LAType.secondaryStrong).foregroundColor(.white)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(Capsule().fill(LAColor.accFill))
                        }
                        .buttonStyle(.plain).padding(.top, 4)
                    }
                }
                .padding(20)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle(py.title(y: y)).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    private func para(_ title: String, _ body: String, strong: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            Text(body).font(LAType.secondary).foregroundColor(strong ? LAColor.ink : LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
    }
}
