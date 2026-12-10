import SwiftUI
import UIKit

/// Cài đặt nhắc (EventSettingsScreen Android): trạng thái thông báo, nhắc Rằm và Mùng 1 hằng tháng, giờ nhắc ngày lễ.
struct EventSettingsView: View {
    @ObservedObject private var store = HolidayReminderStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Thông báo")
                    HStack(spacing: 10) {
                        Image(systemName: store.authorized ? "bell.fill" : "bell.slash")
                            .font(.system(size: 18)).foregroundColor(store.authorized ? LAColor.acc : LAColor.red)
                        Text(store.authorized ? "Đang bật. Lịch Âm sẽ nhắc bạn đúng lúc." : "Đang tắt nên Lịch Âm chưa nhắc được bạn.")
                            .font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    if !store.authorized {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        } label: {
                            Text("Bật thông báo").font(LAType.bodyStrong).foregroundColor(.white)
                                .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .card()
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Rằm và Mùng 1")
                    toggle("Nhắc Rằm hằng tháng", "Nhắc hôm trước để kịp sắm lễ. Gồm cả Rằm tháng Giêng, Phật Đản, Vu Lan, Trung Thu.",
                           Binding(get: { store.ram }, set: { store.setRam($0) }))
                    Hairline()
                    toggle("Nhắc Mùng 1 hằng tháng", "Nhắc hôm trước để kịp sắm lễ", Binding(get: { store.mungMot }, set: { store.setMungMot($0) }))
                    Hairline()
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Giờ nhắc ngày lễ").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            Text("Áp dụng cho Rằm, Mùng 1 và các ngày lễ bạn đã bật nhắc. Việc Tết nhắc trong Sổ Tết.")
                                .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        DatePicker("", selection: Binding(get: { store.atDate }, set: { store.setAt($0) }), displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    .frame(minHeight: 52)
                    Text(AppZone.vnTime ? "Báo trước 1 ngày, theo giờ Việt Nam." : "Báo trước 1 ngày, theo giờ trên máy.")
                        .font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .card()
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 28)
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle("Cài đặt nhắc")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { store.refreshAuth() }
    }

    private func toggle(_ title: String, _ sub: String, _ on: Binding<Bool>) -> some View {
        Toggle(isOn: on) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                Text(sub).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(LAColor.accFill)
        .frame(minHeight: 52)
    }
}
