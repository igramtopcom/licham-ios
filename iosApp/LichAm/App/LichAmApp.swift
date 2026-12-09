import SwiftUI
import LichAmCore

@main
struct LichAmApp: App {
    init() {
        // Bài khấn cho thẻ cúng lễ (core Rituals); thiếu tệp thì Trang chủ chỉ không hiện thẻ cúng.
        if let url = Bundle.main.url(forResource: "vankhan", withExtension: "json"),
           let json = try? String(contentsOf: url, encoding: .utf8) {
            Rituals.shared.install(json: json)
        }
    }

    var body: some Scene {
        WindowGroup { MainTabView() }
    }
}

/// Bốn tab như Android (MainScaffold): Lịch, Sự kiện, Tiện ích, Cá nhân.
struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView().tabItem { Label("Lịch", systemImage: "calendar") }
            ComingSoonView(title: "Sự kiện").tabItem { Label("Sự kiện", systemImage: "bell") }
            ComingSoonView(title: "Tiện ích").tabItem { Label("Tiện ích", systemImage: "square.grid.2x2") }
            ComingSoonView(title: "Cá nhân").tabItem { Label("Cá nhân", systemImage: "person") }
        }
        .tint(LAColor.acc)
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
