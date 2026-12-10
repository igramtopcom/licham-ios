import SwiftUI
import LichAmCore

/// Tab Tiện ích (UtilitiesScreen Android). Đợt này có mục Xem ngày tốt: 6 việc nhiều người xem, mở ra đủ 20 việc theo 4 nhóm.
/// Các nhóm khác (thờ cúng, la bàn, tử vi…) thêm ở các đợt sau.
struct UtilitiesView: View {
    @State private var all = UserDefaults.standard.string(forKey: "qa_tools") == "all"
    @State private var path: [String] = UtilitiesView.qaPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Tiện ích").font(LAType.greeting).foregroundColor(LAColor.ink)
                        .padding(.horizontal, 4).padding(.top, 8)
                        .accessibilityAddTraits(.isHeader)
                    convertCard
                    pickCard
                    worshipCard
                    Text("La bàn, tử vi và các công cụ khác đang được làm cho iPhone.")
                        .font(LAType.label).foregroundColor(LAColor.ink3).padding(.horizontal, 4)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { code in
                if code == "vk" { VanKhanView() }
                else if code == "convert" { ConvertView() }
                else if code.hasPrefix("day:"), let jd = Int32(code.dropFirst(4)) { DayDetailView(jd: jd, todayJd: AppZone.todayJd()) }
                else if code.hasPrefix("vk:") { VanKhanCategoryView(key: String(code.dropFirst(3))) }
                else { PickDaysView(purpose: Purpose.companion.ofCode(code: code)) }
            }
        }
    }

    /// CI: qa_pick mở thẳng một việc (mã Purpose); qa_vk mở Văn khấn ("list", "demo") hoặc một nhóm ("cat:gia");
    /// qa_convert mở Đổi ngày ("s" từ dương, "l" từ âm).
    private static func qaPath() -> [String] {
        if let c = UserDefaults.standard.string(forKey: "qa_convert"), !c.isEmpty {
            UserDefaults.standard.set(c == "l", forKey: "convert.lunarFrom")
            return ["convert"]
        }
        if let c = UserDefaults.standard.string(forKey: "qa_pick"), !c.isEmpty { return [c] }
        if let v = UserDefaults.standard.string(forKey: "qa_vk"), !v.isEmpty {
            return v.hasPrefix("cat:") ? ["vk", "vk:" + v.dropFirst(4)] : ["vk"]
        }
        return []
    }

    /// Đổi ngày âm dương: ô lớn đầu trang, hiện sẵn hôm nay âm lịch là ngày nào.
    private var convertCard: some View {
        let t = AppZone.todayJd()
        let l = EventText.shared.lunarOf(jd: t)
        return NavigationLink(value: "convert") {
            HStack(spacing: 12) {
                Image(systemName: "arrow.left.arrow.right").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.acc)
                    .frame(width: 40, height: 40).background(Circle().fill(LAColor.accContainer))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Đổi ngày âm dương").font(LAType.title).foregroundColor(LAColor.ink)
                    Text("Hôm nay \(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "") âm lịch · ngày giỗ các năm tới").font(LAType.label).foregroundColor(LAColor.ink3)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.acc)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
        }
        .buttonStyle(.plain)
    }

    /// Thờ cúng: Văn khấn (đủ bài, tìm, lễ sắp tới). Tông nâu đồng của thờ cúng.
    private var worshipCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "flame").font(.system(size: 20, weight: .semibold)).foregroundColor(LAColor.lunar)
                    .frame(width: 40, height: 40).background(Circle().fill(LAColor.gold.opacity(0.18)))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Thờ cúng").font(LAType.title).foregroundColor(LAColor.ink)
                    Text("Bài khấn, lễ vật, cách cúng theo dịp").font(LAType.label).foregroundColor(LAColor.ink3)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            NavigationLink(value: "vk") {
                HStack(spacing: 12) {
                    Image(systemName: "book.closed").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.lunar)
                        .frame(width: 34, height: 34).background(Circle().fill(LAColor.lunar.opacity(0.13)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Văn khấn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        Text("\(VanKhanCatalog.shared.all.count) bài: giỗ, Rằm, Mùng 1, Tết, nhập trạch…").font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.lunar)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper2))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
    }

    private var pickCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "calendar.badge.checkmark").font(.system(size: 20, weight: .semibold)).foregroundColor(LAColor.acc)
                    .frame(width: 40, height: 40).background(Circle().fill(LAColor.accContainer))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Xem ngày tốt").font(LAType.title).foregroundColor(LAColor.ink)
                    Text("Chọn việc, app tìm ngày giờ hợp tuổi").font(LAType.label).foregroundColor(LAColor.ink3)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if all {
                ForEach(Array(PurposeCatalog.shared.GROUPS.enumerated()), id: \.offset) { _, g in
                    Text(g.title).font(LAType.labelStrong).foregroundColor(LAColor.ink2).padding(.top, 6)
                    grid(g.items)
                }
            } else {
                Text("Việc nhiều người xem").font(LAType.labelStrong).foregroundColor(LAColor.ink2).padding(.top, 6)
                grid(PurposeCatalog.shared.POPULAR.map { PurposeCatalog.shared.item(p: $0) })
            }
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { all.toggle() }
            } label: {
                HStack(spacing: 4) {
                    Text(all ? "Thu gọn" : "Xem tất cả \(PurposeCatalog.shared.ALL.count) việc").font(LAType.bodyStrong)
                    Image(systemName: all ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(LAColor.acc)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Capsule().fill(LAColor.accContainer))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
    }

    private func grid(_ items: [PurposeItem]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(items, id: \.purpose.code) { it in
                NavigationLink(value: it.purpose.code) { PurposeTile(item: it) }.buttonStyle(.plain)
            }
        }
    }
}

/// Ô một việc: biểu tượng, tên, dòng gợi ý. Việc thờ cúng, việc tang theo tông nâu đồng; việc khác xanh.
struct PurposeTile: View {
    let item: PurposeItem
    var body: some View {
        let worship = PurposeLook.worship(item.purpose)
        let ink = worship ? LAColor.lunar : LAColor.acc
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: PurposeLook.icon(item.purpose)).font(.system(size: 18, weight: .semibold)).foregroundColor(ink)
                .frame(width: 34, height: 34)
                .background(Circle().fill(worship ? LAColor.lunar.opacity(0.13) : LAColor.accContainer))
            Text(item.label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Text(item.hint).font(LAType.label).foregroundColor(LAColor.ink3).lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper2))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Xem ngày tốt cho việc này")
    }
}

enum PurposeLook {
    static func worship(_ p: Purpose) -> Bool {
        ["SANG_CAT", "DOI_BAN_THO", "LAP_BAN_THO", "CUNG_SAO_GIAI_HAN", "CUU_MANG", "YEM_TRAN"].contains(p.code)
    }

    static func icon(_ p: Purpose) -> String {
        switch p.code {
        case "CUOI_HOI": return "heart"
        case "DINH_HON": return "gift"
        case "MUA_NHA_DAT": return "house"
        case "DONG_THO": return "hammer"
        case "NHAP_TRACH": return "door.left.hand.open"
        case "DAT_BEP": return "flame"
        case "KE_GIUONG": return "bed.double"
        case "MUA_XE": return "car"
        case "KHAI_TRUONG": return "storefront"
        case "KY_HOP_DONG": return "signature"
        case "NHAN_CONG": return "briefcase"
        case "THI_CU": return "graduationcap"
        case "DANG_KY_GIAY_TO": return "doc.text"
        case "XUAT_HANH": return "airplane"
        case "YEM_TRAN": return "shield"
        case "CUNG_SAO_GIAI_HAN": return "sparkles"
        case "CUU_MANG": return "leaf"
        case "SANG_CAT": return "mountain.2"
        case "DOI_BAN_THO": return "arrow.left.arrow.right"
        case "LAP_BAN_THO": return "building.columns"
        default: return "calendar"
        }
    }
}
