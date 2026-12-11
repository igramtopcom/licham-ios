import SwiftUI
import AVFoundation
import CoreMotion
import UserNotifications
import LichAmCore

// MARK: - Lưu trữ

/// Một quẻ đã xin: ngày (jd), cách (0 rút quẻ, 1 gieo xu), điều hỏi, số quẻ, tổng 6 lần gieo dạng chữ số (rút quẻ để trống).
struct GQEntry: Equatable, Identifiable {
    let jd: Int32, method: Int, topic: Int, hex: Int, sums: String
    var id: String { encode() }
    func encode() -> String { "\(jd),\(method),\(topic),\(hex),\(sums)" }
    static func decode(_ s: String) -> GQEntry? {
        let p = s.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        guard p.count >= 4, let jd = Int32(p[0]), let m = Int(p[1]), let t = Int(p[2]), let h = Int(p[3]) else { return nil }
        return GQEntry(jd: jd, method: m, topic: t, hex: h, sums: p.count > 4 ? p[4] : "")
    }
}

/// Quẻ trong ngày (mỗi cách một quẻ), sổ quẻ 30 lần gần nhất, ngày đã xin (tưới cây), quẻ đã gặp, nhắc mỗi ngày (QueStore Android).
final class GQStore {
    static let shared = GQStore()
    private let d = UserDefaults.standard

    func today(_ method: Int, _ jd: Int32) -> GQEntry? {
        d.string(forKey: "gq.today\(method)").flatMap(GQEntry.decode).flatMap { $0.jd == jd ? $0 : nil }
    }
    private func qKey(_ jd: Int32, _ m: Int) -> String { "gq.q\(jd)_\(m)" }
    func question(_ e: GQEntry) -> String { d.string(forKey: qKey(e.jd, e.method)) ?? "" }

    func save(_ e: GQEntry, question: String) {
        let hist = Array(([e.encode()] + history().map { $0.encode() }).prefix(30))
        d.set(e.encode(), forKey: "gq.today\(e.method)")
        d.set(hist.joined(separator: ";"), forKey: "gq.hist")
        d.set(Array(days().union([e.jd])).sorted().suffix(800).map(String.init).joined(separator: ","), forKey: "gq.days")
        d.set(Array(met().union([e.hex])).sorted().map(String.init).joined(separator: ","), forKey: "gq.met")
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { d.removeObject(forKey: qKey(e.jd, e.method)) } else { d.set(q, forKey: qKey(e.jd, e.method)) }
        let keep = Set(hist.compactMap(GQEntry.decode).map { qKey($0.jd, $0.method) })
        for k in d.dictionaryRepresentation().keys where k.hasPrefix("gq.q") && k.contains("_") && !keep.contains(k) { d.removeObject(forKey: k) }
        if remind { syncReminders() }
    }

    func history() -> [GQEntry] { (d.string(forKey: "gq.hist") ?? "").split(separator: ";").compactMap { GQEntry.decode(String($0)) } }
    func days() -> Set<Int32> {
        if let s = d.string(forKey: "gq.days") { return Set(s.split(separator: ",").compactMap { Int32($0) }) }
        return Set(history().map(\.jd))
    }
    func met() -> Set<Int> {
        if let s = d.string(forKey: "gq.met") { return Set(s.split(separator: ",").compactMap { Int($0) }) }
        return Set(history().map(\.hex))
    }
    func garden(_ today: Int32) -> PhucLanh.State {
        GieoQueUi.shared.garden(daysCsv: days().map(String.init).joined(separator: ","), today: today)
    }
    /// CI (qa_garden N): coi như đã tưới N ngày liền trước hôm nay, đã gặp vài quẻ.
    func qaPrefill(_ today: Int32, _ n: Int) {
        // Chỉ ghi khi khác: init chạy lại mỗi lần SwiftUI dựng, ghi UserDefaults làm dựng lại, thành vòng lặp treo màn trắng.
        let ds = (0..<n).map { today - Int32(n) + Int32($0) }.map(String.init).joined(separator: ",")
        if d.string(forKey: "gq.days") != ds { d.set(ds, forKey: "gq.days") }
        let met = "1,2,11,12,29,30,63,64"
        if d.string(forKey: "gq.met") != met { d.set(met, forKey: "gq.met") }
    }

    var topic: Int { get { d.integer(forKey: "gq.topic") } set { d.set(newValue, forKey: "gq.topic") } }
    var method: Int { get { d.integer(forKey: "gq.method") } set { d.set(newValue, forKey: "gq.method") } }
    var remind: Bool { get { d.bool(forKey: "gq.remind") } set { d.set(newValue, forKey: "gq.remind") } }
    /// Đã hỏi "Nhận lời nhắc đầu ngày?" ở thẻ Trang chủ (không hỏi lại).
    var remindPrompted: Bool { get { d.bool(forKey: "gq.remindPrompted") } set { d.set(newValue, forKey: "gq.remindPrompted") } }
    /// Mở từ thẻ Quẻ hôm nay đã xin: trang Gieo quẻ mở thẳng lời quẻ hôm nay.
    var openToday = false
    var remindAt: Int { get { d.object(forKey: "gq.remindAt") as? Int ?? 7 * 60 } set { d.set(newValue, forKey: "gq.remindAt") } }

    /// Nhắc xin quẻ 14 ngày tới ("gq:…"), bỏ hôm nay nếu đã xin.
    func syncReminders() {
        let c = UNUserNotificationCenter.current()
        let today = AppZone.todayJd()
        let on = remind, at = remindAt
        let asked = self.today(0, today) != nil || self.today(1, today) != nil
        c.getPendingNotificationRequests { pending in
            c.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("gq:") })
            guard on else { return }
            let now = Date()
            for k in 0..<14 {
                let jd = today + Int32(k)
                if k == 0 && asked { continue }
                let s = LunarCalendar.shared.jdToDate(jd: jd)
                var dc = DateComponents()
                dc.year = Int(s.year); dc.month = Int(s.month); dc.day = Int(s.day); dc.hour = at / 60; dc.minute = at % 60
                dc.timeZone = AppZone.zone
                guard let when = AppZone.calendar.date(from: dc), when > now else { continue }
                let content = UNMutableNotificationContent()
                content.title = "Quẻ đầu ngày"
                content.body = GieoQueUi.shared.remindText(jd: jd)
                content.sound = .default
                content.userInfo = ["tool": "gieoque"]
                c.add(UNNotificationRequest(identifier: "gq:\(jd)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: false)))
            }
        }
    }
}

/// Bộ sinh số có hạt giống cho CI (qa_gq_seed): quẻ ra cố định.
struct GQRandom: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Lắc máy: gia tốc người dùng quá ~0,7g thì tính một lần lắc (cách nhau ít nhất 1,2 giây).
final class GQShake: ObservableObject {
    private let mm = CMMotionManager()
    private var last = Date.distantPast
    var onShake: (() -> Void)?
    func start() {
        guard mm.isDeviceMotionAvailable, !mm.isDeviceMotionActive else { return }
        mm.deviceMotionUpdateInterval = 1.0 / 30
        mm.startDeviceMotionUpdates(to: .main) { [weak self] m, _ in
            guard let self, let a = m?.userAcceleration else { return }
            let g = (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot()
            if g > 0.7 && Date().timeIntervalSince(self.last) > 1.2 { self.last = Date(); self.onShake?() }
        }
    }
    func stop() { mm.stopDeviceMotionUpdates() }
}

/// Âm thanh lắc, kết quả (cùng tệp với Android). Phiên âm thanh "ambient": máy để im lặng thì không phát, không ngắt nhạc đang nghe.
enum GQSound {
    static var on: Bool {
        get { UserDefaults.standard.object(forKey: "gq.sound") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "gq.sound") }
    }
    private static var players: [String: AVAudioPlayer] = [:]
    static func play(_ name: String) {
        guard on else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        if players[name] == nil, let url = Bundle.main.url(forResource: name, withExtension: "mp3") {
            players[name] = try? AVAudioPlayer(contentsOf: url)
        }
        guard let p = players[name] else { return }
        p.currentTime = 0
        p.play()
    }
}

private func tick() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
private func thud() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
private func hexLines(_ n: Int) -> [Bool] { KinhDich.shared.byNumber(n: Int32(n)).lines.map { $0.boolValue } }

// MARK: - Màn chính

struct GieoQueView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var method: Int
    @State private var topic: Int
    @State private var question = ""
    @State private var history: [GQEntry]
    @State private var garden: PhucLanh.State
    @State private var met: Set<Int>
    @State private var waterKey = 0
    @State private var waterMethod = -1
    @State private var open: GQEntry?
    @State private var openFresh = false
    @State private var study = false
    @State private var sub: String?
    @State private var remind = GQStore.shared.remind
    @State private var soundTick = 0
    @State private var remindTime: Date
    @State private var guide = false
    @State private var rng: GQRandom?

    private let store = GQStore.shared
    private let ui = GieoQueUi.shared
    private static let d = UserDefaults.standard

    init() {
        let s = GQStore.shared, d = Self.d, jd = AppZone.todayJd()
        if d.integer(forKey: "qa_garden") > 0 { s.qaPrefill(jd, d.integer(forKey: "qa_garden")) }
        let m = d.object(forKey: "qa_gq_method") != nil ? d.integer(forKey: "qa_gq_method") : s.method
        _method = State(initialValue: min(1, max(0, m)))
        _topic = State(initialValue: d.object(forKey: "qa_gq_topic") != nil ? d.integer(forKey: "qa_gq_topic") : s.topic)
        _history = State(initialValue: s.history())
        _garden = State(initialValue: s.garden(jd))
        _met = State(initialValue: s.met())
        _sub = State(initialValue: d.string(forKey: "qa_gq_sub"))
        let seed = d.integer(forKey: "qa_gq_seed")
        _rng = State(initialValue: seed > 0 ? GQRandom(state: UInt64(seed)) : nil)
        _remindTime = State(initialValue: Calendar.current.date(bySettingHour: s.remindAt / 60, minute: s.remindAt % 60, second: 0, of: Date()) ?? Date())
        if s.openToday, let e = s.today(0, jd) ?? s.today(1, jd) { _open = State(initialValue: e); s.openToday = false }
        // CI: qa_gq_open "rut:12:2" hoặc "xu:789687:1" (cách, quẻ / tổng gieo, điều hỏi) mở thẳng lời quẻ.
        if let o = d.string(forKey: "qa_gq_open"), !o.isEmpty {
            let p = o.split(separator: ":").map(String.init)
            if p.count >= 2 {
                let t = p.count > 2 ? Int(p[2]) ?? 0 : 0
                let e: GQEntry = p[0] == "xu"
                    ? GQEntry(jd: jd, method: 1, topic: t, hex: Int(GieoQueUi.shared.primaryOf(digits: p[1])), sums: p[1])
                    : GQEntry(jd: jd, method: 0, topic: t, hex: Int(p[1]) ?? 1, sums: "")
                _open = State(initialValue: e)
                _study = State(initialValue: p[0] == "study")
            }
        }
    }

    private var today: Int32 { AppZone.todayJd() }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Color.clear.frame(height: 0).id("top")
                    if let e = open {
                        GQResultView(entry: e, fresh: openFresh, study: study, met: met.contains(e.hex), question: study ? "" : store.question(e))
                    } else if sub == "garden" {
                        subHeader("Cây Phúc Lành", "Nhận lời nhắc đầu ngày là tưới cây một lần.")
                        GQGardenView(garden: garden)
                    } else if sub == "album" {
                        subHeader("Sổ 64 quẻ", "Các quẻ bạn đã gặp. Chạm một quẻ để đọc lời quẻ.")
                        GQAlbumView(met: met, history: history, today: today, questionOf: store.question) { n in
                            openFresh = false; study = true; open = GQEntry(jd: 0, method: 0, topic: 0, hex: n, sums: "")
                        } onEntry: { e in openFresh = false; study = false; open = e }
                    } else {
                        main
                    }
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            }
            .onChange(of: open) { _ in withAnimation { proxy.scrollTo("top", anchor: .top) } }
            .onChange(of: sub) { _ in proxy.scrollTo("top", anchor: .top) } }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, GQ.tone)
        .toolbar(.hidden, for: .navigationBar)
        .innerStackNav(depth: open != nil || sub != nil ? 2 : 1) { if open != nil { open = nil } else if sub != nil { sub = nil } }
        .thayFloat("Gieo quẻ", suggestions: ["Gieo quẻ Kinh Dịch có ý nghĩa gì?", "Nên hỏi quẻ thế nào cho đúng?", "Một ngày gieo mấy quẻ thì được?"],
                   extra: { "Đang ở trang Gieo quẻ Kinh Dịch." })
    }

    private var header: some View {
        HStack(spacing: 4) {
            Button {
                if open != nil { open = nil } else if sub != nil { sub = nil } else { dismiss() }
            } label: {
                Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold)).foregroundColor(LAColor.acc)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel("Quay lại")
            Text("Gieo quẻ").font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1)
                .frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8).frame(minHeight: 60)
    }

    private func subHeader(_ t: String, _ s: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(t).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(s).font(LAType.secondary).foregroundColor(LAColor.ink2)
        }
        .padding(.horizontal, 4)
    }

    private func onSave(_ e: GQEntry) {
        let before = garden.wateredToday
        store.save(e, question: question); question = ""
        history = store.history(); met = store.met(); garden = store.garden(today)
        if !before { waterKey += 1; waterMethod = e.method }
    }

    @ViewBuilder private var main: some View {
        GQGardenRow(garden: garden, waterKey: waterKey) { sub = "garden" }
        methodTabs
        Text(method == 0 ? "Rút quẻ: một lời nhắc chung cho cả ngày." : "Gieo đồng xu: hỏi kỹ một việc, có hào động và quẻ biến.")
            .font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center).frame(maxWidth: .infinity)
        let todayEntry = rng != nil ? nil : store.today(method, today)
        let thick = [1, 15].contains(Int(LunarCalendar.shared.jdToLunar(dayNumber: today, timeZone: 7.0).day))
        let wk = waterMethod == method ? waterKey : 0
        Group {
            if method == 0 {
                GQRutCard(jd: today, topic: $topic, today: todayEntry, rng: $rng, question: $question, garden: garden, waterKey: wk, thick: thick,
                          onSave: onSave, onOpen: { e, f in openFresh = f; study = false; open = e }, onGarden: { sub = "garden" })
            } else {
                GQXuCard(jd: today, topic: $topic, today: todayEntry, rng: $rng, question: $question, garden: garden, waterKey: wk,
                         onSave: onSave, onOpen: { e, f in openFresh = f; study = false; open = e }, onGarden: { sub = "garden" })
            }
        }
        .id(method)
        .onChange(of: topic) { store.topic = $0 }
        Button { sub = "album" } label: {
            HStack(spacing: 12) {
                GQHanTile(text: "易", size: 48, font: 22, soft: true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Sổ 64 quẻ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text("Đã gặp \(met.count)/64 · đọc lời kinh, lịch sử").font(LAType.label).foregroundColor(LAColor.ink2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .padding(.horizontal, 4).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        remindRow
        soundRow
        guideSection
    }

    private var methodTabs: some View {
        HStack(spacing: 4) {
            ForEach(0..<2, id: \.self) { i in
                let on = i == method
                Button { method = i; store.method = i } label: {
                    Text(ui.METHODS[i]).font(LAType.secondaryStrong).foregroundColor(on ? GQ.acc : LAColor.ink2)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 14).fill(on ? (scheme == .dark ? Color.white.opacity(0.07) : LAColor.paper) : .clear)
                            .shadow(color: on && scheme != .dark ? .black.opacity(0.08) : .clear, radius: 1.5, y: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .padding(4).background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper2))
    }

    /// Tiếng lắc ống thẻ, đồng xu (Android SoundRow): máy để im lặng thì không phát.
    private var soundRow: some View {
        Toggle(isOn: Binding(get: { GQSound.on }, set: { GQSound.on = $0; soundTick += 1 })) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Tiếng lắc ống thẻ, đồng xu").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text("Máy để im lặng thì không phát").font(LAType.label).foregroundColor(LAColor.ink2)
            }
        }
        .tint(GQ.fill)
        .id(soundTick)
        .padding(.horizontal, 4).frame(minHeight: 52)
    }

    private var remindRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: Binding(get: { remind }, set: { v in
                remind = v; store.remind = v
                if v { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in DispatchQueue.main.async { store.syncReminders() } } }
                else { store.syncReminders() }
            })) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Nhắc xin quẻ mỗi ngày").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(remind ? "Mỗi sáng một lời nhắc; đã xin quẻ thì không nhắc nữa" : "Tắt").font(LAType.label).foregroundColor(LAColor.ink2)
                }
            }
            .tint(GQ.fill)
            if remind {
                DatePicker("Giờ nhắc", selection: Binding(get: { remindTime }, set: { t in
                    remindTime = t
                    let c = Calendar.current.dateComponents([.hour, .minute], from: t)
                    store.remindAt = (c.hour ?? 7) * 60 + (c.minute ?? 0); store.syncReminders()
                }), displayedComponents: .hourAndMinute)
                .font(LAType.secondary).foregroundColor(LAColor.ink).tint(GQ.acc)
            }
        }
        .padding(.horizontal, 4).frame(minHeight: 52)
    }

    private var guideSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { guide.toggle() } } label: {
                HStack {
                    Text("Cách xin quẻ cho đúng").font(LAType.emphasis).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2)
                        .rotationEffect(.degrees(guide ? 90 : 0))
                }
                .frame(minHeight: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if guide { ForEach(ui.GUIDE, id: \.self) { s in GQBarText(text: s) } }
        }
        .padding(.horizontal, 4)
    }
}

/// Đoạn chữ có vạch mảnh bên trái.
struct GQBarText: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(LAColor.line).frame(width: 3)
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Phần chung của thẻ nghi thức

private struct GQRitualCard<C: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder let content: () -> C
    var body: some View {
        VStack(spacing: 12, content: content)
            .padding(.horizontal, 18).padding(.vertical, 20)
            .frame(maxWidth: .infinity)
            .background(
                ZStack {
                    LAColor.paper
                    GeometryReader { g in
                        RadialGradient(colors: [LAColor.gold.opacity(scheme == .dark ? 0.16 : 0.18), .clear],
                                       center: UnitPoint(x: 0.5, y: 0.32), startRadius: 0, endRadius: g.size.width * 0.75)
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }
}

private struct GQKicker: View {
    let text: String
    var body: some View { Text(text).font(LAType.secondaryMedium).tracking(0.5).foregroundColor(GQ.acc).multilineTextAlignment(.center) }
}

private struct GQTitle: View {
    let text: String
    var body: some View { Text(text).font(LAType.title).foregroundColor(LAColor.ink).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader) }
}

private struct GQHint: View {
    let text: String
    var body: some View { Text(text).font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center) }
}

private struct GQPrimary: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(GQ.on)
                .frame(maxWidth: .infinity, minHeight: 48).padding(.vertical, 2)
                .background(Capsule().fill(GQ.fill))
        }
        .buttonStyle(.plain)
    }
}

private struct GQTopics: View {
    @Binding var topic: Int
    var body: some View {
        VStack(spacing: 8) {
            Text("Bạn muốn hỏi về").font(LAType.label).foregroundColor(LAColor.ink2)
            FlowLayout(hSpacing: 8, vSpacing: 8, center: true) {
                ForEach(Array(GieoQueUi.shared.TOPICS.enumerated()), id: \.offset) { i, t in
                    let on = i == topic
                    Button { topic = i } label: {
                        Text(t).font(on ? LAType.labelStrong : LAType.label).foregroundColor(on ? GQ.acc : LAColor.ink2)
                            .padding(.horizontal, 16).frame(minHeight: 44)
                            .background(Capsule().fill(on ? GQ.container : LAColor.paper2))
                            .overlay(Capsule().stroke(on ? GQ.line : .clear, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? [.isSelected] : [])
                }
            }
        }
    }
}

private struct GQQuestion: View {
    @Binding var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField("Điều muốn hỏi (không bắt buộc)", text: Binding(get: { text }, set: { text = String($0.prefix(Int(GieoQueUi.shared.QUESTION_MAX))) }), axis: .vertical)
                .lineLimit(1...3).font(LAType.secondary).foregroundColor(LAColor.ink).tint(GQ.acc)
                .padding(.horizontal, 14).padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1))
            Text("Ghi một việc cụ thể, như: Có nên nhận việc mới không? Câu hỏi được lưu trong Sổ 64 quẻ.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct GQAsked: View {
    let q: String
    var center = true
    var body: some View {
        if !q.trimmingCharacters(in: .whitespaces).isEmpty {
            Text("Bạn hỏi: “\(q.trimmingCharacters(in: .whitespaces))”").font(LAType.secondary).foregroundColor(LAColor.ink)
                .multilineTextAlignment(center ? .center : .leading)
        }
    }
}

/// Dòng báo sau khi tưới: lên đốt, nở hoa, mốc ngày thành tâm.
private struct GQWaterNote: View {
    let garden: PhucLanh.State
    let onGarden: () -> Void
    var body: some View {
        VStack(spacing: 2) {
            Text(GieoQueUi.shared.waterLine(g: garden)).font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
            if let m = GieoQueUi.shared.milestoneLine(g: garden) { Text(m).font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.center) }
            if garden.bloomedToday {
                Button(action: onGarden) { Text("Vào Vườn phúc").font(LAType.bodyStrong).foregroundColor(GQ.acc).padding(.horizontal, 16).frame(minHeight: 48) }
                    .buttonStyle(.plain)
            }
        }
    }
}

/// Đồng tiền bay lên, xoay quanh trục dọc rồi rơi xuống ([p] 0..1, nội suy theo hoạt ảnh).
private struct GQFlipCoin: View, Animatable {
    var p: Double
    let back: Bool
    let spinTotal: Double
    let lift: CGFloat
    let size: CGFloat
    var tilt: Double = 0
    var animatableData: Double { get { p } set { p = newValue } }
    var body: some View {
        let spin = p * spinTotal
        let showBack = p >= 1 ? back : (cos(spin * .pi / 180) >= 0) == back
        GQCoin(back: showBack, size: size)
            .rotation3DEffect(.degrees(spin), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .rotationEffect(.degrees(tilt))
            .offset(y: -CGFloat(sin(.pi * p)) * lift)
    }
}

/// Que rơi ra khỏi ống: bay vòng lên rồi nằm xuống giữa cảnh ([p] 0..1).
private struct GQFlyStick: View, Animatable {
    var p: Double
    let hex: Int
    var animatableData: Double { get { p } set { p = newValue } }
    var body: some View {
        let h = KinhDich.shared.byNumber(n: Int32(hex))
        GQStickCard(number: hex, name: h.name, lines: hexLines(hex))
            .scaleEffect(0.6 + 0.4 * p)
            .rotationEffect(.degrees((1 - p) * -28))
            .offset(x: CGFloat((1 - p) * -90), y: CGFloat((1 - p) * 30 - sin(Double.pi * p) * 70))
            .opacity(min(1, p * 3))
    }
}

/// Ống thẻ có thẻ nảy theo [jitter] và [phase] (nội suy theo hoạt ảnh).
private struct GQTubeAnim: View, Animatable {
    var jitter: Double
    var phase: Double
    var animatableData: AnimatablePair<Double, Double> { get { AnimatablePair(jitter, phase) } set { jitter = newValue.first; phase = newValue.second } }
    var body: some View { GQTube(jitter: CGFloat(jitter), phase: CGFloat(phase)) }
}

// MARK: - Rút quẻ

private enum Rut { case idle, shaking, keo, tossing, done }

private struct GQRutCard: View {
    let jd: Int32
    @Binding var topic: Int
    let today: GQEntry?
    @Binding var rng: GQRandom?
    @Binding var question: String
    let garden: PhucLanh.State
    let waterKey: Int
    let thick: Bool
    let onSave: (GQEntry) -> Void
    let onOpen: (GQEntry, Bool) -> Void
    let onGarden: () -> Void

    @Environment(\.accessibilityReduceMotion) private var calm
    @StateObject private var shake = GQShake()
    @State private var phase: Rut = .idle
    @State private var drawn = 0
    @State private var keo: String?
    @State private var saved: GQEntry?
    @State private var rock: Double = 0
    @State private var jitter: Double = 0
    @State private var shakePhase: Double = 0
    @State private var stickP: Double = 0
    @State private var keoP: Double = 1
    @State private var started = false

    private func bool() -> Bool { if rng != nil { return Bool.random(using: &rng!) } else { return Bool.random() } }
    private func stick() -> Int { if rng != nil { return Int.random(in: 1...64, using: &rng!) } else { return Int.random(in: 1...64) } }

    private func setup() {
        guard !started else { return }
        started = true
        if let t = today { phase = .done; drawn = t.hex; saved = t; stickP = 1 }
        else if let n = Int(UserDefaults.standard.string(forKey: "qa_gq_drawn") ?? ""), n > 0 { drawn = n; stickP = 1; phase = .keo; rock = 7 }
        shake.onShake = { if phase == .idle { doShake() } }
        shake.start()
    }

    private func doShake() {
        guard phase == .idle else { return }
        phase = .shaking; keo = nil
        Task { @MainActor in
            stickP = 0; drawn = 0
            GQSound.play("gq_shake")
            let beats = calm ? 2 : 9
            withAnimation(.easeOut(duration: 0.2)) { jitter = 1 }
            shakePhase = 0
            withAnimation(.linear(duration: Double(beats) * 0.12)) { shakePhase = Double(beats) / 2 }
            for i in 0..<beats {
                tick()
                withAnimation(.easeInOut(duration: calm ? 0.06 : 0.12)) { rock = i % 2 == 0 ? -11 : 11 }
                try? await Task.sleep(nanoseconds: UInt64((calm ? 0.06 : 0.12) * 1e9))
            }
            withAnimation(.easeInOut(duration: 0.16)) { rock = 7 }
            withAnimation(.easeOut(duration: 0.15)) { jitter = 0 }
            try? await Task.sleep(nanoseconds: 160_000_000)
            drawn = stick()
            thud()
            withAnimation(calm ? .linear(duration: 0.12) : .spring(response: 0.7, dampingFraction: 0.62)) { stickP = 1 }
            phase = .keo
        }
    }

    private func tossKeo() {
        guard phase == .keo else { return }
        phase = .tossing
        Task { @MainActor in
            let a = bool(), b = bool()
            keo = nil
            keoP = 0
            tick()
            withAnimation(.linear(duration: calm ? 0.15 : 0.9)) { keoP = 1 }
            try? await Task.sleep(nanoseconds: UInt64((calm ? 0.15 : 0.9) * 1e9))
            thud()
            keo = a != b ? "ud" : a ? "uu" : "dd"
            if a != b {
                let e = GQEntry(jd: jd, method: 0, topic: topic, hex: drawn, sums: "")
                onSave(e); saved = e; phase = .done
                GQSound.play("gq_result")
            } else {
                phase = .idle
                withAnimation(.easeOut(duration: 0.2)) { rock = 0 }
            }
        }
    }

    var body: some View {
        let ui = GieoQueUi.shared
        let hex = drawn > 0 ? KinhDich.shared.byNumber(n: Int32(drawn)) : nil
        GQRitualCard {
            switch phase {
            case .done:
                GQKicker(text: today != nil ? "Quẻ hôm nay của bạn" : "Được âm dương · nhận quẻ")
                GQTitle(text: hex.map { "Quẻ số \($0.number) · \($0.fullName)" } ?? "")
            case .keo, .tossing:
                GQKicker(text: "Que số \(drawn)")
                GQTitle(text: "Xin âm dương để nhận quẻ")
            default:
                GQKicker(text: "Rút quẻ đầu ngày")
                GQTitle(text: "Thành tâm một phút")
            }
            if phase == .idle || phase == .shaking {
                Text(keo.map { ui.keoText(k: $0) } ?? "Ngồi ngay ngắn, thở chậm, nghĩ về điều muốn hỏi. Rồi lắc ống thẻ.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                if keo == nil { GQTopics(topic: $topic); GQQuestion(text: $question) } else { GQAsked(q: question) }
            }
            if phase == .keo || phase == .tossing { GQAsked(q: question) }

            GeometryReader { g in
                let w = g.size.width
                ZStack(alignment: .bottomLeading) {
                    GQShelf()
                    GQBurner(thick: thick)
                        .position(x: w / 2 + 0.78 * (w / 2 - 43), y: 220 - 12 - 41.5)
                    GQTubeAnim(jitter: jitter, phase: shakePhase)
                        .scaleEffect(0.84, anchor: .bottom)
                        .rotationEffect(.degrees(rock), anchor: UnitPoint(x: 0.5, y: 0.98))
                        .position(x: w / 2 - 0.62 * (w / 2 - 63), y: 220 - 12 - 105)
                        .accessibilityElement().accessibilityLabel(hex.map { "Que số \($0.number), quẻ \($0.name)" } ?? "Ống thẻ")
                    if drawn > 0 {
                        GQFlyStick(p: stickP, hex: drawn)
                            .position(x: w / 2 + 0.1 * (w / 2 - 31), y: 220 - 18 - 68)
                    }
                }
            }
            .frame(height: 220)

            switch phase {
            case .idle, .shaking:
                GQPrimary(text: phase == .shaking ? "Đang lắc…" : keo != nil ? "Lắc lại ống thẻ" : "Lắc ống thẻ") { doShake() }
                GQHint(text: "Hoặc lắc nhẹ điện thoại")
            case .keo, .tossing:
                amDuong
                Text(keo.map { ui.keoText(k: $0) } ?? "Thả hai đồng tiền xuống đĩa: một sấp một ngửa là được nhận quẻ.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                GQPrimary(text: phase == .tossing ? "Đang xin…" : "Xin âm dương") { tossKeo() }
            case .done:
                if waterKey > 0 { GQWaterNote(garden: garden, onGarden: onGarden) }
                GQPrimary(text: "Xem lời quẻ") { if let e = saved { onOpen(e, today == nil) } }
                GQHint(text: today != nil ? "Hôm nay đã rút quẻ. Có việc cần hỏi kỹ, dùng Gieo đồng xu." : "Đã lưu vào Sổ 64 quẻ.")
            }
        }
        .onAppear(perform: setup)
        .onDisappear { shake.stop() }
    }

    /// Xin âm dương: hai đồng tiền tung lên, xoay rồi nằm xuống đĩa gốm.
    private var amDuong: some View {
        let resting = keo == nil && phase == .keo
        let inAir = keo == nil && !resting
        return ZStack(alignment: .bottom) {
            GQPlate()
            HStack(spacing: 26) {
                ForEach(0..<2, id: \.self) { i in
                    let face: Bool = keo == "ud" ? i == 0 : keo == "uu" ? true : keo == "dd" ? false : i == 0
                    if inAir {
                        GQFlipCoin(p: keoP, back: !face, spinTotal: i == 0 ? 900 : 720, lift: CGFloat(66 + i * 10), size: 34)
                    } else {
                        GQCoin(back: !face, size: 34).scaleEffect(x: 1, y: 0.55)
                    }
                }
            }
            .padding(.bottom, 20)
        }
        .frame(width: 200, height: 100)
        .opacity(resting ? 0.55 : 1)
        .accessibilityHidden(true)
    }
}

// MARK: - Gieo đồng xu

private struct GQXuCard: View {
    let jd: Int32
    @Binding var topic: Int
    let today: GQEntry?
    @Binding var rng: GQRandom?
    @Binding var question: String
    let garden: PhucLanh.State
    let waterKey: Int
    let onSave: (GQEntry) -> Void
    let onOpen: (GQEntry, Bool) -> Void
    let onGarden: () -> Void

    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.dynamicTypeSize) private var dts
    @StateObject private var shake = GQShake()
    @State private var sums: [Int] = []
    @State private var flipping = false
    @State private var flip: Double = 1
    @State private var appear: Double = 1
    @State private var started = false

    private var done: Bool { sums.count == 6 }
    private var doneTitle: String {
        let h = KinhDich.shared.byNumber(n: GieoQueUi.shared.primaryOf(digits: digits))
        return "Quẻ số \(h.number) · \(h.fullName)"
    }
    private var digits: String { sums.map(String.init).joined() }

    private func toss() -> Int {
        var s = 6
        for _ in 0..<3 { if rng != nil { if Bool.random(using: &rng!) { s += 1 } } else if Bool.random() { s += 1 } }
        return s
    }

    private func setup() {
        guard !started else { return }
        started = true
        if let t = today { sums = t.sums.compactMap { Int(String($0)) } }
        else if let q = UserDefaults.standard.string(forKey: "qa_gq_sums"), !q.isEmpty { sums = q.compactMap { Int(String($0)) }.prefix(5).map { $0 } }
        shake.onShake = { if !flipping && !done { cast() } }
        shake.start()
    }

    private func cast() {
        guard !flipping, !done else { return }
        flipping = true
        Task { @MainActor in
            let s = toss()
            if sums.isEmpty { GQSound.play("gq_shake") }
            tick()
            flip = 0
            withAnimation(.easeInOut(duration: calm ? 0.12 : 0.95)) { flip = 1 }
            try? await Task.sleep(nanoseconds: UInt64((calm ? 0.12 : 0.95) * 1e9))
            thud()
            appear = 0
            sums.append(s)
            flipping = false
            withAnimation(.easeInOut(duration: calm ? 0.08 : 0.48)) { appear = 1 }
            if sums.count == 6 {
                let d = digits
                onSave(GQEntry(jd: jd, method: 1, topic: topic, hex: Int(GieoQueUi.shared.primaryOf(digits: d)), sums: d))
                GQSound.play("gq_result")
            }
        }
    }

    /// Ba đồng của lần gieo cuối: số mặt lưng theo tổng, thứ tự xáo cố định theo lần gieo.
    private var coins: [Bool] {
        guard let last = sums.last else { return [false, false, false] }
        let b = Int(GieoQueUi.shared.backs(sum: Int32(last)))
        var c = (0..<3).map { $0 < b }
        var g = GQRandom(state: UInt64(sums.count * 31 + last))
        c.shuffle(using: &g)
        return c
    }

    var body: some View {
        let ui = GieoQueUi.shared
        GQRitualCard {
            GQKicker(text: done ? (today != nil ? "Quẻ hôm nay của bạn" : "Đã đủ 6 hào") : "Gieo đồng xu · lần \(sums.count + 1) / 6")
            GQTitle(text: done ? doneTitle : "Lắng lòng, thầm hỏi")
            if sums.isEmpty {
                Text("Cầm máy như cầm ba đồng tiền trong lòng bàn tay, nghĩ về điều muốn hỏi rồi gieo sáu lần.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                GQTopics(topic: $topic)
                GQQuestion(text: $question)
            } else {
                Text("Đang hỏi · \(ui.TOPICS[max(0, min(4, today?.topic ?? topic))])").font(LAType.labelStrong).foregroundColor(GQ.acc)
                if !done { GQAsked(q: question) }
            }
            ZStack(alignment: .bottom) {
                GQShelf()
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(0..<3, id: \.self) { i in
                        GQFlipCoin(p: flip, back: coins[i], spinTotal: 720 + Double(i) * 360, lift: CGFloat(46 + i * 10), size: 62, tilt: Double(i - 1) * 8)
                    }
                }
                .padding(.bottom, 14)
                .accessibilityElement()
                .accessibilityLabel(sums.last.map { s in "Lần \(sums.count): \(ui.tossLine(sum: Int32(s))), \(ui.lineName(sum: Int32(s)))" } ?? "Ba đồng tiền cổ")
            }
            .frame(height: 150)
            if let last = sums.last {
                let moving = last == 6 || last == 9
                (Text(ui.tossLine(sum: Int32(last))).foregroundColor(LAColor.ink2)
                 + Text("\u{00A0}· ").foregroundColor(LAColor.ink3)
                 + Text(ui.lineName(sum: Int32(last)).replacingOccurrences(of: " ", with: "\u{00A0}")).font(LAType.secondaryStrong).foregroundColor(moving ? GQ.seal : LAColor.ink))
                    .font(LAType.secondary).multilineTextAlignment(.center)
            }
            linesBoard
            if !done {
                GQPrimary(text: flipping ? "Đang gieo…" : "Gieo lần \(sums.count + 1)") { cast() }
                GQHint(text: "Hoặc lắc nhẹ điện thoại")
            } else {
                let e = GQEntry(jd: jd, method: 1, topic: topic, hex: Int(ui.primaryOf(digits: digits)), sums: digits)
                if waterKey > 0 { GQWaterNote(garden: garden, onGarden: onGarden) }
                GQPrimary(text: "Xem lời quẻ") { onOpen(today ?? e, today == nil) }
                GQHint(text: today != nil ? "Hôm nay đã gieo đồng xu. Một việc chỉ nên hỏi một lần." : "Đã lưu vào Sổ 64 quẻ.")
            }
        }
        .onAppear(perform: setup)
        .onDisappear { shake.stop() }
    }

    /// Sáu hào: vạch và tên trên cùng một hàng; hào 6 trên cùng.
    private var linesBoard: some View {
        let ui = GieoQueUi.shared
        let large = dts >= .xxLarge
        let barW: CGFloat = large ? 92 : 124, barH: CGFloat = 12, rowH: CGFloat = large ? 34 : 28
        return VStack(spacing: 0) {
            ForEach((0..<6).reversed(), id: \.self) { i in
                if i == 2 { Color.clear.frame(height: 6) }
                let s: Int? = i < sums.count ? sums[i] : nil
                let current = i == sums.count && sums.count < 6
                let mv = s == 6 || s == 9
                HStack(spacing: large ? 8 : 14) {
                    Canvas { ctx, _ in
                        if let s {
                            let frac = i == sums.count - 1 ? CGFloat(appear) : 1
                            gqDrawBar(&ctx, yang: s == 7 || s == 9, x: 0, y: 0, w: barW, h: barH, frac: frac, color: LAColor.ink)
                            if mv && frac >= 1 { gqDrawMark(&ctx, yang: s == 9, x: barW + barH * 1.3, y: barH / 2, h: barH, color: GQ.seal) }
                        } else {
                            ctx.stroke(Path(roundedRect: CGRect(x: 1, y: 1, width: barW - 2, height: barH - 2), cornerRadius: barH / 4),
                                       with: .color(LAColor.line), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3.5]))
                        }
                    }
                    .frame(width: barW + barH * 2.4, height: barH)
                    Text((large && s != nil ? "\(i + 1) · " : "Hào \(i + 1)" + (s != nil ? " · " : "")) + (s.map { ui.lineShort(sum: Int32($0)) } ?? ""))
                        .font(current || mv ? LAType.labelStrong : LAType.label)
                        .foregroundColor(current ? GQ.acc : mv ? GQ.seal : s != nil ? LAColor.ink2 : LAColor.ink3)
                        .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: rowH)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Lời quẻ

struct GQResultView: View {
    let entry: GQEntry
    let fresh: Bool
    let study: Bool
    let met: Bool
    let question: String
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dts
    @State private var stamp: Double
    @State private var kinh = false

    init(entry: GQEntry, fresh: Bool, study: Bool, met: Bool, question: String) {
        self.entry = entry; self.fresh = fresh; self.study = study; self.met = met; self.question = question
        _stamp = State(initialValue: fresh ? 0 : 1)
    }

    var body: some View {
        let ui = GieoQueUi.shared
        let n = Int32(entry.hex)
        let hex = KinhDich.shared.byNumber(n: n)
        let t = QueText.shared.of(number: n)
        let moving = ui.moving(digits: entry.sums).map { Int(truncating: $0) }
        let changedN = Int(ui.changedOf(digits: entry.sums))
        let changed = changedN > 0 ? KinhDich.shared.byNumber(n: Int32(changedN)) : nil
        let reading = entry.sums.count == 6 ? ui.reading(digits: entry.sums, topic: Int32(entry.topic)) : nil
        let lean = study ? nil : NghiengVe.shared.xet(question: question, topic: Int32(entry.topic), primary: n, reading: reading)
        let topicName = ui.TOPICS[max(0, min(4, entry.topic))]
        VStack(alignment: .leading, spacing: 14) {
            let dd = LunarCalendar.shared.jdToDate(jd: entry.jd)
            Text(study ? "Sổ 64 quẻ · \(met ? "đã gặp" : "chưa gặp")" : "\(ui.METHODS[entry.method]) · ngày \(dd.day)/\(dd.month)/\(String(dd.year))")
                .font(LAType.label).foregroundColor(LAColor.ink2)
            GQAsked(q: question, center: false)
            HStack(alignment: .center, spacing: 16) {
                VStack(spacing: 6) {
                    Text("\(hex.upper.symbol) \(hex.upper.label) · \(hex.upper.nature)").font(LAType.meta).foregroundColor(LAColor.ink2)
                    GQHexGlyph(lines: hexLines(entry.hex), moving: Set(moving)).offset(x: 8)
                    Text("\(hex.lower.symbol) \(hex.lower.label) · \(hex.lower.nature)").font(LAType.meta).foregroundColor(LAColor.ink2)
                }
                .accessibilityElement().accessibilityLabel("Quẻ trên \(hex.upper.label), quẻ dưới \(hex.lower.label)" + (moving.isEmpty ? "" : ", hào động \(ui.movingCsv(digits: entry.sums))"))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Quẻ số \(hex.number)").font(LAType.label).foregroundColor(LAColor.ink2)
                    Text(hex.han).font(.system(size: hex.han.count > 1 ? 34 : 44, weight: .bold, design: .serif)).foregroundColor(LAColor.lunar).accessibilityHidden(true)
                    Text(hex.name).font(LAType.coverTitle).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text(hex.fullName).font(LAType.secondary).foregroundColor(LAColor.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tượng quẻ").font(LAType.label).foregroundColor(LAColor.ink2)
                    Text("“\(t.image)”").font(LAType.title).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                GQTierSeal(tier: t.tier).scaleEffect(1.35 - 0.35 * stamp).opacity(stamp)
            }
            Text(t.summary).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)

            let answer: String? = reading?.answer ?? ((1...4).contains(entry.topic) ? ui.areaText(n: n, i: Int32(entry.topic)) : nil)
            if !study, let a = answer, !(entry.topic == 0 && moving.isEmpty) {
                GQLeftBar {
                    Text("\(reading == nil ? "Hôm nay" : "Điều bạn hỏi") · \(topicName)").font(LAType.labelStrong).foregroundColor(GQ.acc)
                    Text(a).font(reading == nil ? LAType.emphasis : LAType.secondary).foregroundColor(LAColor.ink)
                }
            }
            if let l = lean {
                GQLeftBar {
                    Text(l.tieuDe).font(LAType.labelStrong).foregroundColor(GQ.acc)
                    Text(l.loi).font(LAType.emphasis).foregroundColor(LAColor.ink)
                    if !l.giai.isEmpty { Text(l.giai).font(LAType.label).foregroundColor(LAColor.ink2) }
                }
            }
            if !study && reading == nil {
                let v = KinhVan.shared.of(number: n)
                GQKinhQuote(label: "Lời quẻ \(hex.name)", han: v.han, hv: v.hv, vi: v.vi)
                GQLeftBar {
                    Text("Việc nhỏ hôm nay").font(LAType.labelStrong).foregroundColor(GQ.acc)
                    Text(ViecNho.shared.of(n: n)).font(LAType.secondary).foregroundColor(LAColor.ink)
                }
            }
            GQLeftBar {
                Text("Lời khuyên").font(LAType.labelStrong).foregroundColor(GQ.acc)
                Text(t.advice).font(LAType.secondary).foregroundColor(LAColor.ink)
            }
            VStack(alignment: .leading, spacing: 10) {
                ForEach((1...4).filter { study || $0 != entry.topic }, id: \.self) { i in
                    HStack(alignment: .top, spacing: 12) {
                        Text(ui.TOPICS[i]).font(LAType.labelStrong).foregroundColor(LAColor.ink2).frame(width: dts >= .xxLarge ? 96 : 84, alignment: .leading)
                        Text(ui.areaText(n: n, i: Int32(i))).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if let r = reading, !study { movingSection(r, hex: hex, changed: changed, moving: moving) }
            kinhSection(n, withQuaiTu: study || (reading != nil && reading!.kind != DocQue.Kind.queChinh && reading!.kind != DocQue.Kind.haiQue))
            Text("Theo lời Chu Dịch (quái từ, hào từ, Đại tượng); không luận nạp giáp, lục thân như lối lục hào. Lời giải viết theo hướng khuyên cách cư xử.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18).padding(.vertical, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LAColor.paper
                GeometryReader { g in
                    RadialGradient(colors: [LAColor.gold.opacity(scheme == .dark ? 0.14 : 0.16), .clear], center: .top, startRadius: 0, endRadius: g.size.width * 0.9)
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
        .onAppear {
            guard fresh else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { withAnimation(.easeOut(duration: 0.32)) { stamp = 1 }; thud() }
        }

        ShareLink(item: ui.shareText(hex: n, digits: entry.sums, topic: Int32(entry.topic), question: question)) {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up").font(.system(size: 17, weight: .semibold))
                Text("Gửi người thân").font(LAType.bodyStrong)
            }
            .foregroundColor(GQ.acc).frame(maxWidth: .infinity, minHeight: 52)
            .overlay(Capsule().stroke(GQ.line, lineWidth: 1.5))
            .contentShape(Capsule())
        }
        if !study {
            Text(fresh ? "Quẻ hôm nay đã lưu. Lời quẻ để tham khảo và tự nhắc mình; việc lớn vẫn nên bàn với người thân."
                 : "Lời quẻ để tham khảo và tự nhắc mình; việc lớn vẫn nên bàn với người thân.")
                .font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private func movingSection(_ r: DocQue.Reading, hex: KinhDich.Hexagram, changed: KinhDich.Hexagram?, moving: [Int]) -> some View {
        let ui = GieoQueUi.shared
        VStack(alignment: .leading, spacing: 10) {
            if let c = changed {
                Text("Hào \(ui.movingCsv(digits: entry.sums)) động · quẻ biến").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                HStack {
                    Spacer()
                    miniHex(hexLines(Int(hex.number)), Set(moving), hex.han, hex.name)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.ink3)
                    Spacer()
                    miniHex(hexLines(Int(c.number)), [], c.han, c.name)
                    Spacer()
                }
                Text("Hào động là chỗ việc đang đổi: lão dương (○) chuyển âm, lão âm (×) chuyển dương.").font(LAType.label).foregroundColor(LAColor.ink2)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Cách đọc quẻ này").font(LAType.labelStrong).foregroundColor(GQ.acc)
                Text(r.rule).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                Text(DocQue.shared.NGUON).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            if r.kind == DocQue.Kind.queChinh {
                let v = KinhVan.shared.of(number: hex.number)
                GQKinhQuote(label: "Lời quẻ \(hex.name) · lời chính", han: v.han, hv: v.hv, vi: v.vi)
            } else if r.kind == DocQue.Kind.haiQue {
                let v = KinhVan.shared.of(number: hex.number)
                GQKinhQuote(label: "Lời quẻ \(hex.name) · phần chính", han: v.han, hv: v.hv, vi: v.vi)
            } else if r.kind == DocQue.Kind.queBien {
                if let c = changed {
                    let v = KinhVan.shared.of(number: c.number)
                    GQKinhQuote(label: "Lời quẻ biến · \(c.name) · lời chính", han: v.han, hv: v.hv, vi: v.vi)
                }
            } else {
                ForEach(Array(r.lines.enumerated()), id: \.offset) { _, l in
                    GQKinhQuote(label: ui.lineLabel(l: l, primary: hex.number, changedName: changed?.name ?? "", many: r.lines.count > 1),
                                han: l.hao.han, hv: l.hao.hv, vi: l.hao.vi)
                }
            }
            if let c = changed {
                Text(ui.changedLine(changed: c.number)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                if r.kind != DocQue.Kind.queBien {
                    let v = KinhVan.shared.of(number: c.number)
                    GQKinhQuote(label: r.kind == DocQue.Kind.haiQue ? "Lời quẻ \(c.name) · phần sau" : "Lời quẻ biến · \(c.name)", han: v.han, hv: v.hv, vi: v.vi)
                }
                let tg = KinhVan.shared.tuong(number: c.number)
                GQKinhQuote(label: "Đại tượng quẻ \(c.name)", han: tg.han, hv: tg.hv, vi: tg.vi)
            }
            if r.kind == DocQue.Kind.haiQue || r.kind == DocQue.Kind.haoTinhQueBien {
                Text("Lời các hào động · tham khảo").font(LAType.labelStrong).foregroundColor(LAColor.ink2).padding(.top, 2)
                ForEach(moving, id: \.self) { l in
                    if let h = HaoTu.shared.of(number: hex.number, line: Int32(l)) {
                        GQKinhQuote(label: "Hào \(l)", han: h.han, hv: h.hv, vi: h.vi, soft: true)
                    }
                }
            }
        }
    }

    private func miniHex(_ lines: [Bool], _ moving: Set<Int>, _ han: String, _ name: String) -> some View {
        VStack(spacing: 6) {
            GQHexGlyph(lines: lines, moving: moving, barW: 56, barH: 7, gap: 5)
            Text("\(han) \(name)").font(LAType.labelStrong).foregroundColor(LAColor.ink)
        }
    }

    private func kinhSection(_ n: Int32, withQuaiTu: Bool) -> some View {
        let v = KinhVan.shared.of(number: n)
        let tg = KinhVan.shared.tuong(number: n)
        return VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { kinh.toggle() } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Lời kinh quẻ \(KinhDich.shared.byNumber(n: n).name)").font(LAType.emphasis).foregroundColor(LAColor.ink)
                        Text(withQuaiTu ? "Lời quẻ và Đại tượng: nguyên văn, phiên âm, nghĩa" : "Đại tượng: nguyên văn, phiên âm, nghĩa").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2).rotationEffect(.degrees(kinh ? 90 : 0))
                }
                .frame(minHeight: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if kinh {
                if withQuaiTu {
                    Text("Lời quẻ").font(LAType.labelStrong).foregroundColor(GQ.acc)
                    Text(v.han).font(.system(size: 20, design: .serif)).foregroundColor(LAColor.ink).lineSpacing(8)
                    Text(v.hv).font(LAType.secondary.italic()).foregroundColor(LAColor.ink2)
                    Text(v.vi).font(LAType.secondary).foregroundColor(LAColor.ink)
                }
                Text("Đại tượng").font(LAType.labelStrong).foregroundColor(GQ.acc).padding(.top, withQuaiTu ? 4 : 0)
                Text(tg.han).font(.system(size: 17, design: .serif)).foregroundColor(LAColor.ink).lineSpacing(8)
                Text(tg.hv).font(LAType.secondary.italic()).foregroundColor(LAColor.ink2)
                Text(tg.vi).font(LAType.secondary).foregroundColor(LAColor.ink)
            }
        }
    }
}

/// Khối có vạch nâu đồng bên trái.
private struct GQLeftBar<C: View>: View {
    @ViewBuilder let content: () -> C
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(GQ.acc.opacity(0.7)).frame(width: 3)
            VStack(alignment: .leading, spacing: 2, content: content).fixedSize(horizontal: false, vertical: true)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Một lời kinh: nhãn, chữ Hán, phiên âm nghiêng, nghĩa. [soft] lời tham khảo (nhãn nhạt).
private struct GQKinhQuote: View {
    let label: String, han: String, hv: String, vi: String
    var soft = false
    var body: some View {
        GQLeftBar {
            Text(label).font(LAType.labelStrong).foregroundColor(soft ? LAColor.ink2 : GQ.acc)
            Text(han).font(.system(size: 17, design: .serif)).foregroundColor(LAColor.ink).lineSpacing(6)
            Text(hv).font(LAType.label.italic()).foregroundColor(LAColor.ink2)
            Text(vi).font(LAType.secondary).foregroundColor(LAColor.ink)
        }
    }
}

// MARK: - Cây Phúc Lành, Vườn phúc

/// Hàng Cây Phúc Lành ở đầu màn: giai đoạn, bảy chấm, tưới hay chưa; vừa tưới thì giọt nước rơi, cây lên một đốt.
struct GQGardenRow: View {
    let garden: PhucLanh.State
    let waterKey: Int
    let onTap: () -> Void
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var drop: CGFloat = 1
    @State private var grow: CGFloat = 1
    @State private var prev = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                GQPlant(stage: prev ? max(0, Int(garden.stage) - 1) : Int(garden.stage), mai: garden.kind == PhucLanh.Kind.mai, width: 34,
                        grow: grow, drop: drop < 1 ? drop : nil)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Cây Phúc Lành · \(garden.stageName)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    HStack(spacing: 10) {
                        HStack(spacing: 5) {
                            ForEach(0..<7, id: \.self) { i in Circle().fill(i < Int(garden.stage) ? LAColor.lunar : LAColor.line).frame(width: 6, height: 6) }
                        }
                        Text(garden.wateredToday ? "Đã tưới" : "Chưa tưới").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .padding(.horizontal, 4).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Cây Phúc Lành: \(garden.stageName), \(garden.stage) trên 7, \(garden.wateredToday ? "đã tưới" : "chưa tưới")")
        .accessibilityHint("Mở Vườn phúc")
        .onChange(of: waterKey) { k in
            guard k > 0 else { return }
            prev = true; drop = 0
            withAnimation(.easeIn(duration: calm ? 0.1 : 0.75)) { drop = 0.999 }
            DispatchQueue.main.asyncAfter(deadline: .now() + (calm ? 0.1 : 0.75)) {
                drop = 1; prev = false; thud(); grow = 0
                withAnimation(calm ? .linear(duration: 0.08) : .spring(response: 0.6, dampingFraction: 0.42)) { grow = 1 }
            }
        }
    }
}

struct GQGardenView: View {
    let garden: PhucLanh.State
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let ui = GieoQueUi.shared
        let mai = garden.kind == PhucLanh.Kind.mai
        VStack(spacing: 8) {
            ZStack(alignment: .bottom) {
                GQShelf().frame(width: 220, height: 168)
                GQPlant(stage: Int(garden.stage), mai: mai, width: 112).padding(.bottom, 12)
            }
            Text("Đang vun: \(garden.kind.label) · \(garden.stageName)").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    Canvas { ctx, size in
                        let r = size.width / 2
                        if i < Int(garden.stage) {
                            ctx.fill(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(LAColor.lunar))
                            let h = r * 0.7
                            ctx.fill(Path(CGRect(x: r - h / 2, y: r - h / 2, width: h, height: h)), with: .color(LAColor.paper))
                        } else {
                            ctx.stroke(Path(ellipseIn: CGRect(x: 1, y: 1, width: size.width - 2, height: size.height - 2)), with: .color(LAColor.control), style: StrokeStyle(lineWidth: 1.5, dash: [2, 1.5]))
                        }
                    }
                    .frame(width: 15, height: 15)
                }
            }
            Text(garden.wateredToday ? "Hôm nay đã tưới cây" : "Hôm nay chưa tưới: xin một quẻ là tưới cây")
                .font(LAType.label).foregroundColor(garden.wateredToday ? GQ.acc : LAColor.ink2).multilineTextAlignment(.center)
        }
        .padding(18).frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [scheme == .dark ? Color(hex: 0x3A3220) : Color(hex: 0xF4E9D2), LAColor.paper], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

        HStack(spacing: 10) {
            stat("\(garden.totalDays)", "tổng ngày xin quẻ")
            stat("\(garden.trees)", "cây đã nở hoa")
        }
        Text("Chuỗi ngày liền hiện tại: \(garden.streak) · dài nhất: \(garden.best)").font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
        if let m = garden.nextMilestone {
            VStack(alignment: .leading, spacing: 6) {
                Text("Mốc tiếp theo: \(m.title)").font(LAType.emphasis).foregroundColor(LAColor.ink)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4).fill(LAColor.paper2)
                        RoundedRectangle(cornerRadius: 4).fill(GQ.fill).frame(width: g.size.width * CGFloat(ui.nextProgress(g: garden)))
                    }
                }
                .frame(height: 8)
                if let l = ui.nextLine(g: garden) { Text(l).font(LAType.label).foregroundColor(LAColor.ink2) }
            }
            .padding(.horizontal, 4)
        }
        if !garden.reached.isEmpty {
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(Array(garden.reached.enumerated()), id: \.offset) { _, m in
                    HStack(spacing: 8) {
                        GQHanTile(text: "\(m.days)", size: 34, font: m.days >= 100 ? 12 : 14)
                        Text(m.title).font(LAType.label).foregroundColor(LAColor.ink)
                    }
                    .padding(.leading, 4).padding(.trailing, 14).frame(minHeight: 44)
                    .overlay(Capsule().stroke(LAColor.gold, lineWidth: 1))
                }
            }
            .padding(.horizontal, 4)
        }
        if garden.trees > 0 {
            VStack(alignment: .leading, spacing: 8) {
                Text("Vườn phúc · \(garden.trees) cây").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                FlowLayout(hSpacing: 12, vSpacing: 10, center: false) {
                    ForEach(Array(garden.bloomDays.enumerated()), id: \.offset) { i, d in
                        VStack(spacing: 2) {
                            GQPlant(stage: 7, mai: PhucLanh.shared.kindOf(index: Int32(i)) == PhucLanh.Kind.mai, width: 60)
                            Text(ui.lunarShort(jd: d.int32Value)).font(LAType.label).foregroundColor(LAColor.lunar)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .padding(.horizontal, 4)
        }
        VStack(alignment: .leading, spacing: 8) {
            Text("Cách vun cây").font(LAType.emphasis).foregroundColor(LAColor.ink)
            ForEach(ui.GARDEN_TIPS, id: \.self) { GQBarText(text: $0) }
        }
        .padding(.horizontal, 4)
    }

    private func stat(_ big: String, _ small: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(big).font(LAType.coverTitle).foregroundColor(LAColor.lunar)
            Text(small).font(LAType.label).foregroundColor(LAColor.ink2)
        }
        .padding(.horizontal, 16).padding(.vertical, 14).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Sổ 64 quẻ

struct GQAlbumView: View {
    let met: Set<Int>
    let history: [GQEntry]
    let today: Int32
    let questionOf: (GQEntry) -> String
    let onStudy: (Int) -> Void
    let onEntry: (GQEntry) -> Void
    @Environment(\.colorScheme) private var scheme
    @State private var upper = 0

    var body: some View {
        let ui = GieoQueUi.shared
        let tri = ui.TRIGRAMS
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Bảng bát quái").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("Đã gặp \(met.count)/64").font(LAType.label).foregroundColor(LAColor.ink2)
            }
            .padding(.horizontal, 4)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3).fill(LAColor.paper2)
                    RoundedRectangle(cornerRadius: 3).fill(GQ.fill).frame(width: g.size.width * CGFloat(met.count) / 64)
                }
            }
            .frame(height: 6).padding(.horizontal, 4)
            Text("Hàng ngang: quẻ trên · Cột dọc: quẻ dưới").font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
            GeometryReader { g in
                let head: CGFloat = 36, gap: CGFloat = 3
                let cell = (g.size.width - head - gap * 8) / 8
                VStack(spacing: gap) {
                    HStack(spacing: gap) {
                        Color.clear.frame(width: head, height: 1)
                        ForEach(0..<8, id: \.self) { j in
                            VStack(spacing: 0) {
                                Text(tri[j].symbol).font(LAType.label).foregroundColor(LAColor.ink2)
                                Text(tri[j].label).font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .frame(width: cell)
                        }
                    }
                    ForEach(0..<8, id: \.self) { r in
                        let sel = r == upper
                        Button { upper = r } label: {
                            HStack(spacing: gap) {
                                VStack(spacing: 0) {
                                    Text(tri[r].symbol).font(LAType.meta).foregroundColor(LAColor.ink2)
                                    Text(tri[r].label).font(LAType.meta).foregroundColor(sel ? GQ.acc : LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .frame(width: head)
                                ForEach(0..<8, id: \.self) { c in
                                    let h = ui.hexOf(upper: Int32(r), lower: Int32(c))
                                    let m = met.contains(Int(h.number))
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 7).fill(m ? HubTone.dong.fill : LAColor.paper2)
                                        if m { Text(String(h.han.prefix(1))).font(.system(size: 16, weight: .bold, design: .serif)).foregroundColor(HubCream) }
                                    }
                                    .frame(width: cell, height: cell)
                                }
                            }
                            .background(RoundedRectangle(cornerRadius: 8).fill(sel ? GQ.container : .clear))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .aspectRatio(1.05, contentMode: .fit)
            .accessibilityElement().accessibilityLabel("Bảng 64 quẻ, đã gặp \(met.count) quẻ. Chọn quẻ trên ở hàng nút bên dưới.")
            Text("Quẻ trên còn gọi ngoại quái, quẻ dưới là nội quái.").font(LAType.label).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 12).padding(.vertical, 16)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)

        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
            ForEach(0..<8, id: \.self) { i in
                let on = i == upper
                Button { upper = i } label: {
                    Text("\(tri[i].symbol) \(tri[i].label)").font(on ? LAType.labelStrong : LAType.label).foregroundColor(on ? GQ.acc : LAColor.ink2)
                        .padding(.horizontal, 14).frame(minHeight: 44)
                        .background(Capsule().fill(on ? GQ.container : LAColor.paper2))
                        .overlay(Capsule().stroke(on ? GQ.line : .clear, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        VStack(alignment: .leading, spacing: 0) {
            Text("Quẻ trên \(tri[upper].label) (\(tri[upper].nature))").font(LAType.emphasis).foregroundColor(LAColor.ink).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
            ForEach(0..<8, id: \.self) { lo in
                let h = ui.hexOf(upper: Int32(upper), lower: Int32(lo))
                let m = met.contains(Int(h.number))
                Button { onStudy(Int(h.number)) } label: {
                    HStack(spacing: 12) {
                        GQHanTile(text: h.han, dim: !m, font: h.han.count > 1 ? 14 : 20)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(h.number) · \(h.name)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(h.fullName + (m ? " · đã gặp" : "")).font(LAType.label).foregroundColor(LAColor.ink2)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
                    }
                    .frame(minHeight: 56).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
        if !history.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("Lịch sử gần đây").font(LAType.emphasis).foregroundColor(LAColor.ink).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
                ForEach(history.prefix(10)) { e in
                    let h = KinhDich.shared.byNumber(n: Int32(e.hex))
                    let dd = LunarCalendar.shared.jdToDate(jd: e.jd)
                    Button { onEntry(e) } label: {
                        HStack(spacing: 12) {
                            GQHanTile(text: String(h.han.prefix(1)))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(h.name) · \(QueText.shared.of(number: Int32(e.hex)).tier.label)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                Text("\(e.jd == today ? "Hôm nay" : "\(dd.day)/\(dd.month)") · \(GieoQueUi.shared.METHODS[e.method])\((1...4).contains(e.topic) ? " · " + GieoQueUi.shared.TOPICS[e.topic] : "")")
                                    .font(LAType.label).foregroundColor(LAColor.ink2)
                                let q = questionOf(e)
                                if !q.isEmpty { Text("“\(q)”").font(LAType.label).foregroundColor(LAColor.ink).lineLimit(2) }
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
                        }
                        .frame(minHeight: 56).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 4)
        }
    }
}


// MARK: - Thẻ Quẻ hôm nay ở Trang chủ (Android QueTodayCard)

/// Thẻ "Quẻ hôm nay" (chỉ khi xem hôm nay). Chưa xin: chậu Cây Phúc Lành, lời mời, nút Xin quẻ. Đã xin: chữ Hán của quẻ, tên và mức,
/// một câu lời khuyên. Lần đầu đã xin: hỏi có muốn nhắc mỗi sáng. Không nhắc chuỗi ngày, không câu trách móc.
struct HomeQueCard: View {
    let tet: Bool
    let lunarDay: Int
    let onOpen: () -> Void
    @Environment(\.colorScheme) private var scheme
    @State private var tick = 0
    @State private var picking = false

    var body: some View {
        let s = GQStore.shared
        let jd = AppZone.todayJd()
        let entry = s.today(0, jd) ?? s.today(1, jd)
        let garden = s.garden(jd)
        let glow = tet ? Color(hex: 0xA8352A) : LAColor.lunar
        let kicker = tet ? "Xin quẻ khai xuân" : lunarDay == 1 ? "Quẻ mùng một" : lunarDay == 15 ? "Quẻ rằm" : "Quẻ đầu ngày"
        let open = { if entry != nil { s.openToday = true }; onOpen() }
        VStack(alignment: .leading, spacing: 12) {
            Button(action: open) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 14).fill(LinearGradient(colors: [Color(hex: 0x3A1E14), Color(hex: 0x241008)], startPoint: .top, endPoint: .bottom))
                            Rectangle().fill(Color(hex: 0x6B4426)).frame(height: 8).padding(.horizontal, 8).padding(.bottom, 10)
                            if let e = entry {
                                let h = KinhDich.shared.byNumber(n: Int32(e.hex))
                                Text(h.han).font(.system(size: h.han.count > 1 ? 24 : 34, weight: .bold, design: .serif))
                                    .foregroundColor(Color(hex: 0xE8C26A)).lineLimit(1).padding(.bottom, 30).accessibilityHidden(true)
                            } else {
                                GQPlant(stage: Int(garden.stage), mai: garden.kind == PhucLanh.Kind.mai, width: 58).padding(.bottom, 14)
                            }
                        }
                        .frame(width: 92, height: 96)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(kicker).font(LAType.labelStrong).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
                            if let e = entry {
                                let t = QueText.shared.of(number: Int32(e.hex))
                                Text("\(KinhDich.shared.byNumber(n: Int32(e.hex)).name) · \(t.tier.label)").font(LAType.emphasis).foregroundColor(LAColor.ink)
                                Text(t.advice).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(2)
                            } else {
                                Text(tet ? "Đầu xuân thành tâm xin một quẻ" : "Thành tâm xin một quẻ").font(LAType.emphasis).foregroundColor(LAColor.ink)
                                Text(garden.totalDays == 0 ? "Mỗi quẻ là một lần tưới Cây Phúc Lành"
                                     : garden.stage == 6 ? "Cây đang đơm nụ, thêm một quẻ là nở hoa"
                                     : "Tưới Cây Phúc Lành: \(garden.stageName.lowercased())")
                                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 5) {
                                ForEach(0..<7, id: \.self) { i in Circle().fill(i < Int(garden.stage) ? LAColor.lunar : LAColor.line).frame(width: 7, height: 7) }
                            }
                            Text(garden.bloomedToday ? "Cây \(garden.kind.label.lowercased()) \(garden.trees == 1 ? "đầu tiên" : "thứ \(garden.trees)") đã nở hoa"
                                 : entry != nil ? "Đã tưới · \(garden.stageName) \(garden.stage)/7" : "\(garden.stageName) \(garden.stage)/7 · chưa tưới")
                                .font(LAType.label).foregroundColor(LAColor.ink2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if entry == nil {
                            Text("Xin quẻ").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                                .padding(.horizontal, 22).frame(minHeight: 48)
                                .background(Capsule().fill(LAColor.accFill.opacity(scheme == .dark ? 0.16 : 0.10)))
                                .overlay(Capsule().stroke(LAColor.accFill.opacity(0.45), lineWidth: 1))
                        } else {
                            HStack(spacing: 2) {
                                Text("Xem lời quẻ").font(LAType.labelStrong)
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundColor(LAColor.acc)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(entry != nil ? "Xem lời quẻ" : "Xin quẻ")
            if entry != nil && !s.remindPrompted && !s.remind {
                HStack {
                    Text("Nhận lời nhắc đầu ngày?").font(LAType.label).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity, alignment: .leading)
                    Button("Không") { s.remindPrompted = true; tick += 1 }.font(LAType.labelStrong).foregroundColor(LAColor.acc).frame(minHeight: 48).padding(.horizontal, 8)
                    Button("Bật nhắc") { picking = true }.font(LAType.labelStrong).foregroundColor(LAColor.acc).frame(minHeight: 48).padding(.horizontal, 8)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper)
                .overlay(RadialGradient(colors: [glow.opacity(scheme == .dark ? 0.20 : 0.16), .clear], center: UnitPoint(x: 0.18, y: 0.45), startRadius: 0, endRadius: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)))
        )
        .id(tick)
        .confirmationDialog("Nhận lời nhắc đầu ngày", isPresented: $picking, titleVisibility: .visible) {
            ForEach([330, 360, 390, 420, 450, 480, 540, 1200], id: \.self) { m in
                Button(String(format: "%d:%02d", m / 60, m % 60)) {
                    s.remindAt = m; s.remind = true; s.remindPrompted = true; tick += 1
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in DispatchQueue.main.async { s.syncReminders() } }
                }
            }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text("Một thông báo nhẹ: \"Quẻ hôm nay đã sẵn, mời bạn xin quẻ đầu ngày.\" Hôm nào đã xem quẻ thì không nhắc.")
        }
    }
}
