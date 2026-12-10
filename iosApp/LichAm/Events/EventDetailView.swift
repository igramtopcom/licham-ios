import SwiftUI
import LichAmCore

/// Chi tiết một sự kiện của bạn (EventDetailScreen Android): ngày lần tới đếm ngược, thông tin, lời nhắc; với giỗ có "Báo họ hàng"
/// (tin soạn sẵn qua bảng chia sẻ) và "Sắm lễ" đánh dấu riêng từng lần giỗ. Sửa, xóa ở cuối trang.
struct EventDetailView: View {
    let id: String
    @ObservedObject private var store = EventStore.shared
    @ObservedObject private var holidays = HolidayReminderStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var confirmDelete = false
    @State private var done: Set<Int> = []
    @State private var prayer: VkOpen?

    private var today: Int32 { AppZone.todayJd() }

    /// Chi giờ ban ngày xếp trước (DAY_FIRST Android): Tỵ Ngọ Mùi Thìn Thân Mão Dậu Tuất Dần Hợi Tý Sửu.
    private static let dayFirst = ["Tỵ", "Ngọ", "Mùi", "Thìn", "Thân", "Mão", "Dậu", "Tuất", "Dần", "Hợi", "Tý", "Sửu"]

    /// Ngày giỗ, sinh nhật, kỷ niệm, cúng lễ là ngày cố định: chỉ giờ tốt trong ngày (chấm "không tốt" chỉ làm người xem lo).
    /// Việc khác: ngày đó có tốt không.
    @ViewBuilder private func dayCard(_ e: UserEvent, _ n: Int32) -> some View {
        let sh = HomeSheets.shared.of(jd: n, todayJd: n + 1, hour: 12)
        let s = LunarCalendar.shared.jdToDate(jd: n)
        let l = LunarCalendar.shared.jdToLunar(dayNumber: n, timeZone: 7.0)
        let lunarText = "\(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "") âm"
        let fixed = e.type == .gio || e.type == .sinhNhat || e.type == .kyNiem || e.type == .cungLe
        VStack(alignment: .leading, spacing: 8) {
            if fixed {
                SectionTitle(text: e.type == .gio || e.type == .cungLe ? "Giờ tốt để cúng" : "Giờ tốt trong ngày")
                Text("Giờ hoàng đạo ngày \(s.day)/\(s.month) (\(lunarText)), giờ ban ngày xếp trước:")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(sh.hours.sorted { (Self.dayFirst.firstIndex(of: $0.name) ?? 99) < (Self.dayFirst.firstIndex(of: $1.name) ?? 99) }, id: \.name) { h in
                        HStack(spacing: 4) {
                            Text(h.name).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                            Text(h.range).font(LAType.secondary).foregroundColor(LAColor.ink2)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(LAColor.paper2))
                    }
                }
                Text("Giờ cúng tùy nếp nhà. Giờ hoàng đạo chỉ để tham khảo.").font(LAType.label).foregroundColor(LAColor.ink3)
            } else {
                SectionTitle(text: "Ngày \(s.day)/\(s.month) (\(l.day)/\(l.month) âm) có tốt không?")
                HStack(spacing: 12) {
                    GradeRing(segments: Int(sh.gradeSegments), level: sh.gradeLevel, size: 44)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("ĐÁNH GIÁ NGÀY").font(LAType.caps).kerning(0.6).foregroundColor(LAColor.ink3)
                        Text(sh.gradeTitle).font(LAType.scoreLabel).foregroundColor(LAColor.ink)
                    }
                }
                Text(sh.reason).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
    }

    var body: some View {
        Group {
            if let e = store.event(id: id) { content(e) } else {
                Text("Sự kiện này không còn nữa.").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(20)
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle("Chi tiết sự kiện")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LAColor.bg, for: .navigationBar)
        .sheet(item: $prayer) { r in PrayerSheet(id: r.id, jd: r.jd, tab: 0, eventId: r.eventId) }
        .onAppear {
            // CI chụp màn: qa_prayer mở bài khấn giỗ của sự kiện ("gio", "fill" mở bảng điền, "pray" mở chế độ khấn).
            if UserDefaults.standard.string(forKey: "qa_prayer") != nil, let e = store.event(id: id), e.type == .gio,
               let n = e.nextJd(fromJd: today)?.int32Value {
                prayer = VkOpen(id: VanKhanCatalog.shared.gioPrayerId(e: e, jd: n), jd: n, eventId: e.id)
            }
        }
    }

    @ViewBuilder private func content(_ e: UserEvent) -> some View {
        let next = e.nextJd(fromJd: today)?.int32Value
        let ink = EventLook.ink(e.type)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // Thẻ đầu: loại, tên, đếm ngược
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        TypeBadge(type: e.type, size: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kindLine(e)).font(LAType.labelStrong).foregroundColor(ink)
                            Text(e.title).font(e.title.count > 20 ? LAType.title : LAType.greeting).foregroundColor(LAColor.ink)
                                .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                        }
                        Spacer(minLength: 0)
                    }
                    if let n = next {
                        Hairline()
                        HStack(spacing: 14) {
                            CountTile(days: Int(n - today), ink: ink)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Lần tới").font(LAType.label).foregroundColor(LAColor.ink3)
                                Text(EventText.shared.solarLabel(jd: n)).font(LAType.emphasis).foregroundColor(LAColor.ink)
                                Text(lunarLine(n, e)).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
                .card()

                if e.type == .gio, let n = next { gioCards(e, n) }

                // Thông tin
                VStack(alignment: .leading, spacing: 10) {
                    Text("Thông tin").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    infoRow("calendar", e.lunar ? "Ngày âm" : "Ngày diễn ra", e.dateLabel() + (EventText.shared.repeatOf(e: e) == .yearly ? (e.lunar ? ", hằng năm theo âm lịch" : ", hằng năm theo dương lịch") : ""))
                    if let t = e.timeAt {
                        Hairline()
                        infoRow("clock", "Giờ diễn ra", UserEventsKt.minutesLabel(m: t.int32Value))
                    }
                    if !e.note.isEmpty {
                        Hairline()
                        infoRow("note.text", "Ghi chú", e.note)
                    }
                }
                .card()

                // Lời nhắc
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Lời nhắc").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Toggle("Nhắc", isOn: Binding(get: { !e.reminders.isEmpty }, set: { _ in store.toggleReminder(id: e.id) }))
                            .labelsHidden().tint(LAColor.accFill)
                    }
                    Text(remindLine(e, next)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    if !e.reminders.isEmpty && !holidays.authorized {
                        HStack {
                            Text("Thông báo đang tắt nên chưa nhắc được.").font(LAType.label).foregroundColor(LAColor.ink2)
                            Spacer()
                            Button("Bật thông báo") {
                                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                            }
                            .font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44)
                        }
                    }
                }
                .card()

                if let n = next { dayCard(e, n) }

                if let n = next {
                    NavigationLink(value: EventRoute.day(n)) {
                        HStack {
                            Image(systemName: "calendar.badge.clock").foregroundColor(LAColor.acc)
                            Text("Xem chi tiết ngày").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink3)
                        }
                        .frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .card()
                }

                HStack(spacing: 10) {
                    Button { editing = true } label: {
                        Label("Sửa sự kiện", systemImage: "pencil").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Capsule().stroke(LAColor.accLine, lineWidth: 1))
                    }
                    Button { confirmDelete = true } label: {
                        Label("Xóa sự kiện", systemImage: "trash").font(LAType.secondaryStrong).foregroundColor(LAColor.red)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Capsule().stroke(LAColor.red.opacity(0.4), lineWidth: 1))
                    }
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 28)
        }
        .sheet(isPresented: $editing) {
            EventEditSheet(initial: e, preset: nil, presetJd: nil) { store.save($0) }
        }
        .confirmationDialog("Xóa “\(e.title)”?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Xóa sự kiện", role: .destructive) { store.delete(id: e.id); dismiss() }
            Button("Giữ lại", role: .cancel) {}
        } message: { Text("Sự kiện này và các lời nhắc kèm theo sẽ bị xóa khỏi máy, không lấy lại được.") }
        .onAppear { if let n = next { loadPrep(e, n) } }
    }

    // MARK: - Giỗ

    @ViewBuilder private func gioCards(_ e: UserEvent, _ n: Int32) -> some View {
        let invite = e.gioInvite(jd: n)
        Button { prayer = VkOpen(id: VanKhanCatalog.shared.gioPrayerId(e: e, jd: n), jd: n, eventId: e.id) } label: {
            HStack(spacing: 12) {
                Image(systemName: "book.closed").font(.system(size: 20, weight: .semibold)).foregroundColor(LAColor.lunar)
                    .frame(width: 44, height: 44).background(Circle().fill(LAColor.gold.opacity(0.16)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Văn khấn ngày giỗ").font(LAType.emphasis).foregroundColor(LAColor.ink)
                    Text("Tự điền người được giỗ, ngày mất").font(LAType.label).foregroundColor(LAColor.ink2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card()

        VStack(alignment: .leading, spacing: 10) {
            Text("Báo họ hàng").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("“\(invite)”").font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.paper2))
            ShareLink(item: invite) {
                Label("Báo họ hàng, người thân", systemImage: "square.and.arrow.up").font(LAType.secondaryStrong).foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Capsule().fill(LeInk.button))
            }
            .simultaneousGesture(TapGesture().onEnded {
                let i = Int(UserEventsKt.GIO_PREP_BAO_HO_HANG)
                if i >= 0 && !done.contains(i) { done.insert(i); savePrep(e, n) }
            })
            Text("Bạn chọn nơi gửi và sửa được trước khi gửi.").font(LAType.label).foregroundColor(LAColor.ink3)
        }
        .card()

        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Sắm lễ").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(done.count)/\(UserEventsKt.GIO_PREP.count)").font(LAType.labelStrong).foregroundColor(LAColor.lunar)
            }
            Text("Gợi ý chung, lễ vật tùy nếp nhà. Đánh dấu riêng cho lần giỗ này.").font(LAType.label).foregroundColor(LAColor.ink3)
                .padding(.bottom, 4)
            ForEach(Array(UserEventsKt.GIO_PREP.enumerated()), id: \.offset) { i, t in
                let on = done.contains(i)
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    if on { done.remove(i) } else { done.insert(i) }
                    savePrep(e, n)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 22))
                            .foregroundColor(on ? LAColor.lunar : LAColor.control)
                        Text(t).font(LAType.secondary).foregroundColor(on ? LAColor.ink3 : LAColor.ink).strikethrough(on, color: LAColor.ink3)
                        Spacer()
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .card()
    }

    private func loadPrep(_ e: UserEvent, _ n: Int32) {
        let raw = UserDefaults.standard.array(forKey: UserEventsKt.gioPrepKey(id: e.id, jd: n)) as? [Int] ?? []
        done = Set(raw)
    }

    private func savePrep(_ e: UserEvent, _ n: Int32) {
        UserDefaults.standard.set(done.sorted(), forKey: UserEventsKt.gioPrepKey(id: e.id, jd: n))
    }

    // MARK: - Chữ

    private func kindLine(_ e: UserEvent) -> String {
        let rp: String
        switch EventText.shared.repeatOf(e: e) {
        case .yearly: rp = "hằng năm"
        case .monthly: rp = "hằng tháng"
        default: rp = "một lần"
        }
        return "\(e.type.label) · \(rp)"
    }

    private func lunarLine(_ jd: Int32, _ e: UserEvent) -> String {
        let l = EventText.shared.lunarOf(jd: jd)
        let base = "\(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "") âm lịch"
        if let a = e.anniversary(jd: jd) { return "\(base) · \(a)" }
        return base
    }

    private func remindLine(_ e: UserEvent, _ next: Int32?) -> String {
        guard !e.reminders.isEmpty else { return "Chưa đặt nhắc" }
        var s = "\(EventText.shared.remindersLabel(e: e)) · \(UserEventsKt.minutesLabel(m: e.remindAt))"
        if let n = next {
            let first = EventText.shared.reminderList(e: e).map { n - $0.int32Value }.filter { $0 >= today }.min()
            if let f = first {
                let st = LunarCalendar.shared.jdToDate(jd: f)
                s += " · nhắc lần tới: \(EventRowView.wd[Int(HomeTextKt.weekdayIndex(jd: f))]), \(st.day)/\(st.month)"
            }
        }
        return s
    }

    private func infoRow(_ icon: String, _ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.ink3).frame(width: 24).padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(LAType.label).foregroundColor(LAColor.ink3)
                Text(value).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
