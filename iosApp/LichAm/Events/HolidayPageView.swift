import SwiftUI
import LichAmCore

/// Trang một ngày lễ, Tết (HolidayPage Android): dấu dịp, tên, lời dẫn, đếm ngày, lời riêng tháng (Rằm, Mùng 1), chuông nhắc,
/// văn khấn của ngày, bài viết các mục, lời chúc (chạm để gửi), xem ngày trên lịch.
struct HolidayPageView: View {
    let jd: Int32
    let name: String
    @ObservedObject private var reminders = HolidayReminderStore.shared
    @State private var reading: PrayerOpen?

    private var today: Int32 { AppZone.todayJd() }

    var body: some View {
        Group {
            if let p = HolidayPageData.shared.of(jd: jd, name: name) { content(p) } else {
                Text("Chưa có bài viết cho ngày này.").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle("Ngày lễ, Tết")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LAColor.bg, for: .navigationBar)
        .sheet(item: $reading) { r in PrayerSheet(id: r.id, jd: jd, tab: r.tab) }
    }

    @ViewBuilder private func content(_ p: HolidayPageInfo) -> some View {
        let ink = p.lunar ? LAColor.lunar : LAColor.acc
        let days = Int(jd - today)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        if p.tetMark != nil {
                            PeachSprig().frame(width: 44, height: 44)
                                .frame(width: 60, height: 60)
                                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.son.opacity(0.1)))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(LAColor.son.opacity(0.5), lineWidth: 1))
                        } else {
                            Image(systemName: p.symbol).font(.system(size: 24, weight: .semibold)).foregroundColor(ink)
                                .frame(width: 60, height: 60)
                                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(ink.opacity(0.12)))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.kicker).font(LAType.labelStrong).foregroundColor(ink)
                            Text(p.title).font(p.title.count > 18 ? LAType.title : LAType.greeting).foregroundColor(LAColor.ink)
                                .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                        }
                    }
                    Text(p.lead).font(LAType.secondary).foregroundColor(LAColor.ink2).lineSpacing(LAType.spacing(15))
                        .fixedSize(horizontal: false, vertical: true)
                    Hairline()
                    dateRow(days: days, lunar: p.lunar, ink: ink)
                    if !p.monthLine.isEmpty {
                        HStack(alignment: .top, spacing: 10) {
                            RoundedRectangle(cornerRadius: 2).fill(LAColor.gold).frame(width: 3).frame(minHeight: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.monthLabel).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                                Text(p.monthLine).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(LAType.spacing(15))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    if days >= 1 && p.tetMark == nil {
                        Hairline()
                        remindRow(p)
                    }
                }
                .card()

                if let pr = DayDetailText.shared.prayers(jd: jd) {
                    DetailPrayerCard(p: pr) { reading = PrayerOpen(id: $0, tab: 0) }
                }

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(p.sections.enumerated()), id: \.offset) { i, s in
                        if i > 0 { Hairline() }
                        Text(s.heading).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        ForEach(Array(s.paragraphs.enumerated()), id: \.offset) { _, t in
                            Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(LAType.spacing(16))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        // Đoạn nói về xông đất (Giao thừa, Tết): đọc xong là làm được ngay, không phải tự đi tìm.
                        if s.paragraphs.contains(where: { $0.localizedCaseInsensitiveContains("xông đất") }) {
                            VStack(spacing: 0) {
                                toolRow("SoTet", "Sổ Tết", "Việc Tết theo phong tục, từ 23 tháng Chạp đến Rằm tháng Giêng") { SoTetView() }
                                Hairline()
                                toolRow("XongDat", "Chọn tuổi xông đất", "Tìm tuổi hợp gia chủ để nhờ người trước Tết") { XongDatView() }
                            }
                        }
                    }
                }
                .card()

                if !p.greetings.isEmpty { greetings(p, ink: ink) }

                VStack(spacing: 4) {
                    NavigationLink(value: EventRoute.day(jd)) {
                        Text("Xem ngày này trên lịch").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.plain)
                    Text("Phong tục mỗi vùng, mỗi nhà một khác. Bài viết để bạn tham khảo.")
                        .font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 28)
        }
    }

    private func toolRow<D: View>(_ icon: String, _ title: String, _ sub: String, @ViewBuilder dest: @escaping () -> D) -> some View {
        NavigationLink { dest() } label: {
            HStack(spacing: 12) {
                AppIcon(icon: .flat(icon), tone: .thoCung, box: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink3)
            }
            .padding(.vertical, 8).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func dateRow(days: Int, lunar: Bool, ink: Color) -> some View {
        let l = EventText.shared.lunarOf(jd: jd)
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            if days > 1 {
                Text("\(days)").font(LAType.dayNumber(28)).foregroundColor(ink)
                Text("ngày nữa").font(LAType.bodyStrong).foregroundColor(ink)
            } else {
                Text(days == 1 ? "Ngày mai" : (days == 0 ? "Hôm nay" : EventText.shared.countdown(days: Int32(days)).capitalizedFirst))
                    .font(LAType.title).foregroundColor(ink)
            }
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 1) {
                Text(EventText.shared.solarLabel(jd: jd)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text("\(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "") âm lịch").font(LAType.label).foregroundColor(LAColor.ink3)
            }
            .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    private func remindRow(_ p: HolidayPageInfo) -> some View {
        let on = reminders.isOn(key: p.remindKey, title: p.remindTitle, byDefault: p.remindByDefault)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Image(systemName: on ? "bell.fill" : "bell").font(.system(size: 18, weight: .semibold))
                    .foregroundColor(on ? LAColor.acc : LAColor.control).frame(width: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(UserEventsKt.holidayRemindTitle(on: on, canNotify: reminders.authorized)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text("Trước 1 ngày, lúc \(UserEventsKt.minutesLabel(m: Int32(reminders.at)))").font(LAType.label).foregroundColor(LAColor.ink3)
                }
                Spacer()
                Toggle("Nhắc", isOn: Binding(get: { on }, set: { _ in
                    reminders.toggle(key: p.remindKey, title: p.remindTitle, byDefault: p.remindByDefault)
                }))
                .labelsHidden().tint(LAColor.accFill)
            }
            if on && !reminders.authorized {
                HStack {
                    Text("Thông báo đang tắt").font(LAType.label).foregroundColor(LAColor.ink2)
                    Spacer()
                    Button("Bật thông báo") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    .font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44)
                }
            }
        }
    }

    private func greetings(_ p: HolidayPageInfo, ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(p.greetingLabel).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Chạm để gửi, giữ lâu để sao chép").font(LAType.label).foregroundColor(LAColor.ink3)
            let list = p.greetings
            ForEach(Array(list.enumerated()), id: \.offset) { i, g in
                if i == 0 || list[i - 1].to != g.to {
                    Text("Gửi \(g.to.lowercased())").font(LAType.labelStrong).foregroundColor(ink).padding(.top, 8)
                }
                ShareLink(item: g.text) {
                    HStack(alignment: .top, spacing: 8) {
                        Text("“").font(.custom("PlayfairDisplay-Bold", size: 28)).foregroundColor(ink.opacity(0.6))
                        Text(g.text).font(LAType.secondary).foregroundColor(LAColor.ink).multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.paper2))
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button { UIPasteboard.general.string = g.text } label: { Label("Sao chép", systemImage: "doc.on.doc") }
                }
            }
        }
        .card()
    }
}
