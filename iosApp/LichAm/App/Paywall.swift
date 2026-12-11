import StoreKit
import SwiftUI

/// Một lời mời mở phần đầy đủ (Paywall.Offer Android, SPEC-033 §4).
/// [title] "Xem đầy đủ lá số của mẹ"; [body] một câu phần đầy đủ có gì; [includes] tên các mục có trong bản đầy đủ.
/// [single] mã món mua lẻ của công cụ (nếu có), [singleLabel] chữ trên thẻ ("Mở lá số này"), [singleNote] ("Trả một lần, xem mãi").
/// [target] mục mở khi mua món tiêu hao (khóa lá số, khóa việc Chọn ngày).
struct PaywallOffer: Identifiable {
    let id = UUID()
    let title: String
    let body: String
    var includes: [String] = []
    var single: String? = nil
    var singleLabel: String? = nil
    var singleNote: String? = nil
    var target: String? = nil
    /// Đã dùng hết lượt xem đầy đủ miễn phí của công cụ: màn trả phí nói rõ ở đầu.
    var trialSpent = false
    /// Mục vừa mở khi mua lẻ, cho màn cảm ơn: "lá số đầy đủ của anh Minh", "việc Động thổ".
    var what: String? = nil
    /// Công cụ phương Đông (lá số, ngày, hướng, tên): chữ nhỏ cuối màn ghi "theo văn hóa truyền thống". Chiêm tinh, thần số: false.
    var traditional = true

    /// Lời mời chung (mục Lịch Âm Plus ở Cá nhân).
    static let general = PaywallOffer(
        title: "Lịch Âm Plus",
        body: "Mở phần đầy đủ của Lá số, Chọn ngày, Bản đồ sao, Thần số học, Đặt tên, Xem hướng. Phần cơ bản của mọi công cụ vẫn miễn phí mãi.",
        includes: [
            "Lá số tử vi: đủ 7 chương, luận 12 cung, tiểu vận từng năm cho mọi người trong hồ sơ",
            "Chọn ngày tốt: xem trước xa hơn (đến 2 năm tùy việc), chọn tháng bất kỳ, cho mọi việc",
            "Bản đồ sao: đủ các chủ đề, Cân bằng, Đông Tây, Hợp đôi hai người",
            "Thần số học: năm tới theo 12 tháng, bộ số cốt lõi, bốn đỉnh cao, Hợp đôi hai người",
            "Đặt tên cho con: cả danh sách gợi ý, phân tích mọi tên",
            "Xem hướng: giường, bếp, bàn làm việc, cả nhà",
        ])

    /// Lời mời của Đặt tên cho con (dattenOffer Android).
    static func datten(_ title: String, _ body: String, _ includes: [String]) -> PaywallOffer {
        PaywallOffer(title: title, body: body, includes: includes, single: StoreID.datten, singleLabel: "Mở Đặt tên cho con",
                     singleNote: "Trả một lần, dùng cho cả em bé sau, hợp bộ tên anh chị", what: "Đặt tên cho con: cả danh sách gợi ý, phân tích mọi tên")
    }

    /// Đã dùng hết lượt của [trial] (chưa có Plus): màn trả phí nói rõ ở đầu.
    func spent(_ trial: Trial?) -> PaywallOffer {
        guard let t = trial, !Premium.shared.isPlus, Premium.shared.trialLeft(t) == 0 else { return self }
        var o = self
        o.trialSpent = true
        return o
    }
}

/// "khoảng 16.600đ/tháng": giá năm chia 12, làm tròn đến trăm đồng (PlanMath Android).
func planPerMonth(_ year: Int?) -> String? {
    guard let y = year, y > 0 else { return nil }
    return "khoảng " + StoreID.vnd(Int((Double(y) / 12 / 100).rounded()) * 100) + "/tháng"
}

/// Trọn đời bằng khoảng mấy năm Plus, làm tròn đến nửa năm ("2,5"); nil khi thiếu giá hoặc không hơn rõ một năm.
func lifetimeYears(_ life: Int?, _ year: Int?) -> String? {
    guard let l = life, let y = year, l > 0, y > 0 else { return nil }
    let half = Int((Double(l) * 2 / Double(y)).rounded())
    guard half >= 3 else { return nil }
    return half % 2 == 0 ? "\(half / 2)" : "\(half / 2),5"
}

/// Ngày gia hạn (tự gia hạn) hoặc hết hạn (trả trước) của Plus năm.
func plusDateText(_ pm: Premium) -> String? {
    guard let u = pm.plusUntil, pm.plus?.forever == false else { return nil }
    let f = DateFormatter()
    f.dateFormat = "d/M/yyyy"
    f.timeZone = AppZone.zone
    return f.string(from: u)
}

/// Một dòng trạng thái Plus cho mục ở Cá nhân (plusStatus Android).
func plusStatusText(_ pm: Premium) -> String {
    guard let k = pm.plus, pm.plusAlive else { return "Chưa dùng · phần cơ bản vẫn miễn phí" }
    switch k {
    case .lifetime, .legacy: return "Trọn đời · cảm ơn bạn đã ủng hộ"
    case .year: return pm.plusAutoRenew ? "Gói năm · tự gia hạn ngày \(plusDateText(pm) ?? "…")" : "Gói năm · đã tắt gia hạn, dùng đến ngày \(plusDateText(pm) ?? "hết kỳ")"
    case .yearPrepaid: return "Gói năm trả trước · dùng đến ngày \(plusDateText(pm) ?? "hết kỳ")"
    }
}

/// Bảng quản lý gói của App Store (hủy, đổi gói).
@MainActor func openManageSubscriptions() {
    if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
        Task { try? await AppStore.showManageSubscriptions(in: scene) }
    }
}

extension View {
    /// Màn trả phí theo ngữ cảnh: đặt [offer] là mở; mua xong chuyển sang màn cảm ơn ngay trong tờ này.
    func paywall(_ offer: Binding<PaywallOffer?>) -> some View {
        sheet(item: offer) { o in PaywallSheet(offer: o) }
    }
}

/// Màn trả phí và màn cảm ơn (PaywallSheet, ThanksSheet Android).
struct PaywallSheet: View {
    let offer: PaywallOffer
    @ObservedObject private var store = Store.shared
    @ObservedObject private var pm = Premium.shared
    @Environment(\.dismiss) private var dismiss
    /// Plus năm: một thẻ, hai lựa chọn. Mặc định tự gia hạn; nút mua theo lựa chọn đang chọn.
    @State private var prepaid = false
    @State private var privacy = false

    var body: some View {
        ScrollView {
            if let t = store.thanks { thanks(t) } else { offerPage }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .alert("Lịch Âm", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("Đã hiểu", role: .cancel) {}
        } message: { Text(store.message ?? "") }
        .sheet(isPresented: $privacy) { PrivacySheet() }
        .onDisappear { store.clearThanks() }
    }

    private func buy(_ id: String, target: String? = nil) { Task { await store.buy(id, target: target) } }

    @ViewBuilder private var offerPage: some View {
        let plusOwned = pm.plusAlive
        VStack(alignment: .leading, spacing: 14) {
            // Nút "Đóng" luôn thấy ở đầu: người lớn tuổi không phải cuộn tìm đường lui.
            HStack(alignment: .top) {
                Text(offer.title).font(LAType.title).foregroundColor(LAColor.ink).padding(.top, 10)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Button("Đóng") { dismiss() }.font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).frame(minHeight: 44).padding(.horizontal, 8)
            }
            if offer.trialSpent {
                Text(offer.single != nil
                     ? "Bạn đã dùng lượt xem đầy đủ miễn phí. Phần cơ bản vẫn xem được mãi; mua lẻ mục này hoặc dùng Lịch Âm Plus để xem đầy đủ."
                     : "Bạn đã dùng lượt xem đầy đủ miễn phí. Phần cơ bản vẫn xem được mãi; mở Lịch Âm Plus để xem đầy đủ.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.paper2))
            }
            Text(offer.body).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if !offer.includes.isEmpty {
                VStack(alignment: .leading, spacing: 6) { ForEach(offer.includes, id: \.self) { PWCheck(text: $0) } }
            }
            if let ownedLine = owned { PWCheck(text: ownedLine, color: LAColor.ink2).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.paper2)) }
            if let s = offer.single, let label = offer.singleLabel {
                PWOption(title: label, sub: offer.singleNote ?? "Trả một lần, xem mãi", primary: true,
                         button: "Mua lẻ · \(store.price(s))", busy: store.buying == s) { buy(s, target: offer.target) }
            }
            if !plusOwned {
                let plan = prepaid ? StoreID.yearPrepaid : StoreID.year
                PWOption(title: "Lịch Âm Plus · năm",
                         price: "\(store.price(plan)) một năm" + (planPerMonth(store.amount(plan)).map { ", \($0)" } ?? ""),
                         sub: "Mở đầy đủ cho mọi người trong hồ sơ gia đình: Lá số, Chọn ngày, Bản đồ sao, Thần số học, Đặt tên, Xem hướng.",
                         primary: offer.single == nil,
                         button: (prepaid ? "Mua 1 năm, không gia hạn" : "Mua Plus năm, tự gia hạn") + " · \(store.price(plan))",
                         busy: store.buying == plan) { buy(plan) } choices: {
                    PWChoice(label: "Tự gia hạn mỗi năm", sub: "Khỏi nhớ gia hạn. Hủy lúc nào cũng được trong Cài đặt, Apple ID, Gói đăng ký; vẫn dùng đến hết năm đã trả, năm sau không bị trừ tiền.", on: !prepaid) { prepaid = false }
                    PWChoice(label: "Chỉ mua 1 năm", sub: "Hết năm tự dừng, không trừ thêm.", on: prepaid) { prepaid = true }
                }
                let life = store.amount(StoreID.lifetime)
                let sale = life.map { $0 < StoreID.lifetimeList } ?? false
                let years = lifetimeYears(life, store.amount(StoreID.year))
                PWOption(title: "Lịch Âm Plus · trọn đời",
                         sub: (sale ? "Giá mừng xuân. " : "") + "Như gói năm, trả một lần, dùng mãi." + (years.map { " Bằng khoảng \($0) năm Plus." } ?? "") +
                            " Phần đầy đủ của sáu công cụ tính ngay trên máy, xem được cả khi không có mạng.",
                         primary: false, button: "Mua trọn đời · \(store.price(StoreID.lifetime))", busy: store.buying == StoreID.lifetime) { buy(StoreID.lifetime) }
            }
            Text("Trả tiền qua App Store bằng cách thanh toán của Apple ID trên máy. Lần đầu mua, App Store sẽ hỏi bạn chọn hoặc thêm cách trả.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if !plusOwned {
                Text("Gói tự gia hạn: App Store trừ tiền khi xác nhận mua, rồi tự gia hạn mỗi năm cùng giá, trừ khi bạn tắt gia hạn ít nhất 24 giờ trước ngày hết kỳ.")
                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 6) {
                PWCheck(text: "Đổi ý: gửi yêu cầu hoàn tiền cho Apple ở reportaproblem.apple.com, Apple xét và trả lời. Bạn cũng có thể viết cho Lịch Âm ở Cá nhân, mục Góp ý, báo lỗi.", font: LAType.label, color: LAColor.ink2)
                PWCheck(text: "Những gì đã mở trong thời gian có Plus vẫn xem được khi hết hạn (lưu trên máy và trong bản sao lưu iCloud của máy).", font: LAType.label, color: LAColor.ink2)
                PWCheck(text: "Lịch Âm không có quảng cáo, mãi mãi, dù bạn mua hay không.", font: LAType.label, color: LAColor.ink2)
            }
            Button { dismiss() } label: {
                Text("Để sau").font(LAType.bodyStrong).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity, minHeight: 52)
                    .overlay(Capsule().stroke(LAColor.line, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            HStack {
                PWLink(text: store.restoring ? "Đang kiểm tra…" : "Lấy lại gói đã mua") { Task { await store.restore() } }
                Spacer()
                PWLink(text: "Quản lý gói") { openManageSubscriptions() }
            }
            HStack {
                PWLink(text: "Điều khoản sử dụng") {
                    if let u = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") { UIApplication.shared.open(u) }
                }
                Spacer()
                PWLink(text: "Quyền riêng tư") { privacy = true }
            }
            Text(footNote).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            Text(offer.traditional ? "Nội dung để tham khảo theo văn hóa truyền thống." : "Nội dung để tham khảo và chiêm nghiệm.")
                .font(LAType.label).foregroundColor(LAColor.ink3)
        }
        .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 24)
    }

    /// Nhắc nhẹ lượt đã mua mà chưa dùng (không so sánh, không thúc).
    private var owned: String? {
        var parts: [String] = []
        if pm.credit(StoreID.laso) > 0 { parts.append("\(pm.credit(StoreID.laso)) lượt mở lá số chưa dùng") }
        if pm.credit(StoreID.pick) > 0 { parts.append("\(pm.credit(StoreID.pick)) lượt chọn ngày chưa dùng") }
        return parts.isEmpty ? nil : "Bạn còn " + parts.joined(separator: " và ") + ". Mở mục bạn muốn xem để dùng."
    }

    private var footNote: String {
        if let s = offer.single, StoreID.consumable.contains(s) {
            return "Lịch Âm Plus đi theo Apple ID đang dùng trên App Store. Món mua lẻ lưu trên máy này và trong bản sao lưu iCloud của máy. Mua cho bố mẹ: nên mua trên máy và Apple ID của bố mẹ."
        }
        return "Gói đi theo Apple ID đang dùng trên App Store. Mua cho bố mẹ: nên mua trên máy và Apple ID của bố mẹ."
    }

    private func thanks(_ t: StoreThanks) -> some View {
        let named = (t.plus == nil && t.target != nil) || t.product == StoreID.datten ? offer.what : nil
        let what: String = {
            if let k = t.plus { return "\(k.label): phần đầy đủ của Lá số, Chọn ngày, Bản đồ sao (cả Hợp đôi), Thần số học, Đặt tên, Xem hướng cho mọi người trong hồ sơ" }
            if let n = named { return n + (t.product == StoreID.pick ? ", dùng mãi, mọi tuổi trong nhà" : "") }
            switch t.product {
            case StoreID.laso: return "một lá số đầy đủ"
            case StoreID.pick: return "một việc Chọn ngày đại sự, dùng mãi"
            case StoreID.datten: return "Đặt tên cho con: cả danh sách gợi ý, phân tích mọi tên, dùng mãi"
            default: return StoreID.v2Packs[t.product] != nil ? "\(t.count) lượt mở lá số đầy đủ, mỗi lượt một lá số, dùng mãi" : "phần đầy đủ"
            }
        }()
        var lines: [String] = []
        if t.plus?.forever == false, let dt = plusDateText(pm) {
            lines.append(pm.plusAutoRenew
                ? "Ngày \(dt), App Store trừ \(store.price(StoreID.year)) cho năm tiếp theo. Hủy trước ngày đó ít nhất 24 giờ thì không bị trừ."
                : "Gói dùng đến ngày \(dt), hết năm tự dừng, không trừ thêm.")
        }
        if t.target == nil, StoreID.credits(t.product) != nil { lines.append("Lượt mở đã lưu. Mở mục bạn muốn xem để dùng.") }
        lines.append("Đổi ý: gửi yêu cầu hoàn tiền cho Apple ở reportaproblem.apple.com. Bạn cũng có thể viết cho Lịch Âm ở Cá nhân, mục Góp ý, báo lỗi.")
        lines.append(StoreID.credits(t.product) != nil
            ? "Món mua lẻ lưu trên máy này và trong bản sao lưu iCloud của máy. Nên giữ bật sao lưu iCloud khi đổi máy."
            : "Gói đi theo Apple ID này. Đổi máy hay cài lại: vào Cá nhân, Lịch Âm Plus, Lấy lại gói đã mua.")
        return VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "sparkles").font(.system(size: 30)).foregroundColor(LAColor.lunar).padding(.top, 8)
            Text("Cảm ơn bạn đã ủng hộ Lịch Âm").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Đã mở \(what).").font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            ForEach(lines, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            Button { dismiss() } label: {
                Text("Xem tiếp").font(LAType.bodyStrong).foregroundColor(.white).frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
            }
            .buttonStyle(.plain).padding(.top, 4)
            if t.plus?.forever == false { PWLink(text: "Quản lý gói") { openManageSubscriptions() } }
        }
        .padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 24)
    }
}

private struct PWCheck: View {
    let text: String
    var font = LAType.secondary
    var color = LAColor.ink
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundColor(LAColor.acc)
            Text(text).font(font).foregroundColor(color).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct PWLink: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) { Text(text).font(LAType.labelStrong).foregroundColor(LAColor.acc).frame(minHeight: 44).padding(.horizontal, 4) }
            .buttonStyle(.plain)
    }
}

/// Một lựa chọn tròn trong thẻ Plus năm. Cả hàng bấm được, đủ cao cho ngón tay.
private struct PWChoice: View {
    let label: String
    let sub: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 10) {
                ZStack {
                    Circle().stroke(on ? LAColor.acc : LAColor.ink3, lineWidth: 2).frame(width: 20, height: 20)
                    if on { Circle().fill(LAColor.acc).frame(width: 10, height: 10) }
                }
                .padding(.top, 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.vertical, 10).frame(minHeight: 44)
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(on ? LAColor.acc : LAColor.line, lineWidth: on ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

/// Thẻ một gói: tên, dòng giá, mô tả, lựa chọn, nút mua ghi cả việc lẫn giá (SPEC-033 §4); thẻ chính viền đậm, nút tô đặc.
private struct PWOption<Choices: View>: View {
    let title: String
    var price: String? = nil
    let sub: String
    let primary: Bool
    let button: String
    let busy: Bool
    let action: () -> Void
    @ViewBuilder var choices: () -> Choices

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
            if let p = price { Text(p).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) }
            Text(sub).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            choices()
            Button(action: action) {
                HStack(spacing: 8) {
                    if busy { ProgressView().tint(primary ? .white : LAColor.acc) }
                    Text(button).font(LAType.bodyStrong).multilineTextAlignment(.center)
                }
                .foregroundColor(primary ? .white : LAColor.acc).frame(maxWidth: .infinity, minHeight: 48).padding(.horizontal, 12)
                .background(Capsule().fill(primary ? LAColor.accFill : Color.clear))
                .overlay(Capsule().stroke(primary ? Color.clear : LAColor.accLine, lineWidth: 1.5))
            }
            .buttonStyle(.plain).disabled(busy)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(primary ? LAColor.acc : LAColor.line, lineWidth: primary ? 2 : 1))
    }
}

extension PWOption where Choices == EmptyView {
    init(title: String, price: String? = nil, sub: String, primary: Bool, button: String, busy: Bool, action: @escaping () -> Void) {
        self.init(title: title, price: price, sub: sub, primary: primary, button: button, busy: busy, action: action, choices: { EmptyView() })
    }
}
