import SwiftUI
import LichAmCore

@main
struct LichAmApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    init() {
        // Bài khấn cho thẻ cúng lễ (core Rituals); thiếu tệp thì Trang chủ chỉ không hiện thẻ cúng.
        if let url = Bundle.main.url(forResource: "vankhan", withExtension: "json"),
           let json = try? String(contentsOf: url, encoding: .utf8) {
            Rituals.shared.install(json: json)
            PrayerText.shared.install(json: json)
            VanKhanCatalog.shared.install(json: json)
        }
        // Dữ liệu bản Flutter 2.x (sự kiện, hồ sơ): chuyển một lần trước khi dựng giao diện.
        LegacyMigration.run()
        IosNav.install()
    }

    var body: some Scene {
        WindowGroup { RootView() }
    }
}

/// Màn chào lần đầu mở app rồi vào bốn tab. CI chụp màn (luôn có qa_date) không qua màn chào, trừ khi qa_welcome = 1.
struct RootView: View {
    @AppStorage("app.welcomeDone") private var welcomeDone = false
    @AppStorage("settings.theme") private var theme = "system"
    private let qa = UserDefaults.standard.string(forKey: "qa_date") != nil
    private let qaWelcome = UserDefaults.standard.string(forKey: "qa_welcome") == "1"
    @State private var skipped = false

    var body: some View {
        if (!welcomeDone && !qa || qaWelcome) && !skipped {
            WelcomeView { skipped = true; if !qa { welcomeDone = true } }
                .preferredColorScheme(theme == "light" ? .light : theme == "dark" ? .dark : nil)
                .transition(.opacity)
        } else {
            MainTabView().modifier(BirthdayDupAlert())
        }
    }
}

/// "Đã có sinh nhật này": gộp sinh nhật người thân với sự kiện Sinh nhật cùng ngày đã có, hay giữ cả hai.
private struct BirthdayDupAlert: ViewModifier {
    @ObservedObject private var fam = FamilyStore.shared
    func body(content: Content) -> some View {
        content.alert("Đã có sinh nhật này", isPresented: Binding(get: { fam.dupAsk != nil }, set: { if !$0 { fam.dupAsk = nil } }), presenting: fam.dupAsk) { a in
            Button("Gộp làm một") { fam.merge(a.m, a.old); fam.dupAsk = nil }
            Button("Giữ cả hai", role: .cancel) { fam.keep(a.m); fam.dupAsk = nil }
        } message: { a in Text(Family.shared.dupMessage(old: a.old)) }
    }
}

/// Bốn tab như Android (MainScaffold): Lịch, Sự kiện, Tiện ích, Cá nhân. Thanh tab tự vẽ: nền giấy, kẻ mảnh phía trên,
/// viên xanh nhạt sau icon đang chọn (như thanh điều hướng Material 3 của Android); các tab giữ trạng thái khi đổi qua lại.
/// Màn cần cả đáy màn hình (La bàn có thanh Khóa hướng riêng) bật [hidden] khi hiện, tắt khi rời: thanh tab tự vẽ ẩn theo.
final class TabBarState: ObservableObject {
    static let shared = TabBarState()
    @Published var hidden = false
}

struct MainTabView: View {
    @State private var tab = MainTabView.qaTab()
    @ObservedObject private var bar = TabBarState.shared
    @State private var tet = MainTabView.tetNow()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("settings.theme") private var theme = "system"
    @AppStorage("settings.text") private var textSize = "system"

    /// CI chụp màn: qa_tab mở thẳng một tab (0 Lịch, 1 Sự kiện, 2 Tiện ích, 3 Cá nhân).
    static func qaTab() -> Int { min(max(UserDefaults.standard.integer(forKey: "qa_tab"), 0), 3) }

    /// Dịp Tết (theo hôm nay): thanh tab theo tông son như Android.
    static func tetNow() -> Bool { HomeSheets.shared.of(jd: AppZone.todayJd(), todayJd: AppZone.todayJd(), hour: AppZone.hour()).tetMode }

    var body: some View {
        // Bốn màn sống cùng lúc (giữ vị trí cuộn, ngày đang xem), chỉ màn đang chọn hiện và nhận chạm.
        ZStack {
            page(0) { HomeView() }
            page(1) { EventsView() }
            page(2) { UtilitiesView() }
            page(3) { PersonalView() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !bar.hidden { LATabBar(tab: $tab).environment(\.tone, tet ? .tet : .normal) }
        }
        .tint(LAColor.acc)
        .onChange(of: scenePhase) { if $0 == .active { tet = MainTabView.tetNow(); Store.shared.resume() } }
        .task { Store.shared.start() }
        .onOpenURL { url in
            // Từ widget: licham://event/<id> mở chi tiết sự kiện, licham://day/<jd> mở Chi tiết ngày (chỉ nhận ngày 1900–2100 như
            // Android), licham://month mở lịch tháng, licham://today mở Trang chủ.
            if url.host == "event", let id = url.pathComponents.dropFirst().first { NotifyRoute.open(id: "ev:" + id, tool: nil) }
            else if url.host == "day", let s = url.pathComponents.dropFirst().first, let jd = Int32(s), (2415021...2488070).contains(jd) {
                tab = 0
                // Mở từ lúc app chưa chạy: chờ Trang chủ dựng xong.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NotificationCenter.default.post(name: .openDay, object: jd) }
            } else if url.host == "month" {
                tab = 0
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { NotificationCenter.default.post(name: .openMonth, object: nil) }
            } else { tab = 0 }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openTab)) { n in
            if let i = n.object as? Int { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { tab = i } }
        }
        .preferredColorScheme(theme == "light" ? .light : theme == "dark" ? .dark : nil)
        .modifier(AppTextSize(code: textSize))
    }

    private func page<V: View>(_ i: Int, @ViewBuilder _ v: () -> V) -> some View {
        v().opacity(tab == i ? 1 : 0).allowsHitTesting(tab == i).accessibilityHidden(tab != i)
    }
}

/// Cỡ chữ của app (Cá nhân, Cài đặt): "Theo máy" giữ cỡ chữ hệ thống; "Lớn hơn", "Rất lớn" ghim cỡ Dynamic Type.
private struct AppTextSize: ViewModifier {
    let code: String
    func body(content: Content) -> some View {
        switch code {
        case "large": content.dynamicTypeSize(.xxLarge)
        case "xlarge": content.dynamicTypeSize(.xxxLarge)
        default: content
        }
    }
}

struct LATabBar: View {
    @Binding var tab: Int
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.tone) private var tone
    private let items: [(String, String, String)] = [
        ("Lịch", "calendar", "calendar"),
        ("Sự kiện", "bell", "bell.fill"),
        ("Tiện ích", "square.grid.2x2", "square.grid.2x2.fill"),
        ("Cá nhân", "person", "person.fill"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(LAColor.line).frame(height: 1)
            HStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { i, it in
                    let on = tab == i
                    Button {
                        if tab != i { UISelectionFeedbackGenerator().selectionChanged() }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { tab = i }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: on ? it.2 : it.1)
                                .font(.system(size: 20, weight: on ? .semibold : .regular))
                                .foregroundColor(on ? tone.acc : LAColor.ink2)
                                .frame(width: 64, height: 32)
                                .background(Capsule().fill(on ? tone.accContainer : .clear))
                            Text(it.0).font(on ? LAType.labelStrong : LAType.label)
                                .foregroundColor(on ? tone.acc : LAColor.ink2)
                                .lineLimit(1).minimumScaleFactor(0.7)
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        }
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(it.0)
                    .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
                }
            }
            .padding(.top, 8).padding(.bottom, 4)
        }
        .background(LAColor.paper.ignoresSafeArea(edges: .bottom))
    }
}

/// Chỗ giữ cho các tab chưa làm (đợt 4).
struct ComingSoonView: View {
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(LAType.greeting).foregroundColor(LAColor.ink)
            Text("Màn này đang được làm cho iPhone.").font(LAType.secondary).foregroundColor(LAColor.ink3)
            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LAColor.bg.ignoresSafeArea())
    }
}
