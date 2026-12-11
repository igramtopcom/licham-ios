import StoreKit
import SwiftUI

/// Mã sản phẩm App Store, giá dự phòng (SPEC-033 §3, PremiumConfig Android). Giá thật luôn lấy từ App Store để khớp App Store Connect.
/// Chủ sản phẩm tạo các sản phẩm này trong App Store Connect đúng mã dưới đây; tệp iosApp/LichAm.storekit dùng cùng mã để thử trong Xcode.
enum StoreID {
    /// Thuê bao tự gia hạn, nhóm "Lịch Âm Plus". Không có gói tháng lúc ra mắt.
    static let year = "plus_nam"
    /// Thuê bao không tự gia hạn (Non-Renewing Subscription): 1 năm, hết năm tự dừng.
    static let yearPrepaid = "plus_nam_tra_truoc"
    /// Không tiêu hao: Plus mãi mãi.
    static let lifetime = "plus_tron_doi"
    /// Không tiêu hao: mở Đặt tên cho con mãi.
    static let datten = "dat_ten_con"
    /// Tiêu hao: mỗi lần mở một lá số (gắn ngày sinh dương, giới tính).
    static let laso = "la_so_1"
    /// Tiêu hao: mỗi lần mở một việc Chọn ngày, mọi tuổi, dùng mãi.
    static let pick = "chon_ngay_dai_su"
    /// Tiêu hao: gói Hỏi Thầy 30 ngày. Chưa bán trên iPhone: Worker licham-laodai chưa xác minh giao dịch App Store.
    static let thay = "hoi_thay_thang"

    /// Món của bản cũ (Flutter 2.x, cùng mã ứng dụng): không bán, nhưng giao dịch vẫn có thể tới (vô hạn lá số còn trên Apple ID;
    /// gói lá số mua dở lúc cập nhật app). Quy đổi như Android: vô hạn lá số thành Plus trọn đời; gói lá số cộng 1, 7, 15 lượt mở lá số.
    static let v2Unlimited = "com.rvn.licham.vohanlaso"
    static let v2Packs = ["com.rvn.licham.1laso": 1, "com.rvn.licham.5laso": 7, "com.rvn.licham.10laso": 15]

    /// Món bán trên iPhone (hỏi giá App Store).
    static let sale = [year, yearPrepaid, lifetime, datten, laso, pick]
    static let consumable: Set<String> = [laso, pick]

    /// Lượt mở giao dịch [product] cộng: (mã món của lượt, số lượt); nil nếu không phải món cộng lượt.
    static func credits(_ product: String) -> (String, Int)? {
        if consumable.contains(product) { return (product, 1) }
        if let n = v2Packs[product] { return (laso, n) }
        return nil
    }

    /// Giá dự phòng (đồng) khi App Store chưa trả giá.
    static let fallback = [year: 199_000, yearPrepaid: 199_000, lifetime: 499_000, laso: 79_000, pick: 49_000, datten: 79_000, thay: 49_000]
    /// Giá trọn đời thường; giá App Store thấp hơn thì màn trả phí ghi "giá mừng xuân".
    static let lifetimeList = 499_000

    static func vnd(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "."
        f.usesGroupingSeparator = true
        return (f.string(from: NSNumber(value: n)) ?? "\(n)") + "đ"
    }
}

/// Món vừa mua: [product] mã App Store, [plus] loại Plus nếu là gói Plus, [target] mục vừa mở (món tiêu hao), [count] số lượt vừa cộng.
struct StoreThanks: Equatable {
    let product: String
    let plus: PlusKind?
    let target: String?
    var count = 1
}

/// StoreKit 2 cho Lịch Âm Plus và mua lẻ (Billing Android).
/// - Mở app và mỗi lần quay lại app: đọc quyền đang có từ App Store ([refresh]); khôi phục khi đổi máy cũng đi đường này.
/// - Món tiêu hao (lá số, chọn ngày): cộng một lượt mở vào [Premium.addCredit] rồi mới kết thúc giao dịch, sau đó dùng lượt cho đúng mục đã chọn
///   lúc bấm mua; app bị tắt giữa chừng thì App Store gửi lại giao dịch qua StoreKit.Transaction.updates, lượt vẫn còn.
/// - Chỉ tin giao dịch App Store đã ký và xác minh được (VerificationResult.verified). Chưa xác minh qua máy chủ: Plus chỉ mở nội dung trên máy.
@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    @Published private(set) var products: [String: Product] = [:]
    /// Câu báo ngắn (đang chờ, lỗi, đã khôi phục).
    @Published var message: String?
    /// Vừa mua xong trong phiên này: màn trả phí chuyển sang màn cảm ơn.
    @Published var thanks: StoreThanks?
    /// Mã món đang mở bảng mua của App Store.
    @Published private(set) var buying: String?
    @Published private(set) var restoring = false

    private var asked = false
    private var updates: Task<Void, Never>?
    private var pendingTarget: [String: String] = [:]
    /// Mục đã mở theo mã giao dịch: app đọc lại quyền lúc bảng mua đóng (resume) có thể xử lý giao dịch trước bước mua,
    /// màn cảm ơn của bước mua vẫn nói đúng mục vừa mở.
    private var opened: [UInt64: String] = [:]
    private let d = UserDefaults.standard

    private init() {
        // Bản thử nghiệm (qa_thanks=<mã món>): hiện màn cảm ơn như vừa mua, không qua App Store.
        if let id = d.string(forKey: "qa_thanks"), !id.isEmpty {
            thanks = StoreThanks(product: id, plus: id == StoreID.year ? PlusKind.year : id == StoreID.lifetime ? PlusKind.lifetime : nil,
                                 target: StoreID.consumable.contains(id) ? "qa" : nil)
        }
    }

    /// Gọi một lần khi mở app: nghe giao dịch App Store gửi tới (mua ở máy khác, gia hạn, hoàn tiền, Hỏi phụ huynh xong), hỏi giá, đọc quyền.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await r in StoreKit.Transaction.updates { await self?.handle(r, fresh: false) }
        }
        Task { await load(); await refresh() }
    }

    /// Quay lại app: cập nhật quyền; chưa có giá (mất mạng lúc mở app) thì hỏi lại giá.
    func resume() {
        guard updates != nil else { return }
        Task { if products.isEmpty { await load() }; await refresh() }
    }

    func load() async {
        do {
            let list = try await Product.products(for: StoreID.sale)
            var m = products
            for p in list { m[p.id] = p }
            products = m
            asked = true
        } catch {
            NSLog("Store: chưa tải được giá \(error)")
        }
    }

    /// Giá hiển thị: giá App Store nếu đã tải, không thì giá dự phòng.
    func price(_ id: String) -> String { products[id]?.displayPrice ?? StoreID.fallback[id].map(StoreID.vnd) ?? "" }

    /// Giá bằng đồng để tính dòng so sánh: giá App Store nếu đã tải (chỉ khi tính bằng VND), không thì giá dự phòng.
    func amount(_ id: String) -> Int? {
        guard let p = products[id] else { return StoreID.fallback[id] }
        return p.priceFormatStyle.currencyCode == "VND" ? NSDecimalNumber(decimal: p.price).intValue : nil
    }

    /// Mở bảng mua của App Store. [target]: mục mở cho món tiêu hao (khóa lá số, khóa việc Chọn ngày).
    func buy(_ id: String, target: String? = nil) async {
        guard buying == nil else { return }
        if products[id] == nil { await load() }
        guard let p = products[id] else {
            message = asked ? "Gói này chưa mở bán trên App Store. Bạn thử lại sau nhé." : "Chưa kết nối được App Store. Kiểm tra mạng rồi thử lại."
            return
        }
        buying = id
        defer { buying = nil }
        if let t = target { pendingTarget[id] = t }
        do {
            switch try await p.purchase(options: [.appAccountToken(Premium.shared.accountUUID)]) {
            case .success(let v): await handle(v, fresh: true)
            case .pending:
                message = "Giao dịch đang chờ xác nhận (có khi chờ người lớn trong Chia sẻ trong gia đình đồng ý). Lịch Âm sẽ mở khi App Store báo xong."
            case .userCancelled: pendingTarget[id] = nil
            @unknown default: break
            }
        } catch {
            pendingTarget[id] = nil
            message = failMessage(error)
        }
    }

    /// Người dùng bấm "Lấy lại gói đã mua": đồng bộ với App Store (có thể hỏi đăng nhập Apple ID), đọc lại quyền, báo kết quả.
    func restore() async {
        guard !restoring else { return }
        restoring = true
        defer { restoring = false }
        do { try await AppStore.sync() } catch {
            if let e = error as? StoreKitError, case .userCancelled = e { return }
            message = "Chưa kiểm tra được với App Store. Kiểm tra mạng rồi thử lại."
            return
        }
        await refresh()
        message = restoreMessage()
    }

    private func restoreMessage() -> String {
        let pm = Premium.shared
        let datten = pm.owns(PItem.datten)
        let head: String
        if let k = pm.plus, pm.plusAlive {
            head = datten ? "Đã lấy lại \(k.label) và Đặt tên cho con." : "Đã lấy lại \(k.label)."
        } else if datten {
            head = "Đã lấy lại Đặt tên cho con. App Store chưa thấy gói Plus nào của Apple ID này."
        } else {
            head = "App Store chưa thấy gói nào của Apple ID này. Kiểm tra bạn đang đăng nhập đúng Apple ID đã mua."
        }
        let local = pm.items.contains { $0.hasPrefix("laso:") || $0.hasPrefix("pick.") } || pm.credits.values.contains { $0 > 0 }
        return head + (local ? " Lá số, việc chọn ngày mua lẻ vẫn ở trên máy này." : "")
    }

    /// Đọc quyền đang có từ App Store. Plus năm vắng mặt nghĩa là hết hạn; trọn đời, Đặt tên chỉ gỡ khi App Store báo đã hoàn tiền.
    func refresh() async {
        let pm = Premium.shared
        var kind: PlusKind?
        var until: Date?
        var renew = false
        for await r in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let t) = r, t.revocationDate == nil else { continue }
            switch t.productID {
            case StoreID.lifetime: kind = .lifetime; until = nil; renew = false
            case StoreID.v2Unlimited: if kind != .lifetime { kind = .legacy; until = nil; renew = false }
            case StoreID.year where kind?.forever != true:
                kind = .year; until = t.expirationDate; renew = await willRenew()
            case StoreID.datten: pm.grant(PItem.datten)
            default: break
            }
        }
        // Năm trả trước: mỗi lần mua nối thêm 1 năm kể từ lúc hết kỳ trước (hoặc lúc mua, nếu đã hết).
        if kind == nil, let end = await prepaidEnd(), end > Date() { kind = .yearPrepaid; until = end }
        if let k = kind {
            pm.setPlus(k, until: until, autoRenew: renew)
        } else if let cur = pm.plus {
            // Quyền bản cũ (legacy) giữ nguyên như Android; trọn đời chỉ gỡ khi App Store báo đã hoàn tiền.
            if !cur.forever {
                pm.setPlus(nil)
            } else if cur == .lifetime, await revoked(StoreID.lifetime) {
                pm.setPlus(nil)
            }
        }
        if pm.owns(PItem.datten), await revoked(StoreID.datten) { pm.revoke(PItem.datten) }
        // Giao dịch tiêu hao chưa kết thúc (app tắt giữa chừng): cộng lượt rồi kết thúc.
        for await r in StoreKit.Transaction.unfinished {
            guard case .verified(let t) = r, StoreID.credits(t.productID) != nil else { continue }
            // Giao dịch đã hoàn tiền: chỉ kết thúc (không gọi handle, tránh handle gọi lại refresh mãi).
            if t.revocationDate != nil { await t.finish() } else { await handle(r, fresh: false) }
        }
    }

    private func prepaidEnd() async -> Date? {
        var list: [StoreKit.Transaction] = []
        for await r in StoreKit.Transaction.all {
            if case .verified(let t) = r, t.productID == StoreID.yearPrepaid, t.revocationDate == nil { list.append(t) }
        }
        let cal = Calendar(identifier: .gregorian)
        var end: Date?
        for t in list.sorted(by: { $0.purchaseDate < $1.purchaseDate }) {
            let from = max(end ?? t.purchaseDate, t.purchaseDate)
            end = cal.date(byAdding: .year, value: 1, to: from)
        }
        return end
    }

    private func revoked(_ id: String) async -> Bool {
        guard let r = await StoreKit.Transaction.latest(for: id), case .verified(let t) = r else { return false }
        return t.revocationDate != nil
    }

    private func willRenew() async -> Bool {
        guard let sub = products[StoreID.year]?.subscription, let list = try? await sub.status else { return true }
        for s in list where s.state == .subscribed || s.state == .inGracePeriod || s.state == .inBillingRetryPeriod {
            if case .verified(let info) = s.renewalInfo { return info.willAutoRenew }
        }
        return true
    }

    /// Một giao dịch App Store gửi tới. [fresh]: vừa mua trong phiên này (hiện màn cảm ơn).
    private func handle(_ r: VerificationResult<StoreKit.Transaction>, fresh: Bool) async {
        guard case .verified(let t) = r else {
            if fresh { message = "App Store chưa xác nhận được giao dịch này. Bạn bấm Lấy lại gói đã mua, hoặc thử lại sau ít phút." }
            return
        }
        let id = t.productID
        if t.revocationDate != nil {
            // Hoàn tiền: kết thúc trước rồi mới đọc lại quyền (refresh duyệt giao dịch chưa kết thúc, không gặp lại giao dịch này).
            // Trọn đời, Đặt tên gỡ theo App Store; lượt, lá số, việc đã mở giữ nguyên như Android.
            await t.finish()
            await refresh()
            return
        }
        var thanks: StoreThanks?
        switch id {
        case StoreID.year, StoreID.yearPrepaid, StoreID.lifetime, StoreID.v2Unlimited:
            await refresh()
            thanks = StoreThanks(product: id, plus: Premium.shared.plus, target: nil)
        case StoreID.datten:
            Premium.shared.grant(PItem.datten)
            thanks = StoreThanks(product: id, plus: nil, target: nil)
        default:
            guard let credit = StoreID.credits(id) else {
                // Món lạ (vd gói Hỏi Thầy khi Worker chưa nhận giao dịch App Store): không cấp, không kết thúc.
                NSLog("Store: giao dịch món lạ \(id), chưa cấp")
                if fresh { message = "Món này chưa mở được trên iPhone. Bạn có thể yêu cầu Apple hoàn tiền ở reportaproblem.apple.com." }
                return
            }
            let (kind, n) = credit
            // Cộng lượt trước, kết thúc sau: lỗi giữa chừng không làm mất tiền của người dùng.
            Premium.shared.addCredit(kind, order: String(t.id), count: n)
            var target = opened[t.id]
            if target == nil, let p = pendingTarget.removeValue(forKey: id) {
                Premium.shared.useCredit(kind, p)
                opened[t.id] = p
                target = p
            }
            thanks = StoreThanks(product: id, plus: nil, target: target, count: n)
        }
        await t.finish()
        if fresh { self.thanks = thanks }
    }

    private func failMessage(_ e: Error) -> String {
        if let se = e as? StoreKitError {
            switch se {
            case .networkError: return "Mất kết nối với App Store. Kiểm tra mạng rồi thử lại."
            case .notAvailableInStorefront: return "Gói này chưa bán ở quốc gia của Apple ID đang dùng."
            case .userCancelled: return "Đã hủy mua."
            default: break
            }
        }
        if let pe = e as? Product.PurchaseError, case .purchaseNotAllowed = pe {
            return "Máy này đang tắt mua trong app (Thời gian sử dụng, giới hạn nội dung). Bật lại trong Cài đặt rồi thử lại."
        }
        return "App Store chưa nhận được thanh toán. Bạn thử lại, hoặc đổi cách trả tiền trong Cài đặt, Apple ID, Thanh toán và giao hàng."
    }

    func clearThanks() { thanks = nil }
}
