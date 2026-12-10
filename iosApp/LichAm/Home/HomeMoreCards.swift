import SwiftUI
import UserNotifications
import LichAmCore

// MARK: - Nhắc ngày lễ

/// Nhắc ngày lễ (ReminderPrefs Android): lưu khóa tự bật / tự tắt, công tắc Rằm, Mùng 1 cả loạt, giờ nhắc (mặc định 7:00 sáng
/// hôm trước). Mỗi lần đổi, hẹn lại toàn bộ thông báo ngày lễ trong 60 ngày tới.
final class HolidayReminderStore: ObservableObject {
    static let shared = HolidayReminderStore()
    private let d = UserDefaults.standard
    @Published private(set) var on: [String]
    @Published private(set) var off: [String]
    @Published private(set) var authorized = true
    var ram: Bool { d.object(forKey: "rem.ram") as? Bool ?? true }
    var mungMot: Bool { d.object(forKey: "rem.m1") as? Bool ?? true }
    var at: Int32 { Int32(d.object(forKey: "rem.at") as? Int ?? 7 * 60) }

    var atDate: Date {
        Calendar.current.date(bySettingHour: Int(at) / 60, minute: Int(at) % 60, second: 0, of: Date()) ?? Date()
    }

    /// Công tắc cả loạt Rằm, Mùng 1 và giờ nhắc (Cá nhân, Cài đặt): đổi xong hẹn lại thông báo.
    func setRam(_ v: Bool) { d.set(v, forKey: "rem.ram"); changed(v) }
    func setMungMot(_ v: Bool) { d.set(v, forKey: "rem.m1"); changed(v) }
    func setAt(_ date: Date) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        d.set((c.hour ?? 7) * 60 + (c.minute ?? 0), forKey: "rem.at")
        changed(false)
    }

    private func changed(_ turnedOn: Bool) {
        objectWillChange.send()
        if turnedOn { askPermission() } else { sync() }
    }

    private init() {
        on = d.stringArray(forKey: "rem.on") ?? []
        off = d.stringArray(forKey: "rem.off") ?? []
        refreshAuth()
    }

    func isOn(_ row: UpcomingRow) -> Bool {
        HolidayReminders.shared.isOnOf(on: on, off: off, ram: ram, mungMot: mungMot, row: row)
    }

    func isOn(key: String, title: String, byDefault: Bool) -> Bool {
        HolidayReminders.shared.isOnKey(on: on, off: off, ram: ram, mungMot: mungMot, key: key, title: title, byDefault: byDefault)
    }

    /// Bật / tắt chuông một ngày lễ; trả về trạng thái mới.
    @discardableResult
    func toggle(_ row: UpcomingRow) -> Bool { toggle(key: row.key, title: row.title, byDefault: row.remindByDefault) }

    /// Bật / tắt chuông theo khóa "jd:tên" (tab Sự kiện); trả về trạng thái mới.
    @discardableResult
    func toggle(key: String, title: String, byDefault: Bool) -> Bool {
        let was = isOn(key: key, title: title, byDefault: byDefault)
        if was { on.removeAll { $0 == key }; if !off.contains(key) { off.append(key) } }
        else { off.removeAll { $0 == key }; if !on.contains(key) { on.append(key) } }
        d.set(on, forKey: "rem.on"); d.set(off, forKey: "rem.off")
        if !was { askPermission() } else { sync() }
        return !was
    }

    func refreshAuth() {
        UNUserNotificationCenter.current().getNotificationSettings { s in
            DispatchQueue.main.async { self.authorized = s.authorizationStatus != .denied }
        }
    }

    private func askPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            DispatchQueue.main.async { self.authorized = ok; self.sync() }
        }
    }

    /// Hẹn lại các thông báo ngày lễ ("sys:…"): bỏ hết lịch cũ rồi đặt theo kế hoạch của core.
    func sync() {
        let c = UNUserNotificationCenter.current()
        let plans = HolidayReminders.shared.planOf(todayJd: AppZone.todayJd(), on: on, off: off, ram: ram, mungMot: mungMot, at: at)
        c.getPendingNotificationRequests { pending in
            c.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("sys:") })
            let now = Date()
            for p in plans {
                let s = LunarCalendar.shared.jdToDate(jd: p.notifyJd)
                var dc = DateComponents()
                dc.year = Int(s.year); dc.month = Int(s.month); dc.day = Int(s.day)
                dc.hour = Int(p.minutes) / 60; dc.minute = Int(p.minutes) % 60
                guard let when = Calendar.current.date(from: dc), when > now else { continue }
                let content = UNMutableNotificationContent()
                content.title = p.title
                content.body = p.text
                content.sound = .default
                c.add(UNNotificationRequest(identifier: p.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: false)))
            }
        }
    }
}

// MARK: - Sắp tới

/// Thẻ "Sắp tới" (EventsCard Android): ngày lễ gần, ô ngày, số ngày còn lại, chuông nhắc; Tết có dấu hoa đào thay chuông.
struct UpcomingCardView: View {
    let rows: [UpcomingRow]
    var fromToday = false
    @ObservedObject private var store = HolidayReminderStore.shared
    @Environment(\.dynamicTypeSize) private var dts
    @State private var toast: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle(text: fromToday ? "Sắp tới (tính từ hôm nay)" : "Sắp tới").padding(.bottom, 8)
            ForEach(Array(rows.enumerated()), id: \.offset) { i, e in
                if i > 0 { Rectangle().fill(LAColor.line2).frame(height: 1) }
                row(e)
            }
            if let t = toast {
                Text(t).font(LAType.label).foregroundColor(LAColor.ink2).padding(.top, 8)
                    .transition(.opacity)
            }
        }
        .card()
    }

    @ViewBuilder
    private func row(_ e: UpcomingRow) -> some View {
        let days = e.daysLeft == 0 ? "hôm nay" : e.daysLeft == 1 ? "ngày mai" : "còn \(e.daysLeft) ngày"
        let dateCell = VStack(spacing: 0) {
            Text("\(e.day)").font(LAType.title).foregroundColor(e.isTet ? LAColor.son : LAColor.ink)
            Text("thg \(e.month)").font(LAType.label).foregroundColor(e.isTet ? LAColor.son : LAColor.ink3).lineLimit(1).fixedSize()
        }
        .padding(6)
        .frame(minWidth: 56)
        .background(RoundedRectangle(cornerRadius: 8).fill(e.isTet ? LAColor.paper : LAColor.paper2))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(e.isTet ? LAColor.son : .clear, lineWidth: 1))
        let texts = VStack(alignment: .leading, spacing: 1) {
            Text(e.title).font(LAType.emphasis).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            if e.isTet {
                Text(e.subtitle).font(LAType.secondary).foregroundColor(LAColor.ink2)
                Text(days.prefix(1).uppercased() + days.dropFirst()).font(LAType.secondaryStrong).foregroundColor(LAColor.son)
            } else {
                ViewThatFits(in: .horizontal) {
                    Text("\(e.subtitle)  ·  \(days)").font(LAType.secondary).foregroundColor(LAColor.ink2).lineLimit(1)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(e.subtitle).font(LAType.secondary).foregroundColor(LAColor.ink2)
                        Text(days.prefix(1).uppercased() + days.dropFirst()).font(LAType.secondary).foregroundColor(LAColor.ink2)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Group {
            if dts >= .accessibility1 {
                VStack(alignment: .leading, spacing: 8) { dateCell; HStack(spacing: 12) { texts; bell(e) } }
            } else {
                HStack(spacing: 12) { dateCell; texts; bell(e) }
            }
        }
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private func bell(_ e: UpcomingRow) -> some View {
        if e.tetMark != nil {
            PeachSprig().frame(width: 40, height: 40).accessibilityLabel("Tết")
        } else {
            let on = store.isOn(e)
            Button {
                let now = store.toggle(e)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation { toast = now ? "Sẽ nhắc \(e.title) lúc 7:00 sáng hôm trước" : "Đã tắt nhắc \(e.title)" }
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) { withAnimation { toast = nil } }
            } label: {
                Image(systemName: on ? "bell.fill" : "bell")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundColor(on ? LAColor.acc : LAColor.ink2)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(on ? LAColor.accContainer : LAColor.paper2))
                    .frame(width: 48, height: 48)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Nhắc \(e.title)")
            .accessibilityValue(on ? "Đang nhắc" : "Chưa nhắc")
        }
    }
}

/// Cành đào nhỏ thay chuông ở dòng Tết.
struct PeachSprig: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            var branch = Path()
            branch.move(to: CGPoint(x: w * 0.15, y: w * 0.85))
            branch.addQuadCurve(to: CGPoint(x: w * 0.85, y: w * 0.2), control: CGPoint(x: w * 0.35, y: w * 0.3))
            ctx.stroke(branch, with: .color(Color(hex: 0x6B4A2E)), lineWidth: 2)
            for (x, y, r) in [(0.42, 0.42, 0.13), (0.7, 0.27, 0.11), (0.25, 0.66, 0.1)] {
                let c = CGPoint(x: w * x, y: w * y)
                for k in 0..<5 {
                    let a = Double(k) / 5 * 2 * .pi
                    let p = CGPoint(x: c.x + cos(a) * w * r * 0.6, y: c.y + sin(a) * w * r * 0.6)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - w * r * 0.5, y: p.y - w * r * 0.5, width: w * r, height: w * r)), with: .color(Color(hex: 0xF2A7B5)))
                }
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 2, y: c.y - 2, width: 4, height: 4)), with: .color(Color(hex: 0xC9962C)))
            }
        }
    }
}

// MARK: - Ngày tốt 2 tuần tới

/// Thẻ "Ngày tốt 2 tuần tới" (ChartCard Android): cột điểm 14 ngày cuộn ngang, chú thích màu, 3 ngày gợi ý.
struct ChartCardView: View {
    let chart: ChartView
    let onDay: (Int32) -> Void
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let top = CGFloat(max(1, chart.days.map { Int($0.score) }.max() ?? 1))
        let anyMark = chart.days.contains { $0.isBest || $0.marked }
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Ngày tốt 2 tuần tới", trailing: chart.personal ? "Theo tuổi" : "Đánh giá chung")
            GeometryReader { geo in
                let colW = max(44, (geo.size.width + 32 - 20) / 7.5)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(Array(chart.days.enumerated()), id: \.offset) { _, d in
                            Button { onDay(d.jd) } label: { column(d, colW: colW, top: top, anyMark: anyMark) }
                                .buttonStyle(.plain)
                                .accessibilityLabel(label(d))
                        }
                    }
                    .padding(.horizontal, 10)
                }
                .padding(.horizontal, -16)
            }
            .frame(height: anyMark ? 182 : 162)
            FlowLayout(hSpacing: 16, vSpacing: 6, center: false) {
                legend(LAColor.scoreGood, "Tốt, Rất tốt")
                legend(LAColor.scoreAverage, "Bình thường")
                legend(LAColor.scoreBad, "Cân nhắc, Nên tránh")
                if chart.days.contains(where: { $0.marked }) {
                    HStack(spacing: 6) {
                        Text("!").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                        Text("Có ngày kỵ, lưu ý").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                }
            }
            Text("Vuốt ngang để xem đủ 14 ngày.").font(LAType.label).foregroundColor(LAColor.ink3)
            Rectangle().fill(LAColor.line2).frame(height: 1)
            let n = chart.top3.count
            let what = !chart.personal ? "ngày tốt nhất" : chart.strict ? "ngày hợp tuổi nhất" : "ngày tốt cho bạn"
            Text(n >= 2 ? "\(n) \(what)" : what.prefix(1).uppercased() + what.dropFirst()).font(LAType.secondary).foregroundColor(LAColor.ink2)
            if chart.top3.isEmpty {
                Text(chart.personal ? "Hai tuần tới chưa có ngày Tốt không vướng gì với tuổi bạn."
                     : "Hai tuần tới chưa có ngày Tốt không vướng ngày kỵ.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2)
            } else if dts >= .xxxLarge {
                VStack(spacing: 8) { ForEach(Array(chart.top3.enumerated()), id: \.offset) { _, d in tile(d) } }
            } else {
                HStack(alignment: .top, spacing: 8) { ForEach(Array(chart.top3.enumerated()), id: \.offset) { _, d in tile(d) } }
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
    }

    private func label(_ d: ChartDay) -> String {
        var s = "\(d.isToday ? "Hôm nay" : d.top) \(d.date), \(d.grade.label)"
        if let n = d.note { s += ", có lưu ý \(n)" }
        if d.isBest { s += chart.personal ? ", hợp tuổi nhất" : ", tốt nhất" }
        return s
    }

    private func column(_ d: ChartDay, colW: CGFloat, top: CGFloat, anyMark: Bool) -> some View {
        let h = 104 * min(1, max(0.12, CGFloat(d.score) / top))
        return VStack(spacing: 4) {
            if anyMark {
                ZStack {
                    if d.isBest { Circle().fill(LAColor.acc).frame(width: 7, height: 7) }
                    else if d.marked { Text("!").font(LAType.labelStrong).foregroundColor(LAColor.ink2) }
                }
                .frame(height: 18)
            }
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 6).fill(LAColor.bar)
                Rectangle().fill(LAColor.grade(Int32(d.grade.ordinal))).frame(height: 10)
            }
            .frame(width: 24, height: h)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(d.isToday ? LAColor.acc : .clear, lineWidth: 2))
            Text(d.top).font(d.isToday ? LAType.labelStrong : LAType.label)
                .foregroundColor(d.isToday ? LAColor.acc : d.isSunday ? LAColor.red : LAColor.ink3).lineLimit(1).fixedSize()
            Text(d.date).font(d.isToday ? LAType.labelStrong : LAType.labelStrong.weight(.medium))
                .foregroundColor(d.isToday ? LAColor.acc : LAColor.ink).lineLimit(1).fixedSize()
        }
        .padding(.vertical, 6)
        .frame(width: colW)
        .contentShape(Rectangle())
    }

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 6) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 3).fill(LAColor.bar)
                Rectangle().fill(c).frame(height: 5)
            }
            .frame(width: 14, height: 14).clipShape(RoundedRectangle(cornerRadius: 3))
            Text(t).font(LAType.label).foregroundColor(LAColor.ink2)
        }
    }

    private func tile(_ d: ChartDay) -> some View {
        Button { onDay(d.jd) } label: {
            VStack(spacing: 2) {
                HStack(spacing: 5) {
                    if d.isBest { Circle().fill(LAColor.acc).frame(width: 6, height: 6) }
                    Text(d.weekdayDate).font(LAType.bodyStrong).foregroundColor(LAColor.ink).lineLimit(1).minimumScaleFactor(0.85)
                }
                Text(d.lunar).font(LAType.label).foregroundColor(LAColor.ink3).lineLimit(1)
                HStack(spacing: 4) {
                    Circle().fill(LAColor.grade(Int32(d.grade.ordinal))).frame(width: 8, height: 8)
                    Text(d.grade.label).font(LAType.labelStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center)
                }
                if let n = d.tileNote { Text(n).font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center) }
            }
            .padding(.horizontal, 4).padding(.vertical, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(d.isBest ? LAColor.acc.opacity(0.7) : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityValue(d.isBest ? (chart.personal ? "Hợp tuổi nhất" : "Tốt nhất") : "")
    }
}

/// Thẻ Tử vi năm ở Trang chủ dịp tháng Chạp và nửa đầu tháng Giêng (Android TuViYearHomeCard): một dòng theo tuổi, nút mở Tử vi năm.
struct HomeTuViYearCard: View {
    let lunarYear: Int32
    let onOpen: () -> Void
    @ObservedObject private var profile = ProfileStore.shared

    var body: some View {
        let line: String = {
            if let by = profile.birthYear, let f = profile.female {
                let r = YearlyTuVi.shared.of(birthYear: Int32(by), lunarYear: lunarYear, female: f)
                return "Tuổi \(r.birth.label): \(YearlyText.shared.headline(r: r))."
            }
            return "Sao chiếu mệnh, hạn năm, tháng đẹp và việc lớn trong năm theo tuổi của bạn và người thân."
        }()
        VStack(alignment: .leading, spacing: 10) {
            Text("Tử vi năm \(CanChiCalculator.shared.year(lunarYear: lunarYear).label) \(String(lunarYear))")
                .font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(line).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            Button(action: onOpen) {
                Text("Xem tử vi năm").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Capsule().fill(LAColor.accContainer))
            }
            .buttonStyle(.plain)
        }
        .card()
    }
}
