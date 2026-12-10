import SwiftUI
import LichAmCore

/// Thêm / sửa sự kiện (EventEditSheet Android): loại, tên, lịch âm hay dương, ngày (năm nếu nhớ), lặp lại, các mốc nhắc, giờ nhắc,
/// chiều hôm trước (giỗ), giờ diễn ra và ghi chú. Chọn loại thì điền sẵn lịch, kiểu lặp, mốc nhắc như Android.
struct EventEditSheet: View {
    let initial: UserEvent?
    let preset: EventType?
    let presetJd: Int32?
    let onSave: (UserEvent) -> Void
    /// Điền sẵn tên, ghi chú (lưu một ngày từ Xem ngày tốt: "Đám cưới", giờ tốt, hướng tốt).
    var presetTitle: String? = nil
    var presetNote: String? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var type: EventType = .gio
    @State private var title = ""
    @State private var lunar = true
    @State private var day = 1
    @State private var month = 1
    @State private var year = 0
    @State private var leap = false
    @State private var rep: Repeat_ = .yearly
    @State private var reminders: Set<Int> = [1, 7]
    @State private var remindAt = Date()
    @State private var eve = false
    @State private var weekend = false
    @State private var vnDay = false
    @State private var hasTime = false
    @State private var timeAt = Date()
    @State private var note = ""
    @State private var more = false
    @State private var confirmDiscard = false
    @State private var loaded = false
    @FocusState private var titleFocus: Bool

    private var today: Int32 { AppZone.todayJd() }
    private var nowYear: Int { Int(LunarCalendar.shared.jdToDate(jd: today).year) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    section("Loại") { typeGrid }
                    section("Tên sự kiện") {
                        TextField(type.placeholder, text: $title)
                            .font(LAType.body).foregroundColor(LAColor.ink)
                            .padding(.horizontal, 14).frame(minHeight: 50)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(LAColor.line, lineWidth: 1))
                            .focused($titleFocus)
                            .submitLabel(.done)
                    }
                    section(dateTitle) { dateBlock }
                    section("Lặp lại") {
                        Picker("Lặp lại", selection: $rep) {
                            Text("Hằng năm").tag(Repeat_.yearly)
                            if lunar { Text("Hằng tháng").tag(Repeat_.monthly) }
                            Text("Không lặp lại").tag(Repeat_.once)
                        }
                        .pickerStyle(.segmented)
                    }
                    section("Lời nhắc") { reminderBlock }
                    if more || hasTime || !note.isEmpty {
                        section("Giờ diễn ra") {
                            Toggle(isOn: $hasTime) { Text(hasTime ? "Có giờ cụ thể" : "Cả ngày").font(LAType.secondary).foregroundColor(LAColor.ink) }
                                .tint(LAColor.accFill)
                            if hasTime {
                                DatePicker("Giờ", selection: $timeAt, displayedComponents: .hourAndMinute)
                                    .datePickerStyle(.wheel).labelsHidden().frame(maxWidth: .infinity)
                                    .environment(\.locale, Locale(identifier: "vi_VN"))
                            }
                        }
                        section("Ghi chú") {
                            TextField("Ví dụ: mời cả nhà về sớm, chuẩn bị mâm cơm…", text: $note, axis: .vertical)
                                .lineLimit(2...6)
                                .font(LAType.secondary).foregroundColor(LAColor.ink)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(LAColor.line, lineWidth: 1))
                        }
                    } else {
                        Button { withAnimation { more = true } } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus.circle")
                                Text("Thêm ghi chú, giờ diễn ra").font(LAType.secondaryStrong)
                            }
                            .foregroundColor(LAColor.acc).frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                    if let msg = invalid {
                        Text(msg).font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                    Button(action: save) {
                        Text(initial == nil ? "Lưu sự kiện" : "Lưu thay đổi").font(LAType.bodyStrong).foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Capsule().fill(invalid == nil ? LAColor.accFill : LAColor.control))
                    }
                    .buttonStyle(.plain)
                    .disabled(invalid != nil)
                }
                .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle(initial == nil ? "Thêm sự kiện" : "Sửa sự kiện")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { if dirty { confirmDiscard = true } else { dismiss() } }
                }
            }
            .confirmationDialog("Bỏ sự kiện đang nhập?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Bỏ", role: .destructive) { dismiss() }
                Button("Tiếp tục nhập", role: .cancel) {}
            } message: { Text("Những gì bạn vừa nhập sẽ không được lưu.") }
        }
        .interactiveDismissDisabled(dirty)
        .onAppear(perform: load)
    }

    // MARK: - Phần

    private func section<C: View>(_ t: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(t).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            c()
        }
    }

    private var typeGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(EventText.shared.TYPES, id: \.code) { t in
                let on = t == type
                Button { pick(t) } label: {
                    VStack(spacing: 6) {
                        TypeBadge(type: t, size: 40, selected: on)
                        Text(t.label).font(on ? LAType.labelStrong : LAType.label).foregroundColor(LAColor.ink)
                    }
                    .frame(maxWidth: .infinity, minHeight: 84)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(on ? EventLook.ink(t).opacity(0.1) : LAColor.paper))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(on ? EventLook.ink(t) : LAColor.line, lineWidth: on ? 1.5 : 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private var dateTitle: String {
        switch type.code {
        case "gio": return "Ngày giỗ"
        case "sn": return "Ngày sinh"
        case "kn": return "Ngày kỷ niệm"
        default: return "Ngày"
        }
    }

    private var yearTitle: String {
        if rep == .once { return "Năm" }
        switch type.code {
        case "gio": return "Năm mất (nếu nhớ)"
        case "sn": return "Năm sinh (nếu nhớ)"
        default: return "Năm bắt đầu (nếu nhớ)"
        }
    }

    @ViewBuilder private var dateBlock: some View {
        Picker("Lịch", selection: $lunar) {
            Text("Âm lịch").tag(true)
            Text("Dương lịch").tag(false)
        }
        .pickerStyle(.segmented)
        .onChange(of: lunar) { l in
            if !l && rep == .monthly { rep = .yearly }
            if !l { leap = false }
            day = min(day, l ? 30 : 31)
        }
        HStack(spacing: 0) {
            Picker("Ngày", selection: $day) {
                ForEach(1...(lunar ? 30 : 31), id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.wheel).frame(maxWidth: .infinity)
            if rep != .monthly {
                Picker("Tháng", selection: $month) {
                    ForEach(1...12, id: \.self) { m in Text(lunar ? "tháng \(HomeTextKt.lunarMonthName(m: Int32(m)))" : "tháng \(m)").tag(m) }
                }
                .pickerStyle(.wheel).frame(maxWidth: .infinity)
                Picker(yearTitle, selection: $year) {
                    if rep != .once { Text("Không nhớ").tag(0) }
                    ForEach((1900...(nowYear + 5)).reversed(), id: \.self) { y in Text(String(y)).tag(y) }
                }
                .pickerStyle(.wheel).frame(maxWidth: .infinity)
            }
        }
        .frame(height: 150)
        .clipped()
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper))
        if rep != .monthly {
            Text(yearTitle + (type.code == "gio" || type.code == "sn" || type.code == "kn" ? ": để tính số năm. Không nhớ thì để \"Không nhớ\"." : ""))
                .font(LAType.label).foregroundColor(LAColor.ink3)
        }
        if lunar && year > 0 && Int(EventText.shared.leapMonth(y: Int32(year))) == month && rep != .monthly {
            Toggle(isOn: $leap) { Text("Tháng \(month) nhuận").font(LAType.secondary).foregroundColor(LAColor.ink) }.tint(LAColor.accFill)
            if leap && type.code == "gio" {
                Text("Mất vào tháng nhuận: giỗ hằng năm làm vào tháng \(month) thường.").font(LAType.label).foregroundColor(LAColor.ink3)
            }
        }
        if let n = draft.nextJd(fromJd: today) {
            Text("Lần tới: \(EventText.shared.solarLabel(jd: n.int32Value))\(lunar ? "" : " · \(lunarText(n.int32Value))")")
                .font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
        }
    }

    @ViewBuilder private var reminderBlock: some View {
        Text("Có thể chọn nhiều mốc.").font(LAType.label).foregroundColor(LAColor.ink3)
        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
            ForEach(EventText.shared.OFFSETS.map { Int($0.int32Value) }, id: \.self) { d in
                let on = reminders.contains(d)
                Button {
                    if on { reminders.remove(d) } else { reminders.insert(d) }
                } label: {
                    HStack(spacing: 4) {
                        if on { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)) }
                        Text(EventText.shared.offsetChoice(d: Int32(d))).font(on ? LAType.labelStrong : LAType.label)
                    }
                    .foregroundColor(on ? LAColor.acc : LAColor.ink2)
                    .padding(.horizontal, 12).frame(minHeight: 40)
                    .background(Capsule().fill(on ? LAColor.accContainer : LAColor.paper))
                    .overlay(Capsule().stroke(on ? LAColor.accLine : LAColor.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        if type.code == "gio" {
            Toggle(isOn: $eve) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Chiều hôm trước").font(LAType.secondary).foregroundColor(LAColor.ink)
                    Text("Nhắc 3 giờ chiều hôm trước để cúng tiên thường, tùy nếp nhà.").font(LAType.label).foregroundColor(LAColor.ink3)
                }
            }
            .tint(LAColor.accFill)
            .disabled(reminders.isEmpty)
            if AppZone.abroad || weekend {
                Toggle(isOn: $weekend) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Cuối tuần trước ngày giỗ").font(LAType.secondary).foregroundColor(LAColor.ink)
                        Text("Nhiều nhà ở xa làm giỗ vào thứ Bảy trước ngày giỗ, vì lệ xưa giỗ làm trước chứ không làm sau. Tùy nếp nhà. App nhắc vào tối thứ Năm cho kịp sửa soạn.")
                            .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(LAColor.accFill)
                .disabled(reminders.isEmpty)
            }
            let vnAt = EventStore.vnStart(jd: AppZone.todayJd() + 1)
            if vnAt != nil || vnDay {
                Toggle(isOn: $vnDay) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Khi Việt Nam sang ngày giỗ").font(LAType.secondary).foregroundColor(LAColor.ink)
                        Text(vnAt.map { "Nhắc lúc \(Self.clock($0)) hôm trước, giờ ở đây (nửa đêm ở Việt Nam)." } ?? "Chỉ nhắc khi giờ ở đây chậm hơn Việt Nam.")
                            .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(LAColor.accFill)
                .disabled(reminders.isEmpty)
            }
        }
        if !reminders.isEmpty {
            HStack {
                Text("Giờ nhắc").font(LAType.secondary).foregroundColor(LAColor.ink)
                Spacer()
                DatePicker("Giờ nhắc", selection: $remindAt, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "vi_VN"))
            }
        }
    }

    // MARK: - Dữ liệu

    private func minutes(_ d: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 7) * 60 + (c.minute ?? 0)
    }

    private func date(_ m: Int) -> Date {
        Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
    }

    private func lunarText(_ jd: Int32) -> String {
        let l = EventText.shared.lunarOf(jd: jd)
        return "\(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "") âm"
    }

    private var draft: UserEvent {
        let e = EventText.shared.makeEvent(
            id: initial?.id ?? "e\(Int(Date().timeIntervalSince1970 * 1000))", type: type, title: title.isEmpty ? type.label : title,
            lunar: lunar, year: Int32(rep == .once && year == 0 ? nowYear : year), month: Int32(month), day: Int32(day), leap: leap,
            rep: rep.kotlin, reminders: ki(reminders.sorted()), remindAt: Int32(minutes(remindAt)),
            timeAt: Int32(hasTime ? minutes(timeAt) : -1), note: note, eve: eve)
        return EventText.shared.withVnDay(e: EventText.shared.withWeekend(e: e, on: weekend && !reminders.isEmpty), on: vnDay && !reminders.isEmpty)
    }

    private static func clock(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return String(format: "%d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    /// Giữ phần keepExtras không chép (năm kết thúc) mà vẫn lấy hai lựa chọn giỗ ở xa đang chọn trên bảng.
    private func withChoices(_ e: UserEvent) -> UserEvent {
        EventText.shared.withVnDay(e: EventText.shared.withWeekend(e: e, on: draft.weekend), on: draft.vnDay)
    }

    private var invalid: String? {
        if title.trimmingCharacters(in: .whitespaces).isEmpty { return "Nhập tên sự kiện để lưu." }
        return nil
    }

    private var dirty: Bool {
        guard loaded else { return false }
        if let i = initial { return !withChoices(EventText.shared.keepExtras(e: draft, from: i)).isEqual(i) }
        return !title.isEmpty || !note.isEmpty
    }

    private func pick(_ t: EventType) {
        type = t
        lunar = t.lunar
        rep = Repeat_(EventText.shared.repeatOfType(t: t))
        reminders = Set(t.reminders.map { Int($0.int32Value) })
        if t.code != "gio" { eve = false; weekend = false; vnDay = false }
    }

    private func load() {
        guard !loaded else { return }
        if let e = initial {
            type = e.type; title = e.title; lunar = e.lunar; day = Int(e.day); month = Int(e.month); year = Int(e.year); leap = e.leap
            rep = Repeat_(EventText.shared.repeatOf(e: e))
            reminders = Set(EventText.shared.reminderList(e: e).map { Int($0.int32Value) })
            remindAt = date(Int(e.remindAt)); eve = e.eve; weekend = e.weekend; vnDay = e.vnDay
            if let t = e.timeAt { hasTime = true; timeAt = date(Int(t.int32Value)) }
            note = e.note
        } else {
            pick(preset ?? .gio)
            remindAt = date(7 * 60)
            let jd = presetJd ?? today
            let s = LunarCalendar.shared.jdToDate(jd: jd)
            let l = EventText.shared.lunarOf(jd: jd)
            if lunar { day = Int(l.day); month = Int(l.month); leap = l.isLeap } else { day = Int(s.day); month = Int(s.month) }
            // Mở từ Đổi ngày: giữ năm của ngày đã chọn (năm mất, năm sinh); mở thường thì để trống năm.
            year = presetJd == nil ? 0 : Int(lunar ? l.year : s.year)
            if let t = presetTitle { title = t }
            if let n = presetNote { note = n }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { titleFocus = true }
        }
        loaded = true
    }

    private func save() {
        guard invalid == nil else { return }
        onSave(withChoices(EventText.shared.keepExtras(e: draft, from: initial)))
        dismiss()
    }
}

/// Kiểu lặp phía Swift (tên `Repeat` của lõi trùng từ khóa `repeat` khi làm nhãn tham số).
enum Repeat_: Hashable {
    case yearly, monthly, once

    init(_ r: Repeat) {
        switch r.code {
        case "month": self = .monthly
        case "once": self = .once
        default: self = .yearly
        }
    }

    var kotlin: Repeat {
        switch self {
        case .yearly: return Repeat.companion.of(code: "year")
        case .monthly: return Repeat.companion.of(code: "month")
        case .once: return Repeat.companion.of(code: "once")
        }
    }
}
