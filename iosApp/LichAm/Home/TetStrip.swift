import SwiftUI
import LichAmCore

/// Dòng Sổ Tết trên Trang chủ (TetBookStrip Android): chỉ hôm nay, tháng Chạp đến Rằm tháng Giêng. Trước 23 tháng Chạp: đếm ngày tới
/// việc kế tiếp, báo nhắc Tết đang bật sẵn (cho tắt ngay); từ 23 tháng Chạp: tiến độ và việc hôm nay. Ngày đã có thẻ cúng lễ ([compact])
/// chỉ còn tiến độ, không lặp nội dung thẻ.
struct HomeTetStrip: View {
    let today: Int32
    let compact: Bool
    let onOpen: () -> Void
    @ObservedObject private var store = TetBookStore.shared

    var body: some View {
        let ui = TetBookUi.shared
        if let yk = ui.stripYear(today: today) {
            let year = Int(truncating: yk)
            let tasks = ui.tasks(year: Int32(year))
            let done = store.done(year)
            let hidden = store.hidden(year)
            let visible = tasks.filter { !hidden.contains($0.id) }
            let t: TetBookUi.Task? = compact ? nil : ui.todayTask(tasks: tasks, today: today, done: done, hidden: hidden)
            let tao = ui.ongTao(year: Int32(year)).map { Int32(truncating: $0) }
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        if let tao, today < tao {
                            let next = ui.nextTask(tasks: tasks, today: today, done: done, hidden: hidden)
                            Text("Sổ Tết" + (next.map { " · " + Self.lowerFirst(ui.countdown(t: $0, today: today)) } ?? ""))
                                .font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            let auto = UserDefaults.standard.object(forKey: "tetbook.remind") == nil && store.remind
                            if auto {
                                Text("Lịch Âm sẽ nhắc bạn \(noteCount(year)) lần trong dịp Tết").font(LAType.secondary).foregroundColor(LAColor.lunar)
                                Button("Không cần nhắc") { store.setRemind(false) }
                                    .font(LAType.secondaryStrong).foregroundColor(LAColor.acc).buttonStyle(.plain)
                                    .frame(minHeight: 44)
                                    .accessibilityHint("Tắt nhắc việc Tết")
                            } else if let t {
                                Text("Lúc này: \(t.title)").font(LAType.secondary).foregroundColor(LAColor.lunar)
                            } else if !store.remind {
                                Text("Bật nhắc để không sót việc Tết nào").font(LAType.secondary).foregroundColor(LAColor.lunar)
                            }
                        } else {
                            let n = visible.filter { done.contains($0.id) }.count
                            Text(n > 0 ? "Sổ Tết · đã làm \(n)/\(visible.count) việc" : "Sổ Tết nhà mình").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            if let t { Text("Hôm nay: \(t.title)").font(LAType.secondary).foregroundColor(LAColor.lunar) }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundColor(LAColor.acc)
                }
                .padding(.horizontal, 16).padding(.vertical, 12).frame(minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper))
                .shadow(color: Color.black.opacity(0.06), radius: 6, y: 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Mở Sổ Tết")
        }
    }

    private func noteCount(_ year: Int) -> Int {
        let p = ProfileStore.shared
        return TetBookUi.shared.notes(year: Int32(year), birthYear: Int32(p.birthYear ?? 0), female: p.female ?? false, today: today,
                                      host: Int32(TetBookStore.host())).count
    }

    private static func lowerFirst(_ s: String) -> String { s.prefix(1).lowercased() + s.dropFirst() }
}
