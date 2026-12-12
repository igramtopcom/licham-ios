import SwiftUI
import CoreLocation
import CoreMotion
import LichAmCore

// La bàn phong thủy (CompassHost Android, mockup compass-v3): Đo hướng · Hợp tuổi · Xuất hành.
// Lời và luật ở CompassUi (core, có test đối chiếu Android). Màu nhấn theo nhóm Phong thủy.

private let cGood = LAColor.dyn(0xB3261E, 0xFF8A80)
private let cBad = LAColor.dyn(0x141414, 0xD6CEBE)
private enum PTC {
    static let acc = HubTone.phongThuy.ink
    static let fill = HubTone.phongThuy.fill
    static let line = HubTone.phongThuy.accLine
    static let container = HubTone.phongThuy.container
}

private func dirName(_ i: Int) -> String { BatTrach.shared.DIRECTIONS[i] }
private func dirOf(_ deg: Double) -> Int { Int(BatTrach.shared.directionIndex(deg: Float(deg))) }

// MARK: - cảm biến

/// Hướng đầu máy (độ, 0 = bắc từ, chiều kim đồng hồ), như rememberHeading Android.
/// accuracy: 0 Ổn định, 1 Hơi nhiễu, 2 Cần hiệu chỉnh. CI: qa_heading (độ) đứng yên; qa_compass noisy / medium / tilt / none.
final class HeadingSensor: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var degrees: Double = 0
    @Published var accuracy = 0
    @Published var available = true
    @Published var flat = true
    @Published var ready = false
    private let lm = CLLocationManager()
    private let motion = CMMotionManager()
    private var sx = 0.0, sy = 0.0, have = false
    private var started = false

    static let accuracyLabels = ["Ổn định", "Hơi nhiễu", "Cần hiệu chỉnh"]

    func start() {
        guard !started else { return }
        started = true
        let d = UserDefaults.standard
        let qa = d.string(forKey: "qa_compass")
        if let h = d.string(forKey: "qa_heading").flatMap(Double.init) {
            degrees = h; ready = true
            accuracy = qa == "noisy" ? 2 : qa == "medium" ? 1 : 0
            available = qa != "none"; flat = qa != "tilt"
            return
        }
        if !CLLocationManager.headingAvailable() || qa == "none" {
            available = false; ready = true
            return
        }
        lm.delegate = self
        lm.headingFilter = 0.5
        lm.headingOrientation = .portrait
        lm.startUpdatingHeading()
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 0.2
            motion.startDeviceMotionUpdates(to: .main) { [weak self] m, _ in
                guard let g = m?.gravity else { return }
                let n = sqrt(g.x * g.x + g.y * g.y + g.z * g.z)
                guard n > 0 else { return }
                let tilt = acos(min(1, abs(g.z) / n)) * 180 / .pi
                let f = tilt < 30
                if self?.flat != f { self?.flat = f }
            }
        }
    }

    func stop() {
        guard started else { return }
        started = false
        lm.stopUpdatingHeading()
        motion.stopDeviceMotionUpdates()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
        guard h.headingAccuracy >= 0 || h.magneticHeading >= 0 else { return }
        // Làm mượt trên sin / cos để qua 359° → 0° không giật.
        let a = h.magneticHeading * .pi / 180
        if have { sx = sx * 0.6 + sin(a) * 0.4; sy = sy * 0.6 + cos(a) * 0.4 } else { sx = sin(a); sy = cos(a); have = true }
        var deg = atan2(sx, sy) * 180 / .pi
        if deg < 0 { deg += 360 }
        degrees = deg
        let acc = h.headingAccuracy
        accuracy = acc < 0 ? 2 : acc <= 15 ? 0 : acc <= 30 ? 1 : 2
        if !ready { ready = true }
    }

    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { false }
}

// MARK: - màn chính

struct CompassView: View {
    /// "auto" (có hồ sơ thì Hợp tuổi), "measure", "travel", hoặc "match:<năm âm>:<m|f>:<tên>" (la bàn của một người).
    var start = "auto"
    /// Mở từ "Đo bằng la bàn" của Xem hướng hợp tuổi: khóa xong hiện nút "Dùng hướng … cho nhà", lưu rồi quay về.
    var returnsHouse = false
    /// Mở từ "Đo hướng bếp / giường…" của Xem hướng: mã việc ("bep"…); nút dưới lưu số đo cho việc đó rồi quay về.
    var spotRoom: String? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dts
    @StateObject private var sensor = HeadingSensor()
    @ObservedObject private var profile = ProfileStore.shared
    @ObservedObject private var familyStore = FamilyStore.shared
    @ObservedObject private var huong = HuongPrefs.shared

    @State private var tab = -1
    @State private var ageText = ""
    @State private var ageMale: Bool?
    @State private var ageName: String?
    @State private var ageShown = false
    @State private var prefilled = false
    @State private var locked: Double?
    @State private var lockedAt = ""
    @State private var manualDir: Int?
    @State private var manualDeg: Double?
    @State private var manualOpen = false
    @State private var reads = ""
    @State private var lockMsg: String?
    @State private var samples: [(Date, Double)] = []
    @State private var shown = 0
    @State private var dir: Int?
    @State private var help = false
    @State private var calibrate = false
    @State private var full = false
    @State private var justSaved = false
    @State private var flips = FlipBox()
    /// Ngày xem Xuất hành: "travel:<jd>" (mở từ Chi tiết ngày) hoặc hôm nay.
    private var travelJd: Int32 { start.hasPrefix("travel:") ? (Int32(start.dropFirst(7)) ?? AppZone.todayJd()) : AppZone.todayJd() }
    private let ticker = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    private var ui: CompassUi { CompassUi.shared }
    private var people: [CompassUi.Person] {
        ui.people(selfYear: Int32(profile.birthYear ?? 0), selfFemale: Int32(profile.genderCode), family: familyStore.members)
    }
    private var me: CompassUi.Person? { people.first { $0.own } }
    private var ageYear: Int? { Int(ageText).flatMap { (1900...2100).contains($0) ? $0 : nil } }
    private var person: CompassUi.Person? {
        guard ageShown, let y = ageYear, let m = ageMale else { return nil }
        let same = people.filter { Int($0.lunarYear) == y && $0.male == m }
        return same.first { $0.name == ageName } ?? same.first ?? ui.quick(year: Int32(y), male: m)
    }
    private var curTab: Int { max(0, tab) }
    private var ageForm: Bool { curTab == 1 && person == nil }
    private var noSensor: Bool { !sensor.available }
    private var manual: Bool { noSensor || manualDir != nil || manualDeg != nil }
    private var noDegree: Bool { manual && manualDeg == nil }
    private var live: Double {
        if let m = manualDeg { return m }
        if let m = manualDir { return Double(m) * 45 }
        if let l = locked { return l }
        return sensor.degrees
    }
    private var noisy: Bool { !manual && locked == nil && sensor.accuracy == 2 }
    private var waiting: Bool { !manual && locked == nil && !sensor.ready }
    private var d: Int { manualDir ?? manualDeg.map { dirOf($0) } ?? dir ?? dirOf(live) }
    private var edge: Bool { (!manual || manualDeg != nil) && CompassMath.shared.nearBoundary(heading: Float(live), tolerance: 4) }
    private var fixed: Bool { locked != nil || manualDir != nil || manualDeg != nil }
    private var houseOwner: CompassUi.Person? { curTab == 0 ? (me ?? person) : nil }
    private var travel: CompassUi.Travel { ui.travel(jd: travelJd) }
    private var canSaveHouse: Bool { !returnsHouse && curTab != 2 && !ageForm && fixed }
    private var houseSaved: Bool {
        guard canSaveHouse, let h = huong.house else { return false }
        if let m = manualDir { return h.deg == nil && Int(h.dir) == m }
        guard let sd = h.deg?.floatValue else { return false }
        return Int(h.dir) == dirOf(live) && CompassMath.shared.diff(a: sd, b: Float(live)) < 0.5
    }
    private var floating: Bool { (returnsHouse && fixed) || (canSaveHouse && (!houseSaved || justSaved)) }

    private enum NoticeKind { case tip, warn, lock, zoom }
    private struct Notice { let kind: NoticeKind; let text: String }

    private var notice: Notice {
        if manual { return Notice(kind: .tip, text: "Đang dùng hướng tự nhập") }
        if waiting { return Notice(kind: .tip, text: CompassUi.shared.READING_FIRST) }
        if noisy { return Notice(kind: .warn, text: "La bàn bị nhiễu") }
        if locked != nil { return Notice(kind: .lock, text: "Đã khóa · số đo đứng yên") }
        if edge { return Notice(kind: .tip, text: "Gần ranh giới hai hướng · đo lại ở 2–3 chỗ") }
        if !sensor.flat { return Notice(kind: .tip, text: CompassUi.shared.TILT) }
        if curTab == 0 { return Notice(kind: .tip, text: "Đứng cách cửa 1–2 bước, nhìn ra ngoài") }
        return Notice(kind: .tip, text: "Đầu máy chỉ về hướng cần xem")
    }
    private var sub: String {
        if noDegree { return "Hướng tự nhập" }
        return curTab == 0 ? ui.houseLine(deg: Float(live)) : ui.mountainLine(deg: Float(live))
    }
    private var badge: CompassUi.Badge? {
        let t = travel
        return ui.badgeFor(tab: Int32(curTab), d: Int32(d), deg: Float(live), noisy: noisy, edge: edge, ready: !waiting,
                           p: curTab == 0 ? houseOwner : person, hy: t.hy, tai: t.tai, hac: t.hac)
    }
    private var verdictSlot: Bool { curTab != 0 || houseOwner != nil }
    private var stableDir: Int? { !waiting && !noisy && !edge ? d : nil }
    private var dialCung: String? { curTab == 1 ? person?.cung.name : nil }
    private var marks: [DialMark] {
        guard curTab == 2 else { return [] }
        let t = travel
        var m: [DialMark] = []
        if t.hy >= 0 { m.append(DialMark(dir: Int(t.hy), label: "Hỷ Thần", good: true)) }
        if t.tai >= 0 { m.append(DialMark(dir: Int(t.tai), label: "Tài Thần", good: true)) }
        if t.hac >= 0 { m.append(DialMark(dir: Int(t.hac), label: "Hạc Thần", good: false)) }
        return m
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                header
                ScrollViewReader { proxy in ScrollView {
                    VStack(spacing: 14) { content }
                        .padding(.top, 4)
                        .padding(.bottom, (noSensor || ageForm ? 24 : 110) + (floating ? 72 : 0))
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: manualOpen) { on in
                    if on { DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { withAnimation { proxy.scrollTo("manual", anchor: .top) } } }
                }
                .onAppear {
                    if let at = UserDefaults.standard.string(forKey: "qa_compass_at"), !at.isEmpty {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo(at, anchor: .top) }
                    }
                } }
            }
            if !noSensor && !ageForm { bottomBar }
            if floating && lockMsg == nil { floatingAction.padding(.bottom, noSensor || ageForm ? 16 : 96) }
            if let m = lockMsg {
                Text(m).font(LAType.secondaryStrong).foregroundColor(LAColor.paper).multilineTextAlignment(.center)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 20).fill(LAColor.ink.opacity(0.9)))
                    .padding(.horizontal, 24).padding(.bottom, 96)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if full { fullView.transition(.opacity) }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, HubTone.phongThuy.tone)
        .toolbar(.hidden, for: .navigationBar)
        // Thanh Khóa hướng nằm ở đáy như Android: ẩn thanh tab của app khi đang ở la bàn.
        .onAppear { TabBarState.shared.hidden = true; begin() }
        .onDisappear { TabBarState.shared.hidden = false; sensor.stop(); UIApplication.shared.isIdleTimerDisabled = false }
        .onReceive(ticker) { _ in tick() }
        .onChange(of: full) { f in UIApplication.shared.isIdleTimerDisabled = f }
        .onChange(of: lockMsg) { m in
            if m != nil { DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { if lockMsg == m { lockMsg = nil } } }
        }
        .onChange(of: justSaved) { j in
            if j { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { justSaved = false } }
        }
        .sheet(isPresented: $help) { CompassHelpSheet { help = false; manualOpen = true } }
        .sheet(isPresented: $calibrate) { CompassCalibrateSheet(accuracy: sensor.accuracy) }
    }

    private func begin() {
        sensor.start()
        if tab < 0 {
            let s = UserDefaults.standard.string(forKey: "qa_compass_tab") ?? start
            tab = s.hasPrefix("travel") ? 2 : s == "measure" ? 0 : s.hasPrefix("match") ? 1 : (me != nil ? 1 : 0)
        }
        guard !prefilled else { return }
        prefilled = true
        if start.hasPrefix("match:") {
            // Từ Xem hướng hợp tuổi: đủ năm và giới tính thì mở thẳng la bàn của người đó, thiếu thì mở form điền sẵn.
            let a = start.split(separator: ":", maxSplits: 3, omittingEmptySubsequences: false).map(String.init)
            if a.count > 1, let y = Int(a[1]) { ageText = String(y) }
            if a.count > 2 { ageMale = a[2] == "m" ? true : a[2] == "f" ? false : nil }
            ageName = a.count > 3 && !a[3].isEmpty ? a[3] : nil
            ageShown = ageYear != nil && ageMale != nil
        } else if let m = me {
            ageText = String(m.lunarYear); ageMale = m.male; ageName = m.name
            if start == "auto" { ageShown = true }
        }
    }

    /// Số to cập nhật 4 lần / giây (bỏ dao động dưới 1°); hướng có trễ 2° quanh ranh giới, gõ nhẹ khi sang hướng mới; giữ ~1 giây mẫu để khóa.
    private func tick() {
        let now = Date()
        if sensor.ready && !manual && locked == nil {
            samples.append((now, sensor.degrees))
            samples.removeAll { now.timeIntervalSince($0.0) > 1 }
        }
        let v = Int(live.rounded()) % 360
        if fixed || CompassMath.shared.diff(a: Float(v), b: Float(shown)) >= 1 { shown = v }
        let nd = manualDir ?? manualDeg.map { dirOf($0) } ?? Int(CompassMath.shared.stickyDirection(heading: Float(live), current: dir.map { KotlinInt(int: Int32($0)) }, margin: 2))
        if nd != dir {
            if dir != nil && !manual && locked == nil { UISelectionFeedbackGenerator().selectionChanged() }
            dir = nd
        }
    }

    private func toggleLock() {
        if manualDir != nil || manualDeg != nil { manualDir = nil; manualDeg = nil; manualOpen = false; return }
        if locked != nil { locked = nil; lockMsg = nil; return }
        if waiting { lockMsg = "Đang đọc la bàn, chờ chút rồi bấm lại"; return }
        let l = CompassMath.shared.lockFrom(samples: samples.map { KotlinFloat(float: Float($0.1)) })
        guard let l, l.spread <= 4 else { lockMsg = "Giữ máy yên thêm chút rồi bấm lại"; return }
        locked = Double(l.heading)
        reads = ui.addRead(s: reads, deg: l.heading)
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        lockedAt = String(format: "Khóa lúc %d:%02d", c.hour ?? 0, c.minute ?? 0)
        lockMsg = nil
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    // MARK: phần thân

    @ViewBuilder private var content: some View {
        DetailSegmented(options: ui.MODES, selected: Binding(get: { curTab }, set: { tab = $0 })).padding(.horizontal, 16)
        if ageForm {
            CompassAgeForm(people: people, yearText: $ageText, male: $ageMale, picked: $ageName) { ageShown = true }
                .padding(.horizontal, 16)
        }
        if curTab == 1, let p = person {
            personBar(p).padding(.horizontal, 16)
        }
        if !ageForm && noSensor && manualDir == nil && manualDeg == nil { noSensorHead }
        if !ageForm && (!noSensor || manualDir != nil || manualDeg != nil) {
            reading
            if !manual {
                ZStack {
                    Text("Hướng đầu máy").font(LAType.label).foregroundColor(LAColor.ink3)
                    HStack {
                        Spacer()
                        zoomButton
                    }
                }
                .padding(.horizontal, 16).frame(height: 48)
                CompassDial(heading: live, mode: curTab, cung: dialCung, marks: marks, neutral: edge || noisy || waiting, noisy: noisy, flips: flips)
                    .aspectRatio(1, contentMode: .fit)
                    .padding(.horizontal, 16)
                if curTab != 0 { CompassLegend(travel: curTab == 2) }
            }
        }
        if houseSaved && !justSaved, let h = huong.house {
            savedLink(ui.savedHouseLine(dir: h.dir)).padding(.horizontal, 16)
        }
        if !ageForm && curTab != 2 && !manual, let log = ui.readLog(s: reads) {
            readsCard(log).padding(.horizontal, 16)
        }
        if !ageForm && (noSensor || manualOpen || manualDir != nil || manualDeg != nil) {
            CompassManualPicker(selected: manualDir, deg: manualDeg, cung: (curTab == 1 ? person : houseOwner)?.cung.name,
                                onPickDir: { manualDir = $0; manualDeg = nil }, onPickDeg: { manualDeg = $0; manualDir = nil })
                .padding(.horizontal, 16).id("manual")
            if !noSensor {
                Button { manualDir = nil; manualDeg = nil; manualOpen = false } label: {
                    Text("Dùng lại la bàn của máy").font(LAType.secondaryStrong).foregroundColor(PTC.acc).frame(minHeight: 48)
                }
                .buttonStyle(.plain).padding(.horizontal, 16).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        switch curTab {
        case 0:
            if let o = houseOwner, let sd = stableDir, let lines = ui.notGoodAdvice(p: o, dir: Int32(sd), door: true) {
                CompassAdvice(p: o, lines: lines, title: true).compassCard().padding(.horizontal, 16)
            }
            howCard.padding(.horizontal, 16)
        case 1:
            if let p = person { eightCard(p).padding(.horizontal, 16).id("eight") }
        default:
            travelCard.padding(.horizontal, 16)
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            roundButton("chevron.left", "Quay lại") { dismiss() }
            Text("La bàn phong thủy").font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1)
                .frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
            roundButton("info.circle", "Cách dùng") { help = true }
        }
        .padding(.horizontal, 8).frame(minHeight: 60)
    }

    private func roundButton(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 19, weight: .semibold)).foregroundColor(LAColor.acc)
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }

    // MARK: số đo

    private var reading: some View {
        let numCol = noisy ? LAColor.ink3 : LAColor.ink
        return VStack(spacing: 6) {
            HStack(alignment: .center, spacing: 10) {
                if !noDegree { Text("\(noisy ? "≈" : "")\(shown)°").font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (42), relativeTo: .largeTitle)).foregroundColor(numCol) }
                Text(dirName(d)).font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (28), relativeTo: .title)).foregroundColor(numCol)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(dirName(d)), \(shown) độ" + (locked != nil && !noDegree ? ", đã khóa" : ""))
            Text(sub).font(LAType.body).foregroundColor(LAColor.ink2).multilineTextAlignment(.center).lineLimit(2)
                .frame(minHeight: verdictSlot && curTab != 0 ? 22 : 44)
            if verdictSlot {
                ZStack { if let b = badge { CompassBadge(badge: b) } }
                    .frame(minHeight: dts >= .xLarge ? 62 : 38)
            }
            noticeStrip(notice)
        }
        .padding(.horizontal, 16)
    }

    private func noticeStrip(_ n: Notice) -> some View {
        let warn = n.kind == .warn
        let col: Color = n.kind == .lock ? PTC.acc : warn ? LAColor.ink : LAColor.ink2
        let icon: String = {
            switch n.kind {
            case .warn: return "exclamationmark.triangle"
            case .lock: return "lock"
            case .zoom: return "arrow.up.left.and.arrow.down.right"
            case .tip: return "iphone"
            }
        }()
        return HStack(spacing: 8) {
            if !warn { Spacer(minLength: 0) }
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundColor(col)
            Text(n.text).font(warn || n.kind == .lock ? LAType.secondaryStrong : LAType.secondary).foregroundColor(col)
                .lineLimit(dts >= .xLarge ? 2 : 1)
            Spacer(minLength: 0)
            if warn {
                Button { calibrate = true } label: {
                    Text("Hiệu chỉnh").font(LAType.secondaryStrong).foregroundColor(PTC.acc)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Capsule().fill(LAColor.paper)).overlay(Capsule().strokeBorder(PTC.line, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.leading, 14).padding(.trailing, warn ? 4 : 14)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 24).fill(warn ? LAColor.gold.opacity(scheme == .dark ? 0.18 : 0.16) : LAColor.paper2))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(warn ? LAColor.goldEdge.opacity(0.5) : Color.clear, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private var zoomButton: some View {
        Button { full = true } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 15, weight: .semibold))
                if dts < .xxLarge { Text("Phóng to").font(LAType.secondaryStrong) }
            }
            .foregroundColor(PTC.acc)
            .padding(.horizontal, dts < .xxLarge ? 14 : 0)
            .frame(minWidth: 48, minHeight: 48)
            .background(Capsule().fill(LAColor.paper)).overlay(Capsule().strokeBorder(PTC.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Phóng to la bàn")
    }

    private var noSensorHead: some View {
        VStack(spacing: 8) {
            Image(systemName: "safari").font(.system(size: 40)).foregroundColor(LAColor.ink3)
            Text("Máy này không có la bàn bên trong").font(LAType.title).foregroundColor(LAColor.ink).multilineTextAlignment(.center)
            Text("Máy thiếu cảm biến từ trường. Nếu đã đo bằng la bàn thật hoặc máy khác, chọn hướng đó bên dưới.")
                .font(LAType.body).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
    }

    // MARK: thanh dưới, nút nổi

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Rectangle().fill(LAColor.line).frame(height: 1)
            HStack(spacing: 14) {
                Button(action: toggleLock) {
                    HStack(spacing: 8) {
                        Image(systemName: fixed ? "lock.open" : "lock").font(.system(size: 18, weight: .semibold))
                        Text(fixed ? "Mở khóa" : "Khóa hướng").font(LAType.emphasis)
                    }
                    .foregroundColor(fixed ? PTC.acc : .white)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Capsule().fill(fixed ? LAColor.paper : PTC.fill))
                    .overlay(Capsule().strokeBorder(fixed ? PTC.line : Color.clear, lineWidth: 1.5))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                VStack(alignment: .leading, spacing: 2) {
                    Text(fixed ? (manualDir != nil || manualDeg != nil ? "Hướng tự nhập" : lockedAt) : "La bàn").font(LAType.label).foregroundColor(LAColor.ink3)
                    if !fixed {
                        HStack(spacing: 6) {
                            Circle().fill(accuracyColor(sensor.accuracy)).frame(width: 10, height: 10)
                            Text(HeadingSensor.accuracyLabels[sensor.accuracy]).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        }
                    }
                }
                .fixedSize()
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
        }
        .background(LAColor.paper.ignoresSafeArea(edges: .bottom))
    }

    @ViewBuilder private var floatingAction: some View {
        let savedDir = manualDir ?? dirOf(live)
        Group {
            if let code = spotRoom, let room = HuongUi.shared.ROOMS.first(where: { $0.code == code }) {
                VStack(spacing: 8) {
                    Text(HuongWallsKt.measureLine(room: room, heading: Float(live))).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        .multilineTextAlignment(.center).padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(LAColor.paper))
                    primary("Dùng số đo này cho \(HuongUi.shared.noun(r: room))") { saveSpot(room); dismiss() }
                }
            } else if returnsHouse {
                primary("Dùng hướng \(dirName(d)) cho nhà") { saveHouse(savedDir); dismiss() }
            } else if houseSaved {
                savedLink(ui.savedHouseLine(dir: Int32(savedDir)))
            } else {
                primary("Lưu làm hướng nhà (\(dirName(savedDir)))") {
                    saveHouse(savedDir)
                    justSaved = true
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }
            }
        }
        .padding(.horizontal, 16)
    }

    /// Số đo tại chỗ của bếp, giường…: hướng của chính món đồ (đổi từ hướng đầu máy theo cách đo của việc đó).
    private func saveSpot(_ room: HuongHopTuoi.Room) {
        let c = AppZone.calendar.dateComponents([.hour, .minute], from: Date())
        let time = String(format: "%d:%02d", c.hour ?? 0, c.minute ?? 0)
        let deg = HuongHopTuoi.shared.dirFromHeading(room: room, heading: BatTrach.shared.normalize(deg: Float(live)))
        HuongPrefs.shared.setSpot(room.code, HuongStore.Spot(deg: deg, jd: KotlinInt(int: AppZone.todayJd()), time: time))
    }

    /// Hướng nhà để lưu (nhập theo 8 hướng thì không có số độ).
    private func saveHouse(_ savedDir: Int) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let time = String(format: "%d:%02d", c.hour ?? 0, c.minute ?? 0)
        huong.house = manualDir != nil
            ? HuongStore.House(dir: Int32(savedDir), deg: nil, jd: KotlinInt(int: AppZone.todayJd()), time: time)
            : HuongStore.House(dir: Int32(savedDir), deg: KotlinFloat(float: BatTrach.shared.normalize(deg: Float(live))), jd: KotlinInt(int: AppZone.todayJd()), time: time)
    }

    private func primary(_ text: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(.white).multilineTextAlignment(.center)
                .padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 52)
                .background(Capsule().fill(PTC.fill))
                .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
    }

    private func savedLink(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark").font(.system(size: 16, weight: .bold))
            Text(text).font(LAType.bodyStrong).multilineTextAlignment(.center)
        }
        .foregroundColor(PTC.acc)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(Capsule().fill(LAColor.paper)).overlay(Capsule().strokeBorder(PTC.line, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }

    // MARK: thẻ

    private func personBar(_ p: CompassUi.Person) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(p.barTitle).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                Text("\(p.male ? "Nam" : "Nữ") · cung \(p.cung.name)").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button { ageShown = false } label: {
                Text("Đổi tuổi").font(LAType.secondaryStrong).foregroundColor(PTC.acc).lineLimit(1)
                    .padding(.horizontal, 14).frame(minHeight: 48)
                    .background(Capsule().fill(LAColor.paper)).overlay(Capsule().strokeBorder(PTC.line, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 16).padding(.trailing, 6).padding(.vertical, 6)
        .frame(minHeight: 60)
        .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(LAColor.line, lineWidth: 1))
    }

    private var spotR: HuongHopTuoi.Room? { spotRoom.flatMap { c in HuongUi.shared.ROOMS.first { $0.code == c } } }

    private var howCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(spotR.map { "Đo hướng \(HuongUi.shared.noun(r: $0))" } ?? "Đo hướng nhà").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if let r = spotR { Text(HuongWallsKt.measureTip(room: r)).font(LAType.secondaryStrong).foregroundColor(PTC.acc) }
            ForEach(Array((spotR.map { HuongWallsKt.measureSteps(room: $0) } ?? ui.HOW_STEPS).enumerated()), id: \.offset) { i, s in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(LAType.secondaryStrong).foregroundColor(PTC.acc)
                        .frame(width: 26, height: 26).background(Circle().fill(PTC.container))
                    Text(s).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
            if spotR == nil { Text("Căn hộ chung cư: thường lấy hướng cửa chính căn hộ. Nếu nhiễu, ra hành lang, đứng cách cửa 2–3 m, quay mặt theo chiều từ trong nhà nhìn ra rồi đo. Có nơi lấy hướng ban công, tùy nhà.")
                .font(LAType.secondary).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
            Text("Số đo theo bắc từ, giống la bàn của thầy phong thủy.").font(LAType.secondary).foregroundColor(LAColor.ink3)
            if !(noSensor || manual || manualOpen) {
                Button { manualOpen = true } label: {
                    HStack(spacing: 8) {
                        Text("Đã có số đo của thầy? Nhập số độ hoặc sơn").font(LAType.secondaryStrong).foregroundColor(PTC.acc)
                            .frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                        Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(PTC.acc)
                    }
                    .frame(minHeight: 48).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .compassCard()
    }

    private func eightCard(_ p: CompassUi.Person) -> some View {
        let rows = ui.eight(p: p)
        let active = stableDir
        return VStack(alignment: .leading, spacing: 4) {
            Text("8 hướng của \(p.who)").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Cung \(p.cung.name) · \(p.cung.group). Hướng nhà, cửa chính xét theo tuổi chủ nhà (người trụ cột).")
                .font(LAType.secondary).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            ForEach(0..<2, id: \.self) { g in
                let title = g == 0 ? "Hướng tốt" : "Chưa hợp"
                let list = g == 0 ? Array(rows.prefix(4)) : Array(rows.dropFirst(4))
                Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.top, 6)
                ForEach(list, id: \.dir) { r in
                    let act = Int(r.dir) == active
                    HStack(spacing: 10) {
                        Text(r.name).font(LAType.bodyStrong).foregroundColor(LAColor.ink).frame(width: dts >= .xLarge ? 108 : 96, alignment: .leading)
                        VStack(alignment: .leading, spacing: 0) {
                            (Text(r.star).foregroundColor(r.good ? cGood : cBad)
                             + (act ? Text(" · đang chỉ").foregroundColor(PTC.acc) : Text("")))
                                .font(LAType.bodyStrong)
                            Text(r.meaning).font(LAType.secondary).foregroundColor(LAColor.ink3)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6).frame(minHeight: 52)
                    .background(RoundedRectangle(cornerRadius: 12).fill(act ? LAColor.paper2 : Color.clear))
                    .accessibilityElement(children: .combine)
                }
            }
            Text("Nhà, cửa chính, bàn thờ: quay về hướng tốt của chủ nhà. Đầu giường, bàn làm việc: quay về hướng tốt theo tuổi từng người. Bếp: đặt ở góc chưa hợp, hướng bếp (sau lưng người đứng nấu) quay về hướng tốt. Cách tính hướng bếp mỗi nơi một khác, tùy nhà.")
                .font(LAType.secondary).foregroundColor(LAColor.ink3).padding(.top, 6).fixedSize(horizontal: false, vertical: true)
            if let a = active, let advice = ui.notGoodAdvice(p: p, dir: Int32(a), door: false) {
                CompassAdvice(p: p, lines: advice, title: false)
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2)).padding(.top, 8)
            } else if !p.own {
                Text("Hướng nhà chưa hợp tuổi \(p.ageWho) cũng không sao: chọn hướng giường, bàn làm việc theo 4 hướng tốt của \(p.who).")
                    .font(LAType.secondary).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
            NavigationLink(value: "huong:nha") {
                HStack(spacing: 8) {
                    Image(systemName: "house").font(.system(size: 17, weight: .semibold))
                    Text("Cách đặt nhà, bếp, giường theo tuổi").font(LAType.bodyStrong).frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold))
                }
                .foregroundColor(PTC.acc).frame(minHeight: 52).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .compassCard()
    }

    private func readsCard(_ log: CompassUi.ReadLog) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                if log.agree == 1 { Image(systemName: "checkmark").font(.system(size: 17, weight: .bold)).foregroundColor(PTC.acc) }
                if log.agree == 2 { Image(systemName: "exclamationmark.triangle").font(.system(size: 17, weight: .semibold)).foregroundColor(LAColor.ink) }
                Text("Các lần đo").font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            }
            Text(log.text).font(LAType.body).foregroundColor(log.agree == 1 ? PTC.acc : log.agree == 2 ? LAColor.ink : LAColor.ink2)
                .fixedSize(horizontal: false, vertical: true)
            if log.agree != 0 {
                Button { reads = "" } label: {
                    Text("Đo lại từ đầu").font(LAType.secondaryStrong).foregroundColor(PTC.acc).frame(minHeight: 48)
                }
                .buttonStyle(.plain)
            }
        }
        .compassCard()
    }

    private var travelCard: some View {
        let t = travel
        let today = AppZone.todayJd()
        return VStack(alignment: .leading, spacing: 8) {
            Text("Hướng xuất hành").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(ui.travelHead(jd: travelJd, today: today, canChi: t.canChi)).font(LAType.secondary).foregroundColor(LAColor.ink2)
            travelRow("Hỷ Thần", t.hy >= 0 ? ui.travelDir(i: t.hy) : "chưa rõ", "may mắn", true)
            travelRow("Tài Thần", t.tai >= 0 ? ui.travelDir(i: t.tai) : "chưa rõ", "tài lộc", true)
            if t.hac >= 0 {
                travelRow("Hạc Thần", ui.travelDir(i: t.hac), "nên tránh", false)
            } else {
                Text("Hạc Thần lên trời, \(travelJd == today ? "hôm nay" : "ngày này") không kiêng hướng nào.").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            if let n = t.note { Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            Text("Bước ra khỏi nhà theo hướng tốt rồi mới rẽ đi đường mình cần.").font(LAType.secondary).foregroundColor(LAColor.ink3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .compassCard()
    }

    private func travelRow(_ god: String, _ dir: String, _ note: String, _ good: Bool) -> some View {
        HStack(spacing: 10) {
            Text(god).font(LAType.bodyStrong).foregroundColor(LAColor.ink).lineLimit(1).fixedSize()
            Text(dir).font(LAType.bodyStrong).foregroundColor(good ? cGood : cBad).frame(maxWidth: .infinity, alignment: .trailing)
            Text(note).font(LAType.secondary).foregroundColor(LAColor.ink2).frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 52)
        .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(good ? Color.clear : cBad.opacity(0.35), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    // MARK: toàn màn hình

    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    private var fullView: some View {
        let numCol = noisy ? LAColor.ink3 : LAColor.ink
        let scale = min(3, max(1, zoom * pinch))
        let n: Notice = (notice.kind != .tip || notice.text == ui.TILT) ? notice
            : scale > 1.01 ? Notice(kind: .zoom, text: "Đang phóng to · chạm 2 lần về cỡ cũ") : Notice(kind: .zoom, text: "Chụm 2 ngón để phóng to")
        return VStack(spacing: 8) {
            HStack {
                Button { full = false; zoom = 1 } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.down.right.and.arrow.up.left").font(.system(size: 15, weight: .semibold))
                        Text("Thu nhỏ").font(LAType.secondaryStrong)
                    }
                    .foregroundColor(LAColor.ink).padding(.horizontal, 16).frame(minHeight: 48)
                    .background(Capsule().fill(LAColor.paper)).overlay(Capsule().strokeBorder(LAColor.control, lineWidth: 1.5))
                }
                .buttonStyle(.plain).accessibilityLabel("Thu nhỏ la bàn")
                Spacer()
            }
            .padding(.leading, 12).padding(.top, 8)
            HStack(spacing: 8) {
                Text("\(noisy ? "≈" : "")\(shown)°").font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (32), relativeTo: .largeTitle))
                Text(dirName(d)).font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (22), relativeTo: .title))
            }
            .foregroundColor(numCol).lineLimit(1)
            VStack(spacing: 4) {
                Text(curTab == 1 && person != nil ? "\(sub) · xem cho \(person!.who)" : houseOwner != nil && !manual ? ui.mountainLine(deg: Float(live)) : sub)
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.center).lineLimit(verdictSlot ? 1 : 2)
                if verdictSlot, let b = badge { CompassBadge(badge: b) }
            }
            .padding(.horizontal, 16).frame(minHeight: 62)
            GeometryReader { g in
                CompassDial(heading: live, mode: curTab, cung: dialCung, marks: marks, neutral: edge || noisy || waiting, noisy: noisy, flips: flips)
                    .padding(4)
                    .frame(width: g.size.width, height: g.size.height)
                    .scaleEffect(scale)
                    .clipped()
                    .contentShape(Rectangle())
                    .gesture(MagnificationGesture().updating($pinch) { v, s, _ in s = v }.onEnded { v in zoom = min(3, max(1, zoom * v)) })
                    .onTapGesture(count: 2) { withAnimation { zoom = 1 } }
            }
            if curTab != 0 { CompassLegend(travel: curTab == 2) }
            noticeStrip(n).padding(.horizontal, 16)
        }
        .padding(.bottom, 92)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LAColor.bg.ignoresSafeArea())
    }

    private func accuracyColor(_ a: Int) -> Color {
        a == 0 ? Color(hex: 0x2E9E5B) : a == 1 ? LAColor.gold : LAColor.scoreBad
    }
}

/// Trạng thái lật chữ chạy theo vòng (giữ qua các lần vẽ, có trễ ±10°).
final class FlipBox { var flags = [Bool](repeating: false, count: 36) }

private extension View {
    /// Thẻ phụ (SectionCard Android).
    func compassCard() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper))
            .shadow(color: Color(hex: 0x5A4632).opacity(0.06), radius: 8, x: 0, y: 2)
    }
}

private struct CompassBadge: View {
    let badge: CompassUi.Badge
    var body: some View {
        let (fg, bg): (Color, Color) = badge.tone == 0 ? (cGood, cGood.opacity(0.12)) : badge.tone == 1 ? (cBad, cBad.opacity(0.10)) : (LAColor.ink, LAColor.paper2)
        Text(badge.text).font(LAType.bodyStrong).foregroundColor(fg).multilineTextAlignment(.center)
            .padding(.horizontal, 16).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 18).fill(bg))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(badge.tone == 2 ? LAColor.line : Color.clear, lineWidth: 1))
    }
}

private struct CompassLegend: View {
    let travel: Bool
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 6) {
                Circle().fill(cGood).frame(width: 12, height: 12)
                Text(travel ? "Đỏ: nên đi" : "Đỏ: tốt (cát)").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            HStack(spacing: 6) {
                Circle().fill(scheme == .dark ? Color.black.opacity(0.7) : Color(hex: 0x1A1A1A).opacity(0.45))
                    .overlay(Circle().strokeBorder(LAColor.ink3, lineWidth: 1)).frame(width: 12, height: 12)
                Text(travel ? "Xám: nên tránh" : "Xám: chưa hợp (hung)").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }
}

private struct CompassAdvice: View {
    let p: CompassUi.Person
    let lines: [String]
    let title: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: title ? 8 : 6) {
            Text(title ? "Cửa chưa hợp tuổi \(p.ageWho) thì sao?" : "Hướng này chưa hợp tuổi \(p.ageWho) thì sao?")
                .font(title ? LAType.title : LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            ForEach(Array(lines.dropLast().enumerated()), id: \.offset) { _, l in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•").font(LAType.body).foregroundColor(LAColor.ink2)
                    Text(l).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
            if let last = lines.last { Text(last).font(LAType.secondary).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

// MARK: - nhập tuổi

private struct CompassAgeForm: View {
    let people: [CompassUi.Person]
    @Binding var yearText: String
    @Binding var male: Bool?
    @Binding var picked: String?
    let onShow: () -> Void

    var body: some View {
        let ly = Int(yearText).flatMap { (1900...2100).contains($0) ? $0 : nil }
        let can = ly != nil && male != nil
        VStack(alignment: .leading, spacing: 10) {
            Text("Xem hướng theo tuổi").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Nhập năm sinh âm lịch và giới tính của người cần xem. Xem hướng nhà thì lấy tuổi chủ nhà.")
                .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if !people.isEmpty {
                Text("Chọn nhanh").font(LAType.bodyStrong).foregroundColor(LAColor.ink2)
                CompassFlow(spacing: 8) {
                    ForEach(Array(people.enumerated()), id: \.offset) { _, p in
                        let on = ly == Int(p.lunarYear) && male == p.male && (picked == nil || picked == p.name)
                        Button { yearText = String(p.lunarYear); male = p.male; picked = p.name } label: {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(p.name).font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink)
                                Text("\(String(p.lunarYear)) · \(p.male ? "Nam" : "Nữ")").font(LAType.label).foregroundColor(on ? Color.white.opacity(0.88) : LAColor.ink2)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: 52)
                            .background(Capsule().fill(on ? PTC.fill : LAColor.paper))
                            .overlay(Capsule().strokeBorder(on ? PTC.fill : PTC.line, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
                    }
                }
            }
            Text("Năm sinh âm lịch").font(LAType.bodyStrong).foregroundColor(LAColor.ink2)
            HStack {
                TextField("VD: 1990", text: $yearText).keyboardType(.numberPad).font(LAType.body).foregroundColor(LAColor.ink)
                    .onChange(of: yearText) { v in
                        let f = String(v.filter(\.isNumber).prefix(4))
                        if f != v { yearText = f }
                    }
                if let y = ly { Text(CompassUi.shared.yearLabel(year: Int32(y))).font(LAType.secondaryStrong).foregroundColor(LAColor.ink2) }
            }
            .padding(.horizontal, 14).frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(LAColor.line, lineWidth: 1))
            Text("Sinh tháng 1, tháng 2 dương lịch mà chưa qua Tết thì lấy năm trước.").font(LAType.secondary).foregroundColor(LAColor.ink3)
            Text("Giới tính").font(LAType.bodyStrong).foregroundColor(LAColor.ink2)
            DetailSegmented(options: ["Nam", "Nữ"], selected: Binding(get: { male == true ? 0 : male == false ? 1 : -1 }, set: { male = $0 == 0; picked = nil }))
            if let y = ly, let m = male {
                let cp = PersonalFacts.shared.cungPhi(lunarYear: Int32(y), male: m)
                (Text("Tuổi ") + Text("\(CompassUi.shared.yearLabel(year: Int32(y))) \(String(y))").font(LAType.bodyStrong)
                 + Text(" · cung ") + Text(cp.name).font(LAType.bodyStrong) + Text(" · \(cp.group)"))
                    .font(LAType.body).foregroundColor(LAColor.ink)
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            } else {
                Text("Nhập năm sinh âm lịch và chọn Nam / Nữ").font(LAType.label).foregroundColor(LAColor.ink3)
            }
            Button { if can { onShow() } } label: {
                Text("Xem la bàn theo tuổi").font(LAType.bodyStrong).foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(PTC.fill))
            }
            .buttonStyle(.plain).opacity(can ? 1 : 0.5)
        }
        .compassCard()
    }
}

// MARK: - nhập hướng tay

private struct CompassManualPicker: View {
    let selected: Int?
    let deg: Double?
    let cung: String?
    let onPickDir: (Int) -> Void
    let onPickDeg: (Double?) -> Void
    @State private var way = 0
    @State private var text = ""
    @State private var inited = false
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let ui = CompassUi.shared
        VStack(alignment: .leading, spacing: 10) {
            Text("Nhập hướng đã đo").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            DetailSegmented(options: ["Số độ", "24 sơn", "8 hướng"], selected: $way)
            switch way {
            case 0:
                let v = ui.parseDegrees(text: text)
                HStack {
                    TextField("VD: 225", text: $text).keyboardType(.decimalPad).font(LAType.body).foregroundColor(LAColor.ink)
                        .onChange(of: text) { t in
                            let f = String(t.filter { $0.isNumber || $0 == "," || $0 == "." }.prefix(5))
                            if f != t { text = f; return }
                            let p = ui.parseDegrees(text: f)
                            onPickDeg(p >= 0 ? Double(p) : nil)
                        }
                    Text("độ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2)
                }
                .padding(.horizontal, 14).frame(minHeight: 52)
                .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(LAColor.line, lineWidth: 1))
                Text(v >= 0 ? "\(Int(v.rounded()) % 360)° · \(ui.mountainLine(deg: v))" : text.isEmpty ? "Đọc số độ trên la kinh của thầy rồi nhập vào, vd 225." : "Nhập số từ 0 đến 359")
                    .font(LAType.secondary).foregroundColor(v >= 0 ? LAColor.ink : LAColor.ink3)
            case 1:
                ForEach(0..<8, id: \.self) { d in
                    HStack(spacing: 6) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(dirName(d)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            if let c = cung { let st = ui.star(cung: c, d: Int32(d)); Text(st.label).font(LAType.label).foregroundColor(st.good ? cGood : cBad) }
                        }
                        .frame(width: dts >= .xLarge ? 104 : 92, alignment: .leading)
                        ForEach(ui.mountainsOf(d: Int32(d)).map { Int($0.int32Value) }, id: \.self) { m in
                            let md = Double(ui.mountainDeg(s: Int32(m)))
                            let on = selected == nil && deg != nil && CompassMath.shared.diff(a: Float(deg!), b: Float(md)) < 0.01
                            Button { onPickDeg(md) } label: {
                                VStack(spacing: 0) {
                                    Text(BatTrach.shared.MOUNTAINS[m]).font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink).lineLimit(1)
                                    Text("\(Int(md))°").font(LAType.label).foregroundColor(on ? .white : LAColor.ink2).lineLimit(1)
                                }
                                .padding(.vertical, 4).frame(maxWidth: .infinity, minHeight: 52)
                                .background(RoundedRectangle(cornerRadius: 14).fill(on ? PTC.fill : LAColor.paper))
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(on ? PTC.fill : LAColor.line, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
                        }
                    }
                }
                Text("Chọn sơn thì app lấy độ giữa của sơn đó (mỗi sơn rộng 15°).").font(LAType.secondary).foregroundColor(LAColor.ink3)
            default:
                ForEach([[7, 0, 1], [6, -1, 2], [5, 4, 3]], id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(row, id: \.self) { d in
                            if d < 0 {
                                Image(systemName: "safari").font(.system(size: 26)).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity, minHeight: 64)
                            } else {
                                let on = d == selected
                                Button { onPickDir(d) } label: {
                                    VStack(spacing: 0) {
                                        Text(dirName(d)).font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink).multilineTextAlignment(.center)
                                        if let c = cung { let st = ui.star(cung: c, d: Int32(d)); Text(st.label).font(LAType.labelStrong).foregroundColor(on ? .white : st.good ? cGood : cBad) }
                                    }
                                    .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 64)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(on ? PTC.fill : LAColor.paper))
                                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(on ? PTC.fill : LAColor.line, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
                            }
                        }
                    }
                }
                Text("Chọn 8 hướng thì không có số độ; có số độ thì nhập ở mục Số độ cho chính xác.").font(LAType.secondary).foregroundColor(LAColor.ink3)
            }
            Text(cung != nil ? "Tốt / chưa hợp theo tuổi đang xem ở trên." : "Chọn tab Hợp tuổi để xem tốt / chưa hợp theo tuổi.").font(LAType.secondary).foregroundColor(LAColor.ink3)
        }
        .compassCard()
        .onAppear {
            guard !inited else { return }
            inited = true
            way = selected != nil ? 2 : 0
            if let v = deg { text = v.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(v)) : String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",") }
        }
    }
}

// MARK: - bảng phụ

private struct CompassHelpSheet: View {
    let onManual: () -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Hướng nhà là hướng cửa chính nhìn ra.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    ForEach(Array(CompassUi.shared.HOW_STEPS.enumerated()), id: \.offset) { i, s in
                        Text("\(i + 1). \(s)").font(LAType.body).foregroundColor(LAColor.ink)
                    }
                    Text("App xem theo cách phổ biến: hướng nhà (hướng cửa chính nhìn ra) nằm trong 4 hướng tốt của chủ nhà.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    Text("Có thầy xét theo hướng lưng nhà (tọa), kết quả có thể khác, tùy nhà.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    Text("Gần ranh giới hai hướng, hoặc khi la bàn bị nhiễu, app không kết luận tốt / chưa hợp: hãy đo lại ở 2–3 chỗ.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    Button(action: onManual) {
                        Text("Nhập hướng đã đo bằng la bàn khác").font(LAType.secondaryStrong).foregroundColor(PTC.acc).frame(minHeight: 48)
                    }
                    .buttonStyle(.plain)
                }
                .padding(20).fixedSize(horizontal: false, vertical: true)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Cách dùng la bàn").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Đã hiểu") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct CompassCalibrateSheet: View {
    let accuracy: Int
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Làm khi la bàn báo nhiễu hoặc số đo nhảy lung tung.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    Canvas { ctx, size in
                        let cx = size.width / 2, cy = size.height / 2
                        var p = Path()
                        p.move(to: CGPoint(x: cx, y: cy))
                        p.addCurve(to: CGPoint(x: cx - 90, y: cy), control1: CGPoint(x: cx - 40, y: cy - 45), control2: CGPoint(x: cx - 90, y: cy - 20))
                        p.addCurve(to: CGPoint(x: cx, y: cy), control1: CGPoint(x: cx - 90, y: cy + 20), control2: CGPoint(x: cx - 40, y: cy + 45))
                        p.addCurve(to: CGPoint(x: cx + 90, y: cy), control1: CGPoint(x: cx + 40, y: cy - 45), control2: CGPoint(x: cx + 90, y: cy - 20))
                        p.addCurve(to: CGPoint(x: cx, y: cy), control1: CGPoint(x: cx + 90, y: cy + 20), control2: CGPoint(x: cx + 40, y: cy + 45))
                        ctx.stroke(p, with: .color(PTC.acc), style: StrokeStyle(lineWidth: 3, dash: [7, 6]))
                        let r = Path(roundedRect: CGRect(x: cx - 9, y: cy - 17, width: 18, height: 34), cornerRadius: 4)
                        ctx.fill(r, with: .color(LAColor.paper))
                        ctx.stroke(r, with: .color(LAColor.ink), lineWidth: 2)
                    }
                    .frame(height: 100)
                    .accessibilityHidden(true)
                    ForEach(Array(["Cầm máy, xoay cổ tay vẽ hình số 8 trong không khí, 3–4 lần.",
                                   "Tránh xa đồ sắt, loa, nam châm, ốp lưng có nam châm.",
                                   "Khi dòng dưới chuyển sang “Ổn định” là dùng được."].enumerated()), id: \.offset) { i, s in
                        Text("\(i + 1). \(s)").font(LAType.body).foregroundColor(LAColor.ink)
                    }
                    HStack(spacing: 8) {
                        Circle().fill(accuracy == 0 ? Color(hex: 0x2E9E5B) : accuracy == 1 ? LAColor.gold : LAColor.scoreBad).frame(width: 10, height: 10)
                        Text("La bàn: \(HeadingSensor.accuracyLabels[accuracy])").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    }
                    .padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
                }
                .padding(20)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Hiệu chỉnh la bàn").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct CompassFlow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0 && x + sz.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            x += sz.width + spacing; rowH = max(rowH, sz.height); maxX = max(maxX, x - spacing)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + sz.width > bounds.maxX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing; rowH = max(rowH, sz.height)
        }
    }
}

// MARK: - mặt la bàn

struct DialMark { let dir: Int; let label: String; let good: Bool }

private struct DialPalette {
    let bez0, bez1, ring, plate, ink, ink2, line, cat, cat2, catT, hung, hung2, hungT, hl, mark, neutral, taiA, taiB: Color
    static func argb(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255, opacity: Double((v >> 24) & 0xFF) / 255)
    }
    static let light = DialPalette(
        bez0: argb(0xFFFBF0CF), bez1: argb(0xFFD8B159), ring: argb(0xFFF7E9C2), plate: argb(0xFFFFF9EA), ink: argb(0xFF2E220E), ink2: argb(0xFF6E5527),
        line: argb(0x5C5B4014), cat: argb(0x2EC62828), cat2: argb(0x52C62828), catT: argb(0xFFB3261E), hung: argb(0x4D1A1A1A), hung2: argb(0x731A1A1A),
        hungT: argb(0xFF141414), hl: argb(0x80C9962C), mark: argb(0xFF2A4735), neutral: argb(0x1A6E5527), taiA: argb(0xFF6E5527), taiB: argb(0xFFFFF9EA))
    static let dark = DialPalette(
        bez0: argb(0xFF5A4622), bez1: argb(0xFF2E2412), ring: argb(0xFF2A2216), plate: argb(0xFF1C1811), ink: argb(0xFFF0E4C8), ink2: argb(0xFFC4AE82),
        line: argb(0x40EBDDBE), cat: argb(0x3DF2564B), cat2: argb(0x5EF2564B), catT: argb(0xFFFF8A80), hung: argb(0x80000000), hung2: argb(0xB3000000),
        hungT: argb(0xFFD6CEBE), hl: argb(0x80D3A447), mark: argb(0xFFF0E4C8), neutral: argb(0x14EBDDBE), taiA: argb(0xFFC4AE82), taiB: argb(0xFF1C1811))
}

/// Mặt la bàn theo hệ 340 đơn vị (như mockup), co theo bề rộng. Mặt xoay theo hướng; tên 8 hướng, sao, quẻ viết ngang luôn đứng thẳng;
/// 24 sơn và số độ chạy theo vòng, lật ở nửa dưới (trễ ±10°). Chữ trên mặt không theo cỡ chữ hệ thống để vòng không vỡ.
struct CompassDial: View {
    let heading: Double
    let mode: Int
    let cung: String?
    let marks: [DialMark]
    let neutral: Bool
    let noisy: Bool
    let flips: FlipBox
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let pal = scheme == .dark ? DialPalette.dark : DialPalette.light
        let bt = BatTrach.shared
        Canvas { context, size in
            let ctx = context
            let k = min(size.width, size.height) / 340
            let cx = size.width / 2, cy = size.height / 2
            let c = CGPoint(x: cx, y: cy)
            func pt(_ r: CGFloat, _ deg: Double) -> CGPoint {
                let a = deg * .pi / 180
                return CGPoint(x: cx + r * k * CGFloat(sin(a)), y: cy - r * k * CGFloat(cos(a)))
            }
            func circle(_ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: cx - r * k, y: cy - r * k, width: 2 * r * k, height: 2 * r * k)) }
            func sector(_ r1: CGFloat, _ r2: CGFloat, _ start: Double, _ sweep: Double) -> Path {
                var p = Path()
                p.addArc(center: c, radius: r2 * k, startAngle: .degrees(start - 90), endAngle: .degrees(start - 90 + sweep), clockwise: false)
                p.addArc(center: c, radius: r1 * k, startAngle: .degrees(start - 90 + sweep), endAngle: .degrees(start - 90), clockwise: true)
                p.closeSubpath()
                return p
            }
            func font(_ u: CGFloat, bold: Bool = true) -> Font { .custom(bold ? "BeVietnamPro-Bold" : "BeVietnamPro-Regular", fixedSize: LAType.textScale * (u * k)) }
            let h = Float(heading)
            let d = Int(bt.directionIndex(deg: h))
            let s = Int(bt.mountainIndex(deg: h))
            var byDir: [Int: [DialMark]] = [:]
            for m in marks { byDir[m.dir, default: []].append(m) }

            // Phần xoay theo hướng.
            var r = ctx
            r.translateBy(x: cx, y: cy); r.rotate(by: .degrees(-heading)); r.translateBy(x: -cx, y: -cy)
            r.fill(circle(168), with: .radialGradient(Gradient(colors: [pal.bez0, pal.bez1]), center: CGPoint(x: cx, y: cy * 0.9), startRadius: 0, endRadius: 168 * k * 1.1))
            r.fill(circle(148), with: .color(pal.ring))
            r.stroke(circle(148), with: .color(pal.line), lineWidth: 0.8 * k)
            r.fill(circle(122), with: .color(pal.plate))
            for i in 0..<8 {
                var fill: Color?
                if mode == 1, let cu = cung {
                    let st = bt.star(cung: cu, direction: Int32(i))
                    let strong = CompassUi.shared.strong(s: st)
                    fill = st.good ? (strong ? pal.cat2 : pal.cat) : (strong ? pal.hung2 : pal.hung)
                } else if mode == 2, let ms = byDir[i] {
                    fill = ms.allSatisfy { $0.good } ? pal.cat : ms.allSatisfy { !$0.good } ? pal.hung : pal.neutral
                }
                if let f = fill { r.fill(sector(60, 122, Double(i) * 45 - 22.5, 45), with: .color(f)) }
            }
            if !noisy {
                r.fill(sector(122, 148, Double(s) * 15 - 7.5, 15), with: .color(pal.hl))
                if !neutral { r.stroke(sector(60, 122, Double(d) * 45 - 22.5, 45), with: .color(pal.ink), lineWidth: 2 * k) }
            }
            r.stroke(circle(122), with: .color(pal.line), lineWidth: 0.8 * k)
            for i in 0..<24 {
                var p = Path(); p.move(to: pt(122, Double(i) * 15 + 7.5)); p.addLine(to: pt(148, Double(i) * 15 + 7.5))
                r.stroke(p, with: .color(pal.line), lineWidth: 0.8 * k)
            }
            for i in 0..<8 {
                var p = Path(); p.move(to: pt(60, Double(i) * 45 + 22.5)); p.addLine(to: pt(122, Double(i) * 45 + 22.5))
                r.stroke(p, with: .color(pal.line), lineWidth: 1 * k)
            }
            r.fill(circle(60), with: .color(pal.plate))
            r.stroke(circle(60), with: .color(pal.line), lineWidth: 0.8 * k)
            for deg in stride(from: 0, to: 360, by: 5) {
                let long = deg % 15 == 0
                var p = Path(); p.move(to: pt(long ? 161 : 164, Double(deg))); p.addLine(to: pt(168, Double(deg)))
                r.stroke(p, with: .color(pal.ink.opacity(0.7)), lineWidth: (long ? 1.1 : 0.6) * k)
            }
            func along(_ text: String, _ size: CGFloat, _ at: CGPoint, _ deg: Double, _ slot: Int) {
                let flipped = CompassMath.shared.keepUpright(screenAngle: Float(deg - heading), flipped: flips.flags[slot], margin: 10)
                flips.flags[slot] = flipped
                var t = r
                t.translateBy(x: at.x, y: at.y); t.rotate(by: .degrees(deg + (flipped ? 180 : 0)))
                // "ỵ": Gilroy chấm lệch hẳn sang phải (đọc thành "Ty."); vẽ "y" rồi tự chấm ngay dưới thân chữ.
                guard text.contains("ỵ") else {
                    t.draw(Text(text).font(font(size)).foregroundColor(pal.ink), at: .zero, anchor: .center)
                    return
                }
                let plain = text.replacingOccurrences(of: "ỵ", with: "y")
                let big = CGSize(width: 1000, height: 1000)
                let whole = t.resolve(Text(plain).font(font(size)).foregroundColor(pal.ink))
                let w = whole.measure(in: big).width
                t.draw(whole, at: .zero, anchor: .center)
                let em = size * k
                for idx in text.indices where text[idx] == "ỵ" {
                    let head = String(text[..<idx]).replacingOccurrences(of: "ỵ", with: "y")
                    let pre = t.resolve(Text(head).font(font(size))).measure(in: big).width
                    let yw = t.resolve(Text("y").font(font(size))).measure(in: big).width
                    let x = -w / 2 + pre + 0.64 * yw
                    let rr = 0.065 * em
                    t.fill(Path(ellipseIn: CGRect(x: x - rr, y: 0.44 * em - rr, width: 2 * rr, height: 2 * rr)), with: .color(pal.ink))
                }
            }
            for (j, deg) in stride(from: 0, to: 360, by: 30).enumerated() { along(String(deg), 9.5, pt(153.5, Double(deg)), Double(deg), 24 + j) }
            for i in 0..<24 { along(bt.MOUNTAINS[i], 11.5, pt(135, Double(i) * 15), Double(i) * 15, i) }

            // Thái Cực ở tâm, đứng yên.
            let tr = 26 * k, th = tr / 2
            ctx.fill(Path(ellipseIn: CGRect(x: cx - tr, y: cy - tr, width: 2 * tr, height: 2 * tr)), with: .color(pal.taiB))
            var yin = Path()
            yin.move(to: CGPoint(x: cx, y: cy - tr))
            yin.addArc(center: c, radius: tr, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
            yin.addArc(center: CGPoint(x: cx, y: cy + th), radius: th, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
            yin.addArc(center: CGPoint(x: cx, y: cy - th), radius: th, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
            yin.closeSubpath()
            ctx.fill(yin, with: .color(pal.taiA))
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - tr, y: cy - tr, width: 2 * tr, height: 2 * tr)), with: .color(pal.taiA), lineWidth: 1.2 * k)
            let dot = tr / 7
            ctx.fill(Path(ellipseIn: CGRect(x: cx - dot, y: cy - th - dot, width: 2 * dot, height: 2 * dot)), with: .color(pal.taiA))
            ctx.fill(Path(ellipseIn: CGRect(x: cx - dot, y: cy + th - dot, width: 2 * dot, height: 2 * dot)), with: .color(pal.taiB))

            // Khối chữ ngang trong 8 ô (vị trí theo góc trên màn hình).
            for i in 0..<8 {
                let screenDeg = Double(i) * 45 - heading
                let at = pt(91, screenDeg)
                let pills = mode == 2 ? (byDir[i] ?? []) : []
                func block(_ f: CGFloat) -> ([GraphicsContext.ResolvedText], [CGSize], [GraphicsContext.ResolvedText], [CGSize]) {
                    var lines: [Text] = [Text(bt.DIRECTIONS[i]).font(font(13.3 * f)).foregroundColor(pal.ink)]
                    if mode == 1, let cu = cung {
                        let st = bt.star(cung: cu, direction: Int32(i))
                        for w in st.label.split(separator: " ") { lines.append(Text(String(w)).font(font(11.5 * f)).foregroundColor(st.good ? pal.catT : pal.hungT)) }
                    } else if mode == 2 && byDir[i] != nil {
                    } else {
                        lines.append(Text(bt.TRIGRAMS[i]).font(font(11.5 * f, bold: false)).foregroundColor(pal.ink2))
                    }
                    let big = CGSize(width: 1000, height: 1000)
                    let rl = lines.map { ctx.resolve($0) }
                    let rp = pills.map { ctx.resolve(Text($0.label).font(font(10.5 * f)).foregroundColor(pal.plate)) }
                    return (rl, rl.map { $0.measure(in: big) }, rp, rp.map { $0.measure(in: big) })
                }
                func radialHalf(_ b: ([GraphicsContext.ResolvedText], [CGSize], [GraphicsContext.ResolvedText], [CGSize]), _ f: CGFloat) -> CGFloat {
                    let w = (b.1.map(\.width) + b.3.map { $0.width + 14 * k * f }).max() ?? 0
                    let hh = b.1.map(\.height).reduce(0, +) + CGFloat(b.3.count) * 21 * k * f
                    let a = screenDeg * .pi / 180
                    return abs(CGFloat(sin(a))) * w / 2 + abs(CGFloat(cos(a))) * hh / 2
                }
                var f: CGFloat = 1
                var b = block(1)
                let half = radialHalf(b, 1)
                let band = 26 * k
                if half > band { f = max(0.7, band / half); b = block(f) }
                let pillH = 19 * k * f, pillGap = 2 * k * f
                let total = b.1.map(\.height).reduce(0, +) + CGFloat(pills.count) * (pillH + pillGap)
                var y = at.y - total / 2
                for (n, l) in b.0.enumerated() {
                    ctx.draw(l, at: CGPoint(x: at.x, y: y), anchor: .top)
                    y += b.1[n].height
                }
                for (j, m) in pills.enumerated() {
                    let w = b.3[j].width + 14 * k * f
                    ctx.fill(Path(roundedRect: CGRect(x: at.x - w / 2, y: y + pillGap, width: w, height: pillH), cornerRadius: pillH / 2), with: .color(m.good ? pal.catT : pal.hungT))
                    ctx.draw(b.2[j], at: CGPoint(x: at.x, y: y + pillGap + pillH / 2), anchor: .center)
                    y += pillH + pillGap
                }
            }
            // Vạch chỉ cố định (hướng đầu máy).
            var tri = Path()
            tri.move(to: CGPoint(x: cx - 9 * k, y: cy - 173 * k)); tri.addLine(to: CGPoint(x: cx + 9 * k, y: cy - 173 * k)); tri.addLine(to: CGPoint(x: cx, y: cy - 160 * k)); tri.closeSubpath()
            ctx.fill(tri, with: .color(pal.mark))
            var l1 = Path(); l1.move(to: CGPoint(x: cx, y: cy - 146.5 * k)); l1.addLine(to: CGPoint(x: cx, y: cy - 143 * k))
            ctx.stroke(l1, with: .color(pal.mark), lineWidth: 2.2 * k)
            var l2 = Path(); l2.move(to: CGPoint(x: cx, y: cy - 127 * k)); l2.addLine(to: CGPoint(x: cx, y: cy - 122 * k))
            ctx.stroke(l2, with: .color(pal.mark), lineWidth: 2.2 * k)
        }
        .opacity(noisy ? 0.55 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cung != nil ? "La bàn hợp tuổi cung \(cung!)" : "La bàn phong thủy")
    }
}
