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

/// Phần đầy đủ trên iPhone (Premium Android): Plus và mua lẻ làm cùng StoreKit ở đợt sau; tới khi đó chỉ có lượt xem đầy đủ
/// miễn phí (lưu trên máy) và cờ qa_full của CI. Giá, gói giữ đúng SPEC-033, không đổi ở đây.
final class Premium: ObservableObject {
    static let shared = Premium()
    private let d = UserDefaults.standard

    /// Mục đã mở bằng lượt miễn phí, theo khóa mục (vd "huong.GIUONG").
    @Published private(set) var kept: Set<String>

    private init() {
        if d.string(forKey: "qa_plus") == "reset" { d.removeObject(forKey: "premium.kept") }
        kept = Set(d.stringArray(forKey: "premium.kept") ?? [])
    }

    var isPlus: Bool { ProfileStore.shared.full || d.string(forKey: "qa_plus") == "plus" }

    func open(_ item: String) -> Bool { isPlus || kept.contains(item) }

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
}

/// Hỏi dùng lượt / báo Plus sắp có (Paywall Android): gắn vào màn có mục khóa.
struct UnlockAsk: Identifiable {
    let id = UUID()
    let trial: Trial
    let item: String
    /// "hướng giường", "việc Cưới hỏi".
    let what: String
}

extension View {
    /// Hộp hỏi dùng lượt xem đầy đủ miễn phí; hết lượt thì báo Lịch Âm Plus sắp có trên iPhone.
    func unlockAlerts(_ ask: Binding<UnlockAsk?>, plusSoon: Binding<Bool>) -> some View {
        self
            .alert("Dùng lượt xem đầy đủ miễn phí?", isPresented: Binding(get: { ask.wrappedValue != nil }, set: { if !$0 { ask.wrappedValue = nil } }), presenting: ask.wrappedValue) { a in
                Button("Để sau", role: .cancel) {}
                Button("Dùng lượt") { Premium.shared.useTrial(a.trial, a.item) }
            } message: { a in
                Text("Mở đầy đủ \(a.what), xem lại được mãi. \(a.trial.toolName) có \(Premium.shared.trialLeft(a.trial)) lượt xem đầy đủ miễn phí, mỗi lượt mở \(a.trial.unitName).")
            }
            .alert("Lịch Âm Plus sắp có trên iPhone", isPresented: plusSoon) {
                Button("Đã hiểu", role: .cancel) {}
            } message: {
                Text("Bạn đã dùng lượt xem đầy đủ miễn phí. Phần cơ bản vẫn xem được mãi; gói Plus và mua lẻ đang được làm cho iPhone.")
            }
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
