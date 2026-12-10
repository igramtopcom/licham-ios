import SwiftUI
import UIKit
import LichAmCore

// Tarot chiêm nghiệm (SPEC-032, Android ui/tarot): bìa sơn mài có Lá hôm nay · bốn kiểu trải · nhật ký · thư viện 78 lá.
// Nghi thức rút bài toàn màn hình trên nền chàm có sao: chủ đề, câu hỏi → xào → chọn lá ở quạt → lật → lời giải trên giấy.
// Chạy offline; lời và luật ghép ở core tarot/Tarot. Mỗi kiểu trải với một chủ đề một lần mỗi ngày; không nói Có hay Không.
// Tranh: Pamela Colman Smith (1909), phạm vi công cộng. Khung, lưng bài: Lịch Âm.

private let tNavy = Color(hex: 0x1F2A55)
private let tNavyDeep = Color(hex: 0x141C3D)
private let tWarm = LAColor.dyn(0xFBF0D5, 0x332C1E)

// MARK: - Lưu trên máy

struct TReading: Codable, Identifiable, Equatable {
    var id: String
    var date: String
    var spread: String
    var topic: String
    var q: String
    var cards: [String]
    var note: String
}

/// Ngày theo "hôm nay" của app (giờ máy), dạng yyyy-MM-dd và số ngày từ 1/1/1970.
func tarotToday() -> (key: String, jd: Int32) {
    let jd = AppZone.todayJd()
    return (tKey(jd), jd)
}

func tKey(_ jd: Int32) -> String {
    let s = LunarCalendar.shared.jdToDate(jd: jd)
    return String(format: "%04d-%02d-%02d", Int(s.year), Int(s.month), Int(s.day))
}

func tJd(_ key: String) -> Int32? {
    let p = key.split(separator: "-").compactMap { Int32($0) }
    return p.count == 3 ? LunarCalendar.shared.jdFromDate(day: p[2], month: p[1], year: p[0]) : nil
}

final class TarotStore: ObservableObject {
    static let shared = TarotStore()
    private let d = UserDefaults.standard
    @Published var readings: [TReading] { didSet { if let data = try? JSONEncoder().encode(readings) { d.set(data, forKey: "tarot.readings") } } }
    @Published var dailyLog: [String: String] { didSet { d.set(dailyLog, forKey: "tarot.dailyLog") } }
    @Published var dailyOpen: String { didSet { d.set(dailyOpen, forKey: "tarot.dailyOpen") } }
    private var locks: [String] { didSet { d.set(locks, forKey: "tarot.locks") } }
    private var lookedBack: [String] { didSet { d.set(lookedBack, forKey: "tarot.lookedBack") } }
    @Published private var lookbackDay: String { didSet { d.set(lookbackDay, forKey: "tarot.lookbackDay") } }
    let seed: Int64

    private init() {
        let d = UserDefaults.standard
        // CI: qa_tarot_seed 1 có hạt giống cố định, hai lần trải mẫu (một lần đủ 30 ngày để mời nhìn lại), lá hôm nay đã lật tùy qa_tarot_daily.
        if d.string(forKey: "qa_tarot_seed") == "1" {
            let today = tarotToday()
            let old = tKey(today.jd - 34)
            let r = [TReading(id: "1765300000000", date: today.key, spread: "flow", topic: "work", q: "Mình nên chú ý điều gì trong công việc?", cards: ["m13", "c03", "s04"], note: ""),
                     TReading(id: "1762300000000", date: old, spread: "lean", topic: "decide", q: "Có nên chuyển nhà trong năm nay không?", cards: ["w08"], note: "Muốn chờ qua Tết.")]
            d.set(try? JSONEncoder().encode(r), forKey: "tarot.readings")
            d.set(Int64(1909), forKey: "tarot.seed")
            let open = d.string(forKey: "qa_tarot_daily") == "open"
            d.set(open ? today.key : "", forKey: "tarot.dailyOpen")
            d.set(open ? [today.key: "", tKey(today.jd - 1): "Nhớ gọi cho mẹ.", tKey(today.jd - 3): ""] : [String: String](), forKey: "tarot.dailyLog")
            d.removeObject(forKey: "tarot.locks"); d.removeObject(forKey: "tarot.lookedBack"); d.removeObject(forKey: "tarot.lookbackDay")
        }
        readings = d.data(forKey: "tarot.readings").flatMap { try? JSONDecoder().decode([TReading].self, from: $0) } ?? []
        dailyLog = d.dictionary(forKey: "tarot.dailyLog") as? [String: String] ?? [:]
        dailyOpen = d.string(forKey: "tarot.dailyOpen") ?? ""
        locks = d.stringArray(forKey: "tarot.locks") ?? []
        lookedBack = d.stringArray(forKey: "tarot.lookedBack") ?? []
        lookbackDay = d.string(forKey: "tarot.lookbackDay") ?? ""
        var s = (d.object(forKey: "tarot.seed") as? NSNumber)?.int64Value ?? 0
        if s == 0 { s = Tarot.shared.doNewSeed(); d.set(NSNumber(value: s), forKey: "tarot.seed") }
        seed = s
    }

    func dailyCard(_ t: TarotText, _ jd: Int32) -> TarotCard { Tarot.shared.dailyCard(t: t, seed: seed, epochDay: Int64(jd) - 2440588) }
    func dailyRevealed(_ key: String) -> Bool { dailyOpen == key }
    func revealDaily(_ key: String) {
        dailyOpen = key
        if dailyLog[key] == nil { dailyLog[key] = "" }
    }
    func saveDailyNote(_ key: String, _ note: String) { dailyLog[key] = note }

    func save(_ r: TReading) { readings = [r] + readings.filter { $0.id != r.id } }
    func saveNote(_ id: String, _ note: String) {
        if let i = readings.firstIndex(where: { $0.id == id }), readings[i].note != note { readings[i].note = note }
    }
    /// Xóa một lần trải; lần trải của hôm nay để lại khóa "đã trải" (xóa không phải lối rút lại trong ngày).
    func delete(_ id: String, today: String) {
        guard let r = readings.first(where: { $0.id == id }) else { return }
        readings.removeAll { $0.id == id }
        var l = locks.filter { $0.hasPrefix(today + "|") }
        if r.date == today { l.append("\(r.date)|\(r.spread)|\(r.topic)") }
        locks = l
    }
    func locked(_ day: String, _ spread: String, _ topic: String) -> Bool { locks.contains("\(day)|\(spread)|\(topic)") }
    func sameDay(_ day: String, _ spread: String, _ topic: String) -> TReading? {
        readings.first { $0.date == day && $0.spread == spread && $0.topic == topic }
    }

    func ageDays(_ r: TReading, _ todayJd: Int32) -> Int? { tJd(r.date).map { Int(todayJd - $0) } }

    /// Lần trải mới nhất đã được 30 đến 60 ngày mà chưa nhìn lại; mỗi ngày nhiều nhất một lời mời.
    func lookback(_ today: (key: String, jd: Int32)) -> TReading? {
        if lookbackDay == today.key { return nil }
        return readings.filter { r in !lookedBack.contains(r.id) && (30...60).contains(ageDays(r, today.jd) ?? -1) }.max { $0.date < $1.date }
    }
    func markLookedBack(_ id: String, _ today: String) { lookedBack.append(id); lookbackDay = today }
}

final class TarotLoader: ObservableObject {
    static let shared = TarotLoader()
    @Published private(set) var text: TarotText?
    @Published private(set) var failed = false
    private var loading = false
    func load() {
        guard text == nil, !loading else { return }
        loading = true
        DispatchQueue.global(qos: .userInitiated).async {
            func read(_ n: String) -> String? {
                Bundle.main.url(forResource: n, withExtension: "json", subdirectory: "tarot").flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            }
            var t: TarotText?
            if let a = read("major"), let b = read("wands_cups"), let c = read("swords_pents"), let f = read("frame") {
                t = TarotText.companion.parse(major: a, wandsCups: b, swordsPents: c, frame: f)
            }
            DispatchQueue.main.async { self.text = t; self.failed = t == nil; self.loading = false }
        }
    }
}

/// Tranh lá: đọc từ tarot/img, giữ trong bộ nhớ đệm; [small] thu nhỏ cho lưới thư viện và hàng lá.
enum TarotArt {
    private static let cache = NSCache<NSString, UIImage>()
    static func image(_ id: String, small: Bool) -> UIImage? {
        let key = "\(id):\(small)" as NSString
        if let i = cache.object(forKey: key) { return i }
        guard let url = Bundle.main.url(forResource: "tarot_\(id)", withExtension: "webp", subdirectory: "tarot/img"),
              let full = UIImage(contentsOfFile: url.path) else { return nil }
        var img = full
        if small {
            let w: CGFloat = 160
            let size = CGSize(width: w, height: w * full.size.height / max(full.size.width, 1))
            img = UIGraphicsImageRenderer(size: size).image { _ in full.draw(in: CGRect(origin: .zero, size: size)) }
        }
        cache.setObject(img, forKey: key)
        return img
    }
}

// MARK: - Lá bài

private struct TCardFace: View {
    let card: TarotCard
    var small = false
    var corner: CGFloat? = nil
    var body: some View {
        let r = corner ?? (small ? 5 : 8)
        ZStack {
            tNavy
            if let img = TarotArt.image(card.id, small: small) {
                Image(uiImage: img).resizable().padding(small ? 2.5 : 4).clipShape(RoundedRectangle(cornerRadius: r * 0.55))
            } else {
                Text(card.title).font(LAType.label).foregroundColor(HubCream.opacity(0.8)).multilineTextAlignment(.center).padding(6)
            }
        }
        .aspectRatio(7.0 / 12.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: r))
        .overlay(RoundedRectangle(cornerRadius: r).stroke(HubGold.opacity(0.75), lineWidth: 1))
        .accessibilityHidden(true)
    }
}

/// Lưng bài: trăng tròn giữa, vòng chỉ và tám chấm vàng, hạt thoi trên dưới, mảnh khảm vỏ trứng; đối xứng xoay 180°.
private struct TCardBack: View {
    var corner: CGFloat = 8
    var simple = false
    var body: some View {
        Canvas { ctx, size in
            let u = size.width
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let rect = CGRect(origin: .zero, size: size)
            ctx.fill(Path(rect), with: .radialGradient(Gradient(colors: [Color(hex: 0x353F66), tNavyDeep]), center: c, startRadius: 0, endRadius: max(size.width, size.height) * 0.75))
            let i1 = u * 0.06, i2 = u * 0.095
            ctx.stroke(Path(roundedRect: rect.insetBy(dx: i1, dy: i1), cornerRadius: u * 0.05), with: .color(HubGold.opacity(0.85)), lineWidth: u * 0.012)
            if !simple {
                ctx.stroke(Path(roundedRect: rect.insetBy(dx: i2, dy: i2), cornerRadius: u * 0.035), with: .color(HubGold.opacity(0.45)), lineWidth: u * 0.006)
                for half in 0..<2 {
                    var g = ctx
                    if half == 1 { g.translateBy(x: c.x, y: c.y); g.rotate(by: .degrees(180)); g.translateBy(x: -c.x, y: -c.y) }
                    var dmd = Path()
                    let cy = u * 0.06 + u * 0.02
                    dmd.move(to: CGPoint(x: c.x, y: cy - u * 0.03)); dmd.addLine(to: CGPoint(x: c.x + u * 0.03, y: cy))
                    dmd.addLine(to: CGPoint(x: c.x, y: cy + u * 0.03)); dmd.addLine(to: CGPoint(x: c.x - u * 0.03, y: cy)); dmd.closeSubpath()
                    g.fill(dmd, with: .color(HubGold))
                    // Mây lành giản lược: ba cung tròn nối nhau.
                    var cl = Path()
                    let cc = CGPoint(x: c.x, y: u * 0.30), cr = u * 0.095
                    cl.addArc(center: CGPoint(x: cc.x - cr * 0.9, y: cc.y), radius: cr * 0.55, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                    cl.addArc(center: cc, radius: cr * 0.75, startAngle: .degrees(190), endAngle: .degrees(-10), clockwise: false)
                    cl.addArc(center: CGPoint(x: cc.x + cr * 0.9, y: cc.y), radius: cr * 0.55, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                    g.stroke(cl, with: .color(HubGold.opacity(0.75)), lineWidth: u * 0.011)
                    for (x, y, s) in [(0.28, 0.49, 0.022), (0.38, 0.53, 0.018), (0.62, 0.52, 0.02), (0.72, 0.48, 0.024), (0.5, 0.56, 0.016)] {
                        let p = CGPoint(x: x * u, y: y * u)
                        var sh = Path()
                        sh.move(to: CGPoint(x: p.x, y: p.y - s * u)); sh.addLine(to: CGPoint(x: p.x + s * u, y: p.y - s * u * 0.2))
                        sh.addLine(to: CGPoint(x: p.x + s * u * 0.4, y: p.y + s * u)); sh.addLine(to: CGPoint(x: p.x - s * u * 0.8, y: p.y + s * u * 0.5)); sh.closeSubpath()
                        g.fill(sh, with: .color(Color(hex: 0xF3E6C4).opacity(0.35)))
                    }
                }
            }
            let r = u * 0.16
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                     with: .radialGradient(Gradient(colors: [HubCream.opacity(0.95), Color(hex: 0xE8D9AE)]), center: c, startRadius: 0, endRadius: r))
            if !simple {
                let rr = r + u * 0.04
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: 2 * rr, height: 2 * rr)), with: .color(HubGold.opacity(0.8)), lineWidth: u * 0.008)
                for k in 0..<8 {
                    let a = (Double(k) * 45 + 22.5) * .pi / 180, d = r + u * 0.08, dr = u * 0.012
                    let p = CGPoint(x: c.x + d * CGFloat(sin(a)), y: c.y - d * CGFloat(cos(a)))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - dr, y: p.y - dr, width: 2 * dr, height: 2 * dr)), with: .color(HubGold.opacity(0.85)))
                }
            }
        }
        .aspectRatio(7.0 / 12.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: corner))
        .overlay(RoundedRectangle(cornerRadius: corner).stroke(HubGold.opacity(0.75), lineWidth: 1))
        .accessibilityHidden(true)
    }
}

/// Lá lật quanh trục dọc, đổi mặt ở 90°.
private struct TFlipCard: View {
    let card: TarotCard
    let flipped: Bool
    var small = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        ZStack {
            TCardBack().opacity(flipped ? 0 : 1)
            TCardFace(card: card, small: small).rotation3DEffect(.degrees(180), axis: (0, 1, 0)).opacity(flipped ? 1 : 0)
        }
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (0, 1, 0), perspective: 0.4)
        .animation(reduce ? nil : .easeInOut(duration: 0.6), value: flipped)
    }
}

/// Sao rải trên nền chàm (cố định, không nhấp nháy).
private struct TStars: View {
    var body: some View {
        Canvas { ctx, size in
            var x: UInt64 = 1909
            func rnd() -> CGFloat { x = x &* 6364136223846793005 &+ 1442695040888963407; return CGFloat(x >> 33) / CGFloat(UInt32.max >> 1) }
            for _ in 0..<70 {
                let p = CGPoint(x: rnd() * size.width, y: rnd() * size.height), r = 0.5 + rnd() * 1.3
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)), with: .color(HubCream.opacity(0.25 + Double(rnd()) * 0.45)))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Mảnh chung

private struct TCallout: View {
    let label: String
    let text: String
    var body: some View {
        (Text(label + ": ").bold().foregroundColor(LAColor.ink) + Text(text))
            .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(tWarm))
    }
}

private struct TPart: View {
    let head: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(head).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct THeader: View {
    let title: String
    var hint: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if let hint { Text(hint).font(LAType.label).foregroundColor(LAColor.ink3) }
        }
        .padding(.horizontal, 4).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct TGoldButton: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(tNavyDeep).frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(HubGold))
        }
        .buttonStyle(.plain)
    }
}

private func tDate(_ key: String) -> String {
    let p = key.split(separator: "-").compactMap { Int($0) }
    return p.count == 3 ? "\(p[2])/\(p[1])" : key
}

// MARK: - Trang Tarot

struct TarotView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loader = TarotLoader.shared
    @ObservedObject private var store = TarotStore.shared
    @State private var ritual: TRitualOpen? = {
        let s = UserDefaults.standard.string(forKey: "qa_tarot_open") ?? ""
        if s.hasPrefix("setup:") { return TRitualOpen(spread: String(s.dropFirst(6)), reading: nil, stage: .setup) }
        if s.hasPrefix("pick:") { return TRitualOpen(spread: String(s.dropFirst(5)), reading: nil, stage: .pick) }
        if s.hasPrefix("reveal:") { return TRitualOpen(spread: "flow", reading: String(s.dropFirst(7)), stage: .reveal) }
        if s.hasPrefix("result:") { return TRitualOpen(spread: "", reading: String(s.dropFirst(7)), stage: .result) }
        return nil
    }()
    @State private var openCard: String? = UserDefaults.standard.string(forKey: "qa_tarot_card")
    @State private var journal: String? = UserDefaults.standard.string(forKey: "qa_tarot_journal")

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: "Tarot") { dismiss() }
            if let t = loader.text {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        TDailyCover(t: t) { openCard = $0 }
                        let today = tarotToday()
                        if let r = store.lookback(today) {
                            TLookback(t: t, r: r, age: store.ageDays(r, today.jd) ?? 30,
                                      onOpen: { store.markLookedBack(r.id, today.key); ritual = TRitualOpen(spread: r.spread, reading: r.id, stage: .result) },
                                      onSkip: { store.markLookedBack(r.id, today.key) })
                        }
                        THeader(title: "Trải bài", hint: "Chọn chủ đề, xào bài rồi tự chọn lá theo cảm giác")
                        ForEach(t.spreads, id: \.id) { s in
                            let done = Array(Set(store.readings.filter { $0.date == today.key && $0.spread == s.id }.map { t.topic(id: $0.topic).name })).sorted()
                            TSpreadRow(s: s, done: done) { ritual = TRitualOpen(spread: s.id, reading: nil, stage: .setup) }
                        }
                        if !store.readings.isEmpty || !store.dailyLog.isEmpty {
                            THeader(title: "Nhật ký", hint: "Lưu trên máy, chỉ mình bạn xem")
                            ZCard(gap: 0) {
                                ForEach(Array(store.readings.prefix(3).enumerated()), id: \.element.id) { i, r in
                                    if i > 0 { Rectangle().fill(LAColor.line).frame(height: 1) }
                                    TReadingRow(t: t, r: r) { ritual = TRitualOpen(spread: r.spread, reading: r.id, stage: .result) }
                                }
                                if !store.readings.isEmpty {
                                    Rectangle().fill(LAColor.line).frame(height: 1)
                                    TLinkRow(title: "Xem tất cả \(store.readings.count) lần trải", sub: "Mở lại hoặc xóa từng lần") { journal = "readings" }
                                }
                                if !store.dailyLog.isEmpty {
                                    if !store.readings.isEmpty { Rectangle().fill(LAColor.line).frame(height: 1) }
                                    let notes = store.dailyLog.values.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count
                                    TLinkRow(title: "Lịch các lá hôm nay", sub: "Đã lật \(store.dailyLog.count) ngày" + (notes > 0 ? " · \(notes) ghi chú" : "")) { journal = "daily" }
                                }
                            }
                        }
                        TLibrary(t: t) { openCard = $0 }
                        Text(t.disclaimer).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                        Text("Tranh bài: Pamela Colman Smith (1909), bản quét thuộc phạm vi công cộng trên Wikimedia Commons. Khung và lưng bài: Lịch Âm.")
                            .font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
                }
                .fullScreenCover(item: $ritual) { o in TRitual(t: t, open: o) { ritual = nil } }
                .sheet(item: Binding(get: { openCard.map { TCardId(id: $0) } }, set: { openCard = $0?.id })) { c in TCardSheet(t: t, card: t.card(id: c.id)) }
                .sheet(item: Binding(get: { journal.map { TCardId(id: $0) } }, set: { journal = $0?.id })) { j in
                    TJournalSheet(t: t, start: j.id) { r in journal = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { ritual = TRitualOpen(spread: r.spread, reading: r.id, stage: .result) } }
                }
            } else if loader.failed {
                Spacer()
                Text("Chưa tải được bộ bài.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                Spacer()
            } else {
                Spacer()
                ProgressView().tint(LAColor.acc)
                Text("Đang trải bộ bài…").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 8)
                Spacer()
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .thayFloat("Tarot", suggestions: ["Lá hôm nay gợi cho tôi điều gì?", "Tarot ở đây dùng thế nào cho đúng?", "Nên chọn kiểu trải nào cho chuyện của tôi?"],
                   extra: { "Đang ở trang Tarot chiêm nghiệm." })
        .onAppear { loader.load() }
    }
}

private struct TCardId: Identifiable { let id: String }

private struct TDailyCover: View {
    let t: TarotText
    let onOpen: (String) -> Void
    @ObservedObject private var store = TarotStore.shared
    @State private var wasOpen = false
    @State private var note = ""

    var body: some View {
        let today = tarotToday()
        let card = store.dailyCard(t, today.jd)
        let open = store.dailyRevealed(today.key)
        let p = today.key.split(separator: "-").compactMap { Int($0) }
        ZLacquerCard(header: {
            ZEyebrow(text: "Lá hôm nay · \(p.count == 3 ? "\(p[2])/\(p[1])" : "")")
            HStack(alignment: .center, spacing: 16) {
                Button {
                    if open { onOpen(card.id) } else { store.revealDaily(today.key) }
                } label: {
                    TFlipCard(card: card, flipped: open).frame(width: 118)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(open ? "\(card.title), \(card.subtitle). \(card.scene)" : "Lá hôm nay, đang úp")
                .accessibilityHint(open ? "Xem cả lá" : "Lật lá")
                VStack(alignment: .leading, spacing: 6) {
                    if open {
                        Text(card.title).font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                        Text(card.subtitle).font(LAType.label).foregroundColor(zCream2)
                        FlowLayout(hSpacing: 6, vSpacing: 2, center: false) {
                            ForEach(Array(card.kw.enumerated()), id: \.offset) { i, k in
                                Text(i < card.kw.count - 1 ? "\(k) ·" : k).font(LAType.labelStrong).foregroundColor(HubGold)
                            }
                        }
                    } else {
                        Text("Bộ bài đã sẵn sàng").font(LAType.emphasis).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                        Text(t.dailyBefore).font(LAType.secondary).foregroundColor(zCream2).fixedSize(horizontal: false, vertical: true)
                        Button { store.revealDaily(today.key) } label: {
                            Text("Lật lá hôm nay").font(LAType.secondaryStrong).foregroundColor(tNavyDeep).padding(.horizontal, 18).frame(minHeight: 44).background(Capsule().fill(HubGold))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if open { Text(card.msg).font(LAType.secondaryStrong).foregroundColor(HubCream).fixedSize(horizontal: false, vertical: true) }
        }, content: {
            Text(card.core).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            TCallout(label: "Tự hỏi", text: card.ask)
            TCallout(label: "Hôm nay thử", text: card.act)
            VStack(alignment: .leading, spacing: 4) {
                Text("Ghi chú cho lá hôm nay").font(LAType.label).foregroundColor(LAColor.ink2)
                TextField("Lá này gợi bạn nghĩ tới điều gì?", text: $note, axis: .vertical)
                    .font(LAType.secondary).foregroundColor(LAColor.ink).lineLimit(2...6)
                    .padding(12).background(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1.5))
                    .onChange(of: note) { v in store.saveDailyNote(today.key, v) }
            }
            if wasOpen { Text(t.dailyAgain).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
            Button { onOpen(card.id) } label: {
                Text("Xem cả lá \(card.title)").font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }, hasBody: open)
        .onAppear {
            wasOpen = store.dailyRevealed(today.key)
            note = store.dailyLog[today.key] ?? ""
        }
    }
}

private struct TSpreadRow: View {
    let s: TarotSpread
    let done: [String]
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                HStack(spacing: 3) { ForEach(0..<Int(s.size), id: \.self) { _ in TCardBack(corner: 3, simple: true).frame(width: s.size == 1 ? 30 : 20) } }
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.name).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    Text(s.line).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    if !done.isEmpty { Text("Đã trải hôm nay · \(done.joined(separator: ", "))").font(LAType.label).foregroundColor(LAColor.acc) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.paper))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct TReadingRow: View {
    let t: TarotText
    let r: TReading
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                HStack(spacing: 2) { ForEach(r.cards, id: \.self) { TCardFace(card: t.card(id: $0), small: true, corner: 3).frame(width: r.cards.count == 1 ? 30 : 22) } }
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(t.spread(id: r.spread).name) · \(t.topic(id: r.topic).name)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(r.q.isEmpty ? r.cards.map { t.card(id: $0).artName }.joined(separator: ", ") : r.q).font(LAType.label).foregroundColor(LAColor.ink3).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(tDate(r.date)).font(LAType.label).foregroundColor(LAColor.ink3)
            }
            .padding(.vertical, 8).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct TLinkRow: View {
    let title: String
    let sub: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .padding(.vertical, 8).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct TLookback: View {
    let t: TarotText
    let r: TReading
    let age: Int
    let onOpen: () -> Void
    let onSkip: () -> Void
    var body: some View {
        ZCard(gap: 8) {
            Text("Nhìn lại sau \(age) ngày").font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            HStack(spacing: 12) {
                HStack(spacing: 2) { ForEach(r.cards, id: \.self) { TCardFace(card: t.card(id: $0), small: true, corner: 3).frame(width: r.cards.count == 1 ? 30 : 22) } }
                Text("Ngày \(tDate(r.date)) bạn trải \(t.spread(id: r.spread).name) về \(t.topic(id: r.topic).name.lowercased())" + (r.q.isEmpty ? "." : ": “\(r.q)”."))
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            Text("Từ hôm ấy tới giờ, điều gì đã đổi khác? Đọc lại các lá có khi thấy điều mới.").font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button(action: onOpen) { Text("Mở lại trải này").font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44) }.buttonStyle(.plain)
                Spacer()
                Button(action: onSkip) { Text("Bỏ qua").font(LAType.secondary).foregroundColor(LAColor.ink3).padding(.horizontal, 12).frame(minHeight: 44) }.buttonStyle(.plain)
            }
        }
    }
}

private struct TLibrary: View {
    let t: TarotText
    let onOpen: (String) -> Void
    @State private var suit = 0
    var body: some View {
        let suits = Tarot.shared.SUITS
        VStack(alignment: .leading, spacing: 12) {
            THeader(title: "78 lá bài", hint: "22 lá Ẩn Chính và 56 lá Ẩn Phụ chia bốn bộ")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(suits.enumerated()), id: \.offset) { i, s in ZChip(text: s.vi, on: suit == i) { suit = i } }
                }
            }
            Text(Tarot.shared.suitNote(s: suits[suit])).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 4), spacing: 12) {
                ForEach(t.suitCards(suit: suits[suit]), id: \.id) { card in
                    Button { onOpen(card.id) } label: {
                        VStack(spacing: 4) {
                            TCardFace(card: card, small: true)
                            Text(card.artName).font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.85)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(card.major ? "\(card.en), \(card.vi)" : card.vi)
                    .accessibilityHint("Xem lá")
                }
            }
        }
    }
}

// MARK: - Thẻ lá

private struct TCardSheet: View {
    let t: TarotText
    let card: TarotCard
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 16) {
                    TCardFace(card: card).frame(width: 132).accessibilityElement().accessibilityLabel("Tranh lá \(card.title): \(card.scene)")
                    VStack(alignment: .leading, spacing: 4) {
                        Text(card.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text(card.subtitle).font(LAType.secondary).foregroundColor(LAColor.ink3)
                        Text(card.kindLine).font(LAType.label).foregroundColor(LAColor.acc)
                        FlowLayout(hSpacing: 6, vSpacing: 6, center: false) {
                            ForEach(card.kw, id: \.self) { k in
                                Text(k).font(LAType.label).foregroundColor(LAColor.acc).padding(.horizontal, 10).padding(.vertical, 4).background(Capsule().fill(LAColor.accContainer))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text(card.msg).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                TPart(head: "Trong tranh", text: card.scene)
                TPart(head: "Ý chính", text: card.core)
                ForEach(t.topics, id: \.id) { tp in TPart(head: tp.name, text: card.topic(t: tp.id)) }
                TCallout(label: "Tự hỏi", text: card.ask)
                TCallout(label: "Một việc nhỏ", text: card.act)
                TPart(head: "Nghiêng về đâu: \(card.leanTitle)", text: card.leanWhy)
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
    }
}

// MARK: - Nhật ký

private struct TJournalSheet: View {
    let t: TarotText
    let onOpen: (TReading) -> Void
    @State private var tab: String
    @State private var confirm: TReading?
    @State private var card: String?
    @State private var month: Int32
    @ObservedObject private var store = TarotStore.shared

    init(t: TarotText, start: String, onOpen: @escaping (TReading) -> Void) {
        self.t = t
        self.onOpen = onOpen
        _tab = State(initialValue: start)
        let s = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd())
        _month = State(initialValue: s.year * 12 + s.month - 1)
    }

    var body: some View {
        let today = tarotToday()
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Nhật ký Tarot").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                HStack(spacing: 8) {
                    ZChip(text: "Các lần trải", on: tab == "readings") { tab = "readings" }
                    ZChip(text: "Lá hôm nay", on: tab == "daily") { tab = "daily" }
                }
                if tab == "readings" {
                    if store.readings.isEmpty { Text("Chưa có lần trải nào trong nhật ký.").font(LAType.secondary).foregroundColor(LAColor.ink3) }
                    let groups = Dictionary(grouping: store.readings) { String($0.date.prefix(7)) }
                    ForEach(groups.keys.sorted(by: >), id: \.self) { ym in
                        let p = ym.split(separator: "-").compactMap { Int($0) }
                        Text("Tháng \(p.count == 2 ? "\(p[1])/\(p[0])" : ym)").font(LAType.labelStrong).foregroundColor(LAColor.acc).padding(.top, 4).accessibilityAddTraits(.isHeader)
                        ForEach(Array((groups[ym] ?? []).enumerated()), id: \.element.id) { i, r in
                            if i > 0 { Rectangle().fill(LAColor.line).frame(height: 1) }
                            HStack {
                                TReadingRow(t: t, r: r) { onOpen(r) }
                                Button { confirm = r } label: { Text("Xóa").font(LAType.secondary).foregroundColor(LAColor.ink2).frame(width: 56, height: 48) }
                                    .buttonStyle(.plain).accessibilityLabel("Xóa lần trải ngày \(tDate(r.date))")
                            }
                        }
                    }
                } else {
                    TDailyCalendar(t: t, month: $month, today: today) { card = $0 }
                }
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .alert("Xóa lần trải này?", isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } }), presenting: confirm) { r in
            Button("Giữ lại", role: .cancel) {}
            Button("Xóa", role: .destructive) { store.delete(r.id, today: today.key) }
        } message: { r in
            Text("Lần trải \(t.spread(id: r.spread).name) ngày \(tDate(r.date)), cùng câu hỏi và cảm nhận đã ghi, sẽ bị xóa khỏi máy, không lấy lại được." +
                 (r.date == today.key ? " Hôm nay vẫn tính là bạn đã trải \(r.spread == "two" || r.spread == "lean" ? "kiểu này" : "chủ đề này")." : ""))
        }
        .sheet(item: Binding(get: { card.map { TCardId(id: $0) } }, set: { card = $0?.id })) { c in TCardSheet(t: t, card: t.card(id: c.id)) }
    }
}

/// Lịch tháng các lá hôm nay đã lật: ngày có lá có tranh nhỏ (dấu bút khi có ghi chú); chạm ngày để xem lá và ghi chú.
private struct TDailyCalendar: View {
    let t: TarotText
    @Binding var month: Int32
    let today: (key: String, jd: Int32)
    let onCard: (String) -> Void
    @ObservedObject private var store = TarotStore.shared
    @State private var sel: String?

    var body: some View {
        let y = month / 12, m = month % 12 + 1
        let first = LunarCalendar.shared.jdFromDate(day: 1, month: m, year: y)
        let nextFirst = LunarCalendar.shared.jdFromDate(day: 1, month: m == 12 ? 1 : m + 1, year: m == 12 ? y + 1 : y)
        let days = Int(nextFirst - first)
        let lead = Int(first % 7)
        let todayS = LunarCalendar.shared.jdToDate(jd: today.jd)
        let canNext = month < todayS.year * 12 + todayS.month - 1
        let ym = String(format: "%04d-%02d", Int(y), Int(m))
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button { month -= 1; sel = nil } label: { Image(systemName: "chevron.left").frame(width: 48, height: 48) }.accessibilityLabel("Tháng trước")
                Text("Tháng \(m)/\(String(y))").font(LAType.bodyStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity)
                Button { if canNext { month += 1; sel = nil } } label: { Image(systemName: "chevron.right").frame(width: 48, height: 48) }
                    .opacity(canNext ? 1 : 0.35).accessibilityLabel("Tháng sau")
            }
            .foregroundColor(LAColor.ink2)
            HStack(spacing: 4) { ForEach(["T2", "T3", "T4", "T5", "T6", "T7", "CN"], id: \.self) { Text($0).font(LAType.label).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity) } }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4, alignment: .top), count: 7), spacing: 4) {
                ForEach(0..<(lead + days), id: \.self) { i in
                    if i < lead { Color.clear.frame(height: 1) } else {
                        let jd = first + Int32(i - lead)
                        let key = tKey(jd)
                        let has = store.dailyLog[key] != nil
                        let noted = !(store.dailyLog[key] ?? "").trimmingCharacters(in: .whitespaces).isEmpty
                        let l = LunarCalendar.shared.jdToLunar(dayNumber: jd, timeZone: 7.0)
                        let moon = l.day == 1 || l.day == 15
                        Button { if has { sel = key } } label: {
                            VStack(spacing: 1) {
                                Text("\(i - lead + 1)").font(jd == today.jd ? LAType.secondaryStrong : LAType.secondary).foregroundColor(jd == today.jd ? LAColor.acc : LAColor.ink2)
                                Text(l.day == 1 ? "\(l.day)/\(l.month)" : "\(l.day)").font(moon ? LAType.labelStrong : LAType.label).foregroundColor(moon ? LAColor.lunar : LAColor.ink3)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                if has {
                                    HStack(alignment: .bottom, spacing: 1) {
                                        TCardFace(card: store.dailyCard(t, jd), small: true, corner: 2).frame(width: 18)
                                        if noted { Image(systemName: "pencil").font(.system(size: 10, weight: .bold)).foregroundColor(LAColor.acc) }
                                    }
                                    .padding(.top, 2)
                                }
                            }
                            .padding(.vertical, 4).frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 6).fill(sel == key ? LAColor.accContainer : .clear))
                        }
                        .buttonStyle(.plain)
                        .disabled(!has)
                    }
                }
            }
            if let k = sel ?? store.dailyLog.keys.filter({ $0.hasPrefix(ym) }).max(), store.dailyLog[k] != nil, let jd = tJd(k) {
                let card = store.dailyCard(t, jd)
                let l = LunarCalendar.shared.jdToLunar(dayNumber: jd, timeZone: 7.0)
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(tDate(k)) · \(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "") âm").font(LAType.label).foregroundColor(LAColor.ink3)
                    Text("\(card.title) · \(card.subtitle)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(card.msg).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    if let n = store.dailyLog[k], !n.trimmingCharacters(in: .whitespaces).isEmpty { TCallout(label: "Ghi chú", text: n) }
                    Button { onCard(card.id) } label: { Text("Xem cả lá \(card.title)").font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44) }.buttonStyle(.plain)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            } else {
                Text(store.dailyLog.keys.contains { $0.hasPrefix(ym) } ? "Chạm một ngày có tranh để xem lại lá và ghi chú." : "Tháng này bạn chưa lật lá hôm nay nào.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink3)
            }
        }
    }
}

// MARK: - Nghi thức rút bài

enum TStage { case setup, shuffle, pick, reveal, result }

struct TRitualOpen: Identifiable {
    let id = UUID()
    let spread: String
    let reading: String?
    let stage: TStage
}

private struct TRitual: View {
    let t: TarotText
    let open: TRitualOpen
    let onClose: () -> Void
    @ObservedObject private var store = TarotStore.shared
    @State private var stage: TStage
    @State private var topic: String
    @State private var question = ""
    @State private var deck: [String] = []
    @State private var picked: [Int] = []
    @State private var readingId: String?
    @State private var repeated = false
    @State private var spreadId: String
    @Environment(\.accessibilityReduceMotion) private var reduce

    init(t: TarotText, open: TRitualOpen, onClose: @escaping () -> Void) {
        self.t = t
        self.open = open
        self.onClose = onClose
        let r = open.reading.flatMap { id in TarotStore.shared.readings.first { $0.id == id } }
        let sid = r?.spread ?? (open.spread.isEmpty ? "flow" : open.spread)
        _spreadId = State(initialValue: sid)
        _readingId = State(initialValue: r?.id)
        _stage = State(initialValue: r != nil ? (open.stage == .reveal ? .reveal : .result) : (open.stage == .pick ? .pick : .setup))
        _topic = State(initialValue: r?.topic ?? t.spread(id: sid).fixedTopic ?? "self")
        _question = State(initialValue: r?.q ?? "")
        if r == nil && open.stage == .pick { _deck = State(initialValue: Tarot.shared.shuffle(t: t)) }
    }

    private var spread: TarotSpread { t.spread(id: spreadId) }
    private var reading: TReading? { readingId.flatMap { id in store.readings.first { $0.id == id } } }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x29335C), Color(hex: 0x16203F)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            TStars().ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button(action: onClose) {
                        Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundColor(HubCream)
                            .frame(width: 44, height: 44).overlay(Circle().stroke(HubCream.opacity(0.3), lineWidth: 1))
                    }
                    .accessibilityLabel("Đóng")
                    Text(spread.name).font(LAType.title).foregroundColor(HubCream).frame(maxWidth: .infinity).lineLimit(1).accessibilityAddTraits(.isHeader)
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.horizontal, 10).padding(.vertical, 6)
                Group {
                    switch stage {
                    case .setup: setup
                    case .shuffle: TShuffling(reduce: reduce) { withAnimation { stage = .pick } }
                    case .pick: TPick(spread: spread, picked: picked, question: question) { i in pick(i) }
                    case .reveal: if let r = reading { TReveal(t: t, spread: spread, r: r) { withAnimation { stage = .result } } }
                    case .result: if let r = reading { TResult(t: t, spread: spread, r: r, repeated: repeated, onClose: onClose) }
                    }
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(stage == .result ? nil : .dark)
    }

    private func pick(_ i: Int) {
        guard !picked.contains(i), picked.count < Int(spread.size), i < deck.count else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(reduce ? nil : .easeOut(duration: 0.35)) { picked.append(i) }
        if picked.count == Int(spread.size) {
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduce ? 0.1 : 0.7)) {
                let r = TReading(id: String(Int64(Date().timeIntervalSince1970 * 1000)), date: tarotToday().key, spread: spread.id, topic: topic,
                                 q: question.trimmingCharacters(in: .whitespacesAndNewlines), cards: picked.map { deck[$0] }, note: "")
                store.save(r)
                readingId = r.id
                withAnimation { stage = .reveal }
            }
        }
    }

    private var setup: some View {
        let today = tarotToday()
        let existing = store.sameDay(today.key, spread.id, topic)
        let locked = existing == nil && store.locked(today.key, spread.id, topic)
        let fixed = spread.fixedTopic
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(spread.sub).font(LAType.secondary).foregroundColor(zCream2).fixedSize(horizontal: false, vertical: true)
                    if fixed == nil {
                        Text("Bạn muốn soi vào điều gì?").font(LAType.emphasis).foregroundColor(HubCream).padding(.top, 4)
                        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                            ForEach(t.topics, id: \.id) { tp in
                                Button { topic = tp.id } label: {
                                    Text(tp.name).font(LAType.secondaryStrong).foregroundColor(tp.id == topic ? tNavyDeep : HubCream)
                                        .padding(.horizontal, 16).frame(minHeight: 48)
                                        .background(Capsule().fill(tp.id == topic ? HubCream : .clear))
                                        .overlay(Capsule().stroke(tp.id == topic ? .clear : HubCream.opacity(0.55), lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(tp.id == topic ? .isSelected : [])
                            }
                        }
                        Text(t.topic(id: topic).hint).font(LAType.label).foregroundColor(zCream2).fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(spread.id == "two" ? "Nghĩ về một người và mối quan hệ giữa bạn với họ." : "Nghĩ về điều bạn đang phân vân.")
                            .font(LAType.emphasis).foregroundColor(HubCream).padding(.top, 4).fixedSize(horizontal: false, vertical: true)
                    }
                    if let e = existing {
                        if !e.q.isEmpty { Text("“\(e.q)”").font(LAType.secondary).foregroundColor(zCream2) }
                        HStack(spacing: 10) { ForEach(e.cards, id: \.self) { TCardFace(card: t.card(id: $0), small: true, corner: 5).frame(width: 56) } }
                            .frame(maxWidth: .infinity).padding(.top, 8)
                    } else if locked {
                        Text("Hôm nay bạn đã trải \(fixed == nil ? "chủ đề này" : "kiểu này") rồi xóa khỏi nhật ký. Mỗi ngày một lần, mai mời bạn trải lại.")
                            .font(LAType.secondary).foregroundColor(zCream2).padding(.top, 8).fixedSize(horizontal: false, vertical: true)
                    } else {
                        TextField("", text: $question, prompt: Text(spread.id == "lean" ? "Điều bạn đang phân vân (không bắt buộc)" : "Câu hỏi của bạn (không bắt buộc)").foregroundColor(HubCream.opacity(0.6)), axis: .vertical)
                            .font(LAType.secondary).foregroundColor(HubCream).tint(HubGold).lineLimit(1...3)
                            .padding(14).background(RoundedRectangle(cornerRadius: 12).stroke(HubCream.opacity(0.4), lineWidth: 1))
                        Text(spread.id == "lean" ? t.leanHint : "Hỏi mở sẽ dễ ngẫm hơn, như: Mình nên chú ý điều gì trong chuyện này?")
                            .font(LAType.label).foregroundColor(zCream2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 20)
            }
            if existing == nil && !locked { TDeck(spread: 0).padding(.top, 8) }
            if existing != nil {
                Text("Hôm nay bạn đã trải \(fixed == nil ? "chủ đề này" : "kiểu này").").font(LAType.label).foregroundColor(zCream2).padding(.top, 8)
            }
            TGoldButton(text: existing != nil ? "Xem lại trải bài hôm nay" : locked ? "Đóng" : "Xào bài") {
                if let prev = store.sameDay(today.key, spread.id, topic) { readingId = prev.id; repeated = true; withAnimation { stage = .result } }
                else if store.locked(today.key, spread.id, topic) { onClose() }
                else { deck = Tarot.shared.shuffle(t: t); picked = []; withAnimation { stage = .shuffle } }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 16)
        }
    }
}

/// Chồng bài úp năm lá lệch nhẹ; [spread] 0..1 khi xào.
private struct TDeck: View {
    var spread: CGFloat
    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                let k = CGFloat(i - 2)
                TCardBack().frame(width: 110)
                    .rotationEffect(.degrees(Double(k * 8 * spread)))
                    .offset(x: k * 1.5 + k * 30 * spread * (i % 2 == 0 ? 1 : -1), y: -k * 1.5 + abs(k) * 6 * spread)
            }
        }
        .frame(width: 260, height: 210)
        .accessibilityHidden(true)
    }
}

private struct TShuffling: View {
    let reduce: Bool
    let onDone: () -> Void
    @State private var a: CGFloat = 0
    var body: some View {
        VStack {
            Spacer()
            Text("Đang xào bài…").font(LAType.secondary).foregroundColor(zCream2).padding(.bottom, 8)
            TDeck(spread: a)
            Spacer().frame(height: 76)
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            if reduce { DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { onDone() }; return }
            withAnimation(.easeInOut(duration: 0.3).repeatCount(4, autoreverses: true)) { a = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { a = 0 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.35) { onDone() }
        }
    }
}

private let tFan = 21

private struct TPick: View {
    let spread: TarotSpread
    let picked: [Int]
    let question: String
    let onPick: (Int) -> Void
    @State private var touched = false
    var body: some View {
        let n = Int(spread.size)
        VStack(spacing: 0) {
            Text(n == 1 ? "Chọn một lá theo cảm giác" : "Chọn \(n) lá theo cảm giác").font(LAType.emphasis).foregroundColor(HubCream).padding(.top, 4).accessibilityAddTraits(.isHeader)
            Text("Đã chọn \(picked.count)/\(n)").font(LAType.label).foregroundColor(zCream2)
            if !question.trimmingCharacters(in: .whitespaces).isEmpty {
                Text("“\(question.trimmingCharacters(in: .whitespaces))”").font(LAType.secondary).foregroundColor(zCream2).multilineTextAlignment(.center).padding(.horizontal, 24).padding(.vertical, 6)
            }
            HStack(spacing: 12) {
                ForEach(Array(spread.positions.enumerated()), id: \.offset) { i, p in
                    VStack(spacing: 6) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8).stroke(HubGold.opacity(0.55), lineWidth: 1)
                            if i < picked.count { TCardBack().transition(.scale.combined(with: .opacity)) }
                        }
                        .aspectRatio(7.0 / 12.0, contentMode: .fit).frame(width: 92)
                        Text(p.name).font(LAType.label).foregroundColor(zCream2).multilineTextAlignment(.center).lineLimit(2)
                    }
                    .frame(width: 92)
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(i < picked.count ? "đã chọn" : "chưa chọn")
                }
            }
            .padding(.top, 16)
            Spacer()
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        ForEach(0..<tFan, id: \.self) { i in
                            let k = CGFloat(i - tFan / 2)
                            if !picked.contains(i) {
                                Button { touched = true; onPick(i) } label: { TCardBack().frame(width: 92) }
                                    .buttonStyle(.plain)
                                    .rotationEffect(.degrees(Double(k * 1.7)))
                                    .offset(x: CGFloat(i) * 44, y: 24 + k * k * 0.22)
                                    .accessibilityLabel("Lá úp, thứ \(i + 1) trên \(tFan)")
                                    .accessibilityHint("Chọn lá này")
                                    .transition(.opacity)
                            }
                            Color.clear.frame(width: 1, height: 1).offset(x: CGFloat(i) * 44 + 46).id(i)
                        }
                    }
                    .frame(width: 92 + 44 * CGFloat(tFan - 1), height: 230, alignment: .topLeading)
                    .padding(.horizontal, 24)
                }
                .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.07), .init(color: .black, location: 0.93), .init(color: .clear, location: 1)],
                                     startPoint: .leading, endPoint: .trailing))
                .onAppear { proxy.scrollTo(tFan / 2, anchor: .center) }
                .simultaneousGesture(DragGesture().onChanged { _ in touched = true })
            }
            Text(touched ? " " : "Vuốt ngang để xem thêm lá").font(LAType.label).foregroundColor(zCream2).padding(.top, 8).padding(.bottom, 20)
            Spacer().frame(maxHeight: 60)
        }
    }
}

private struct TReveal: View {
    let t: TarotText
    let spread: TarotSpread
    let r: TReading
    let onDone: () -> Void
    @State private var flipped: Set<Int> = []
    @State private var named: Set<Int> = []
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.dynamicTypeSize) private var dts

    private func flip(_ i: Int) {
        guard !flipped.contains(i) else { return }
        flipped.insert(i)
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduce ? 0 : 0.75)) { named.insert(i) }
    }

    var body: some View {
        let cards = r.cards.map { t.card(id: $0) }
        let cw: CGFloat = cards.count == 1 ? 136 : min((UIScreen.main.bounds.width - 24 - 24) / 3, 104)
        let all = flipped.count == cards.count
        VStack(spacing: 0) {
            Text(all ? "Ngắm các lá một chút" : "Chạm từng lá để lật").font(LAType.emphasis).foregroundColor(HubCream).padding(.top, 4).accessibilityAddTraits(.isHeader)
            Text(r.q.isEmpty ? "Chủ đề: \(t.topic(id: r.topic).name)" : "“\(r.q)”").font(LAType.secondary).foregroundColor(zCream2).multilineTextAlignment(.center)
                .padding(.horizontal, 24).padding(.vertical, 6)
            Spacer()
            HStack(alignment: .top, spacing: 12) {
                ForEach(Array(cards.enumerated()), id: \.offset) { i, c in
                    let pos = spread.positions[i].name
                    Button { flip(i) } label: {
                        VStack(spacing: 6) {
                            Text(pos).font(LAType.label).foregroundColor(zCream2).multilineTextAlignment(.center).lineLimit(2).frame(height: 40, alignment: .bottom)
                            TFlipCard(card: c, flipped: flipped.contains(i))
                            VStack(spacing: 2) {
                                if named.contains(i) {
                                    Text(c.artName).font(LAType.labelStrong).foregroundColor(HubCream).multilineTextAlignment(.center).lineLimit(2)
                                    ForEach(Array(c.kw.prefix(dts >= .xxLarge ? 2 : 3)), id: \.self) { Text($0).font(LAType.label).foregroundColor(HubGold).multilineTextAlignment(.center) }
                                }
                            }
                            .frame(minHeight: 100, alignment: .top)
                        }
                        .frame(width: cw)
                    }
                    .buttonStyle(.plain)
                    .disabled(flipped.contains(i))
                    .accessibilityLabel(flipped.contains(i) ? "\(pos): \(c.title), \(c.subtitle). \(c.scene)" : "\(pos): lá úp")
                    .accessibilityHint(flipped.contains(i) ? "" : "Lật lá")
                }
            }
            .padding(.horizontal, 12)
            Spacer()
            if all {
                TGoldButton(text: "Đọc lời giải", action: onDone).padding(.horizontal, 20).padding(.vertical, 16)
            } else {
                Button { cards.indices.forEach { flip($0) } } label: {
                    Text("Lật hết").font(LAType.secondaryStrong).foregroundColor(HubCream).padding(.horizontal, 16).frame(minHeight: 48)
                }
                .buttonStyle(.plain).padding(.vertical, 16)
            }
        }
    }
}

private struct TResult: View {
    let t: TarotText
    let spread: TarotSpread
    let r: TReading
    let repeated: Bool
    let onClose: () -> Void
    @ObservedObject private var store = TarotStore.shared
    @State private var open: String?
    @State private var note = ""

    var body: some View {
        let cards = r.cards.map { t.card(id: $0) }
        let cw: CGFloat = cards.count == 1 ? 136 : min((UIScreen.main.bounds.width - 24 - 24) / 3, 104)
        let risk = t.riskNote(question: r.q)
        let today = tarotToday()
        let age = store.ageDays(r, today.jd) ?? 0
        let p = r.date.split(separator: "-").compactMap { Int($0) }
        let at: String = {
            guard let ms = Double(r.id) else { return "" }
            let c = Calendar.current.dateComponents([.hour, .minute], from: Date(timeIntervalSince1970: ms / 1000))
            return String(format: " · trải lúc %d:%02d", c.hour ?? 0, c.minute ?? 0)
        }()
        ScrollView {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(Array(cards.enumerated()), id: \.offset) { i, card in
                        Button { open = card.id } label: {
                            VStack(spacing: 4) {
                                Text(spread.positions[i].name).font(LAType.label).foregroundColor(zCream2).multilineTextAlignment(.center).lineLimit(2).frame(height: 40, alignment: .bottom)
                                TCardFace(card: card)
                                Text(card.artName).font(LAType.labelStrong).foregroundColor(HubCream).multilineTextAlignment(.center).lineLimit(2).frame(height: 40, alignment: .top)
                            }
                            .frame(width: cw)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(spread.positions[i].name): \(card.title). \(card.scene)")
                        .accessibilityHint("Xem lá")
                    }
                }
                .padding(.horizontal, 12).padding(.bottom, 12)
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(t.topic(id: r.topic).name) · \(p.count == 3 ? "\(p[2])/\(p[1])/\(p[0])" : r.date)\(at)").font(LAType.label).foregroundColor(LAColor.ink3)
                        if !r.q.isEmpty { Text("“\(r.q)”").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                        if repeated { Text(t.repeat).font(LAType.label).foregroundColor(LAColor.ink3).padding(.top, 4).fixedSize(horizontal: false, vertical: true) }
                    }
                    if age >= 30 { TCallout(label: "Nhìn lại", text: "Đã \(age) ngày từ lần trải này. Điều gì đã đổi khác? Bạn có thể ghi thêm vào ô Cảm nhận ở cuối trang.") }
                    if let risk {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "info.circle").foregroundColor(LAColor.ink2)
                            Text(risk).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 12).fill(tWarm))
                    }
                    if spread.id == "lean", let card = cards.first {
                        if risk != nil {
                            Text("Với phần của bạn trong chuyện này").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                            Text("Lá nghiêng, ở phía bạn: \(card.leanTitle)").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                        } else {
                            Text(card.leanTitle).font(LAType.title).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
                        }
                        Text(t.leanText(card: card, risk: risk != nil)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        TPart(head: "Vì sao \(card.title) nghiêng như vậy", text: card.leanWhy)
                        TPart(head: "Với điều bạn đang cân nhắc", text: card.topic(t: "decide"))
                        TCallout(label: "Tự hỏi", text: Tarot.shared.askLine(t: t, spreadId: spread.id, ids: r.cards, topic: r.topic))
                        if let a = Tarot.shared.smallAct(t: t, spreadId: spread.id, ids: r.cards, topic: r.topic) { TCallout(label: "Một việc nhỏ", text: a) }
                        Text(t.leanNote).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Tổng hợp").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                            ForEach(Array(Tarot.shared.synthesis(t: t, spreadId: spread.id, ids: r.cards, topic: r.topic, question: r.q).enumerated()), id: \.offset) { k, s in
                                Text(s).font(k == 0 ? LAType.secondaryStrong : LAType.secondary).foregroundColor(k == 0 ? LAColor.ink : LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        ForEach(Array(cards.enumerated()), id: \.offset) { i, card in
                            let pos = spread.positions[i]
                            HStack(alignment: .top, spacing: 12) {
                                Button { open = card.id } label: { TCardFace(card: card, small: true, corner: 5).frame(width: 44) }
                                    .buttonStyle(.plain).accessibilityLabel("Xem lá \(card.title)")
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pos.name.uppercased()).font(LAType.labelStrong).tracking(0.3).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
                                    (Text(card.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) + Text("  ·  \(card.subtitle)").font(LAType.label).foregroundColor(LAColor.ink3))
                                    Text(pos.intro).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                                    Text(card.topic(t: r.topic)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        TCallout(label: "Tự hỏi", text: Tarot.shared.askLine(t: t, spreadId: spread.id, ids: r.cards, topic: r.topic))
                        if let a = Tarot.shared.smallAct(t: t, spreadId: spread.id, ids: r.cards, topic: r.topic) { TCallout(label: "Một việc nhỏ", text: a) }
                    }
                    // Lối hỏi Thầy nằm ngay trong lời giải: Thầy nhận cả lần trải (kiểu trải, chủ đề, câu hỏi, từng lá, lời app).
                    NavigationLink {
                        ThayView(screen: "Tarot: \(spread.name)", suggestions: TarotThay.shared.suggestions(spreadId: spread.id),
                                 extra: { [r] in TarotThay.shared.context(t: t, spreadId: r.spread, ids: r.cards, topic: r.topic, question: r.q, date: r.date) })
                    } label: {
                        HStack(spacing: 12) {
                            ThayAvatar(size: 40)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Hỏi Thầy về lần trải này").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                Text("Thầy đọc các lá bạn vừa rút và cùng bạn ngẫm").font(LAType.label).foregroundColor(LAColor.ink2)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 56)
                        .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Hỏi Thầy Lão Đại")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cảm nhận của bạn").font(LAType.label).foregroundColor(LAColor.ink2)
                        TextField("Điều gì chạm vào bạn trong lần trải này?", text: $note, axis: .vertical)
                            .font(LAType.secondary).foregroundColor(LAColor.ink).lineLimit(3...8)
                            .padding(12).background(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1.5))
                            .onChange(of: note) { v in store.saveNote(r.id, v) }
                    }
                    Text("Ghi chú tự lưu trên máy, chỉ mình bạn xem. Sau 30 ngày, trang Tarot sẽ mời bạn nhìn lại lần trải này.").font(LAType.label).foregroundColor(LAColor.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(action: onClose) {
                        Text("Xong").font(LAType.bodyStrong).foregroundColor(.white).frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                    }
                    .buttonStyle(.plain)
                    Text(t.disclaimer).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 40)
                .frame(maxWidth: .infinity, minHeight: UIScreen.main.bounds.height * 0.7, alignment: .top)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper).padding(.bottom, -60).ignoresSafeArea(edges: .bottom))
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear { note = r.note }
        .sheet(item: Binding(get: { open.map { TCardId(id: $0) } }, set: { open = $0?.id })) { c in TCardSheet(t: t, card: t.card(id: c.id)) }
    }
}
