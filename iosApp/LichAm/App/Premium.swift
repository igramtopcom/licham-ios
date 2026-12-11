import SwiftUI

/// Lượt xem đầy đủ miễn phí theo công cụ (Trial Android, SPEC-033): mỗi lượt mở một mục, xem lại được mãi.
enum Trial: String {
    case pick, datten, huong

    /// Số lượt (PremiumConfig.trialCount Android).
    var count: Int {
        switch self {
        case .huong: return 1
        case .pick: return 1
        case .datten: return 3
        }
    }

    var toolName: String {
        switch self { case .pick: return "Chọn ngày"; case .datten: return "Đặt tên"; case .huong: return "Xem hướng" }
    }

    var unitName: String {
        switch self {
        case .pick: return "một việc, dùng cho mọi tuổi trong nhà"
        case .datten: return "một tên"
        case .huong: return "một việc, cho mọi người trong nhà"
        }
    }
}

/// Nguồn của Plus (PlusKind Android). [forever]: không hết hạn.
enum PlusKind: String {
    case year, yearPrepaid, lifetime
    /// Gói "vô hạn lá số" của bản cũ (Flutter) chuyển sang.
    case legacy

    var forever: Bool { self == .lifetime || self == .legacy }

    var label: String {
        switch self {
        case .year: return "Plus năm"
        case .yearPrepaid: return "Plus năm trả trước"
        case .lifetime, .legacy: return "Plus trọn đời"
        }
    }
}

/// Khóa mục dùng chung giữa các công cụ (Items Android).
enum PItem {
    /// Lá số: gắn ngày sinh dương và giới tính (sửa tên, giờ sinh không đổi khóa).
    static func laso(_ y: Int, _ m: Int, _ d: Int, male: Bool) -> String { "laso:\(y)-\(m)-\(d)-\(male ? "m" : "f")" }
    /// Chọn ngày theo việc, mọi tuổi, dùng mãi. Việc cưới chung một khóa (Dạm ngõ theo Cưới hỏi); việc làm nhà cũng vậy
    /// (Nhập trạch, Yểm trấn theo Động thổ).
    static func pick(_ code: String) -> String { "pick." + (pickGroup[code] ?? code) }
    private static let pickGroup = ["DINH_HON": "CUOI_HOI", "NHAP_TRACH": "DONG_THO", "YEM_TRAN": "DONG_THO"]
    /// Cả công cụ Đặt tên cho con (món mua lẻ).
    static let datten = "datten"
}

/// Quyền dùng phần đầy đủ trên iPhone (Premium Android, SPEC-033): Lịch Âm Plus và mua lẻ qua App Store ([Store]), lượt xem đầy đủ miễn phí,
/// mục giữ lại sau Plus. Lưu ở UserDefaults (theo bản sao lưu iCloud của máy); nguồn đúng của Plus là App Store, bản lưu ở đây để app chạy offline.
/// Giá, gói giữ đúng SPEC-033, không đổi ở đây.
final class Premium: ObservableObject {
    static let shared = Premium()
    private let d = UserDefaults.standard
    /// Thuê bao tự gia hạn: tin bản lưu thêm chừng này sau ngày hết kỳ (máy để offline lâu, App Store chưa báo kỳ mới).
    private let subGrace: TimeInterval = 45 * 86_400
    /// Lá số đã mua mà sửa ngày sinh, giới tính: số lần được chuyển khóa (phòng nhập nhầm).
    static let lasoRebinds = 2

    /// Mục đã mở bằng lượt miễn phí, theo khóa mục (vd "huong.GIUONG").
    @Published private(set) var kept: Set<String>
    /// Mục đã sở hữu: mua lẻ (Đặt tên, lá số, việc Chọn ngày) hoặc giữ lại sau Plus.
    @Published private(set) var items: Set<String>
    /// Lượt mở chưa gắn vào mục nào, theo mã món tiêu hao (la_so_1, chon_ngay_dai_su).
    @Published private(set) var credits: [String: Int]
    @Published private(set) var plus: PlusKind?
    /// Hết kỳ Plus năm (nil: trọn đời hoặc chưa rõ).
    @Published private(set) var plusUntil: Date?
    @Published private(set) var plusAutoRenew: Bool

    private init() {
        let d = UserDefaults.standard
        if d.string(forKey: "qa_plus") == "reset" {
            ["premium.kept", "premium.items", "premium.credits", "premium.orders", "premium.plus", "premium.plusUntil", "premium.autoRenew", "premium.rebinds"]
                .forEach { d.removeObject(forKey: $0) }
        }
        kept = Set(d.stringArray(forKey: "premium.kept") ?? [])
        items = Set(d.stringArray(forKey: "premium.items") ?? [])
        credits = (d.dictionary(forKey: "premium.credits") as? [String: Int]) ?? [:]
        plus = d.string(forKey: "premium.plus").flatMap(PlusKind.init(rawValue:))
        plusUntil = d.object(forKey: "premium.plusUntil") as? Date
        plusAutoRenew = d.bool(forKey: "premium.autoRenew")
        // Bản thử nghiệm (qa_thanks): như vừa mua, để chụp màn cảm ơn và trạng thái Plus ở Cá nhân.
        switch d.string(forKey: "qa_thanks") {
        case "plus_nam": plus = .year; plusAutoRenew = true; plusUntil = Calendar(identifier: .gregorian).date(byAdding: .year, value: 1, to: Date())
        case "plus_tron_doi": plus = .lifetime
        default: break
        }
    }

    /// Cờ thử nghiệm: "plus" coi như có Plus, "free" coi như không.
    private var qa: String? { d.string(forKey: "qa_plus") }

    /// Plus còn hiệu lực theo bản lưu (không tính cờ thử nghiệm).
    var plusAlive: Bool {
        guard let k = plus else { return false }
        if k.forever { return true }
        guard let u = plusUntil else { return true }
        return Date() < u.addingTimeInterval(plusAutoRenew ? subGrace : 0)
    }

    var isPlus: Bool {
        if qa == "plus" || ProfileStore.shared.full { return true }
        if qa == "free" { return false }
        return plusAlive
    }

    /// Đã sở hữu mục (mua lẻ hoặc giữ lại sau Plus); không tính Plus.
    func owns(_ item: String) -> Bool { items.contains(item) }

    func open(_ item: String) -> Bool { isPlus || owns(item) || kept.contains(item) }

    func trialLeft(_ t: Trial) -> Int { max(0, t.count - kept.filter { $0.hasPrefix(t.rawValue + ".") }.count) }

    func canTry(_ item: String, _ t: Trial) -> Bool { !open(item) && trialLeft(t) > 0 }

    /// Dùng một lượt cho [item]; mục đã mở thì không trừ. Trả true khi mục đã mở.
    @discardableResult
    func useTrial(_ t: Trial, _ item: String) -> Bool {
        if open(item) { return true }
        guard trialLeft(t) > 0 else { return false }
        kept.insert(item)
        d.set(Array(kept), forKey: "premium.kept")
        return true
    }

    /// Dòng nhỏ báo lượt còn lại; nil khi hết hoặc đã có Plus.
    func trialNote(_ t: Trial) -> String? {
        if isPlus { return nil }
        let n = trialLeft(t)
        return n > 0 ? "Bạn có \(n) lượt xem đầy đủ miễn phí" : nil
    }

    static func item(_ t: Trial, _ key: String) -> String { "\(t.rawValue).\(key)" }

    /// Giữ lại mục đang xem đầy đủ nhờ Plus: hết Plus vẫn xem được (SPEC-033 §3). Gọi khi mở phần đầy đủ; bỏ qua ở chế độ thử nghiệm.
    func keep(_ item: String) {
        guard plusAlive, qa == nil, !ProfileStore.shared.full, !owns(item) else { return }
        grant(item)
    }

    // MARK: Ghi quyền (từ Store)

    func grant(_ item: String) {
        guard !items.contains(item) else { return }
        items.insert(item)
        d.set(Array(items), forKey: "premium.items")
    }

    func revoke(_ item: String) {
        guard items.remove(item) != nil else { return }
        d.set(Array(items), forKey: "premium.items")
    }

    func setPlus(_ kind: PlusKind?, until: Date? = nil, autoRenew: Bool = false) {
        plus = kind; plusUntil = kind?.forever == true ? nil : until; plusAutoRenew = autoRenew
        d.set(kind?.rawValue, forKey: "premium.plus")
        d.set(plusUntil, forKey: "premium.plusUntil")
        d.set(autoRenew, forKey: "premium.autoRenew")
    }

    func credit(_ product: String) -> Int { credits[product] ?? 0 }

    /// Cộng [count] lượt cho giao dịch [order]; mỗi giao dịch chỉ cộng một lần (App Store có thể báo lại). Trả true nếu là giao dịch mới.
    @discardableResult
    func addCredit(_ product: String, order: String, count: Int = 1) -> Bool {
        var seen = Set(d.stringArray(forKey: "premium.orders") ?? [])
        guard !seen.contains(order) else { return false }
        seen.insert(order)
        d.set(Array(seen), forKey: "premium.orders")
        credits[product] = credit(product) + count
        d.set(credits, forKey: "premium.credits")
        return true
    }

    /// Dùng một lượt của [product] để mở [item] mãi mãi (lá số, việc Chọn ngày). Mục đã mở thì không trừ lượt.
    @discardableResult
    func useCredit(_ product: String, _ item: String) -> Bool {
        if owns(item) { return true }
        let n = credit(product)
        guard n > 0 else { return false }
        credits[product] = n - 1
        d.set(credits, forKey: "premium.credits")
        grant(item)
        return true
    }

    /// Lá số đã mua mà sửa ngày sinh, giới tính: chuyển quyền sang khóa mới, tối đa [lasoRebinds] lần mỗi lá. Trả true nếu đã chuyển.
    @discardableResult
    func rebindLaso(_ old: String, _ new: String) -> Bool {
        guard old != new, items.contains(old), !items.contains(new) else { return items.contains(new) }
        var counts = (d.dictionary(forKey: "premium.rebinds") as? [String: Int]) ?? [:]
        let used = counts[old] ?? 0
        guard used < Self.lasoRebinds else { return false }
        counts[old] = nil
        counts[new] = used + 1
        d.set(counts, forKey: "premium.rebinds")
        items.remove(old)
        items.insert(new)
        d.set(Array(items), forKey: "premium.items")
        return true
    }

    /// Số lần còn được chuyển khóa lá số đã mua [item] (sửa ngày sinh, giới tính).
    func rebindsLeft(_ item: String) -> Int {
        max(0, Self.lasoRebinds - (((d.dictionary(forKey: "premium.rebinds") as? [String: Int]) ?? [:])[item] ?? 0))
    }

    /// Mã tài khoản ngẫu nhiên của máy (cùng mã gửi Worker Thầy, x-licham-account): đi kèm giao dịch App Store (appAccountToken).
    var accountUUID: UUID {
        var hex = d.string(forKey: "thay.account") ?? ""
        if hex.count != 32 {
            hex = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
            d.set(hex, forKey: "thay.account")
        }
        let c = Array(hex)
        let s = "\(String(c[0..<8]))-\(String(c[8..<12]))-\(String(c[12..<16]))-\(String(c[16..<20]))-\(String(c[20..<32]))"
        return UUID(uuidString: s) ?? UUID()
    }
}

/// Hỏi dùng lượt xem đầy đủ miễn phí (TrialDialog Android): gắn vào màn có mục khóa. [onOpened] chạy khi mục đã mở bằng lượt.
struct UnlockAsk: Identifiable {
    let id = UUID()
    let trial: Trial
    let item: String
    /// "hướng giường", "việc Cưới hỏi".
    let what: String
    var onOpened: () -> Void = {}
}

/// Người dùng bấm mục bị khóa (Paywall.unlock Android): còn lượt xem đầy đủ miễn phí của [trial] cho [item] thì hỏi trước khi dùng;
/// không thì mở màn trả phí [o] (hết lượt thì màn nói rõ ở đầu).
func unlock(_ o: PaywallOffer, trial: Trial? = nil, item: String? = nil, what: String = "", ask: inout UnlockAsk?, offer: inout PaywallOffer?, onOpened: @escaping () -> Void = {}) {
    if let t = trial, let it = item, Premium.shared.canTry(it, t) { ask = UnlockAsk(trial: t, item: it, what: what, onOpened: onOpened) }
    else { offer = o.spent(trial) }
}

extension View {
    /// Đang xem phần đầy đủ của [item] nhờ Plus: giữ lại mục, hết Plus vẫn xem được (Premium.keep Android, SPEC-033 §3).
    func keepPlus(_ item: String, _ full: Bool) -> some View {
        task(id: "\(item)|\(full)") { if full { Premium.shared.keep(item) } }
    }

    /// Hộp hỏi dùng lượt xem đầy đủ miễn phí và màn trả phí của màn này.
    func unlockAlerts(_ ask: Binding<UnlockAsk?>, offer: Binding<PaywallOffer?>) -> some View {
        self
            .alert("Dùng lượt xem đầy đủ miễn phí?", isPresented: Binding(get: { ask.wrappedValue != nil }, set: { if !$0 { ask.wrappedValue = nil } }), presenting: ask.wrappedValue) { a in
                Button("Để sau", role: .cancel) {}
                Button("Dùng lượt") { if Premium.shared.useTrial(a.trial, a.item) { a.onOpened() } }
            } message: { a in
                Text("Mở đầy đủ \(a.what), xem lại được mãi. \(a.trial.toolName) có \(Premium.shared.trialLeft(a.trial)) lượt xem đầy đủ miễn phí, mỗi lượt mở \(a.trial.unitName).")
            }
            .paywall(offer)
    }
}

/// Thẻ mời ở cuối phần miễn phí (PlusInvite Android, SPEC-033 §5): phần đầy đủ có gì, một nút; nền nhạt, không đỏ.
/// Không đặt cạnh tin xấu, ở màn thờ cúng hay việc tang.
struct PlusInvite: View {
    let title: String
    let text: String
    var button = "Xem đầy đủ"
    var items: [String] = []
    var note: String? = nil
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles").font(.system(size: 19)).foregroundColor(LAColor.lunar)
                Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink)
            }
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink2)
            ForEach(items, id: \.self) { line in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundColor(LAColor.acc)
                    Text(line).font(LAType.secondary).foregroundColor(LAColor.ink)
                }
            }
            Button(action: action) {
                Text(button).font(LAType.bodyStrong).foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
            }
            .buttonStyle(.plain)
            if let n = note { Text(n).font(LAType.label).foregroundColor(LAColor.ink2) }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(LAColor.accLine.opacity(0.6), lineWidth: 1))
    }
}
