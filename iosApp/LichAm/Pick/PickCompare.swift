import SwiftUI
import LichAmCore

/// Bảng "So các ngày dự định" (CompareSheet Android, CN6, bản đầy đủ): các ngày nhà đã có (tối đa 5) xếp hạng theo việc và tuổi,
/// câu kết lên đầu, mỗi ngày một thẻ (hạng, ngày, mức, lý do, giờ); ngày xung tuổi ghi đậm, xếp cuối.
/// Chạm thẻ mở bảng "Ngày này cho việc …"; "Bỏ" xóa ngày khỏi danh sách. Danh sách giữ theo việc.
struct PickCompareSheet: View {
    let purpose: Purpose
    let persons: [Person]
    let female: Bool?
    let onFull: (Int32) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var jds: [Int32] = []
    @State private var adding = false
    @State private var opened: PickSheetDay?
    @State private var result: DayCompare.Result?

    private var key: String { "cmp_\(purpose.code)" }
    private var today: Int32 { AppZone.todayJd() }
    private var fem: KotlinBoolean? { female.map { KotlinBoolean(bool: $0) } }

    var body: some View {
        let dc = DayCompare.shared
        let rows = result?.rows ?? []
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("\(dc.hint(purpose: purpose)) tối đa \(dc.MAX) ngày. Xếp theo việc \(PurposeCatalog.shared.label(p: purpose).lowercased()) và tuổi đang xét.")
                        .font(LAType.secondary).foregroundColor(LAColor.ink2)
                    if result == nil && !jds.isEmpty { Text("Đang xem các ngày…").font(LAType.secondary).foregroundColor(LAColor.ink3) }
                    if let v = result?.verdict {
                        Text(v).font(LAType.bodyStrong).foregroundColor(LAColor.ink).padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.accContainer))
                    }
                    ForEach(Array(rows.enumerated()), id: \.offset) { i, r in row(i + 1, r) }
                    if rows.count == 1 { Text("Thêm ít nhất một ngày nữa để so.").font(LAType.secondary).foregroundColor(LAColor.ink2) }
                    if jds.count < Int(dc.MAX) {
                        Button { adding = true } label: {
                            Text(jds.isEmpty ? "Chọn ngày đầu tiên" : "Thêm ngày").font(LAType.bodyStrong).foregroundColor(.white)
                                .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                        }
                        .buttonStyle(.plain).padding(.top, 4)
                    } else {
                        Text("Đã đủ \(dc.MAX) ngày. Bỏ bớt một ngày để thêm ngày khác.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    }
                    if rows.count >= 2, let r = result {
                        ShareLink(item: dc.text(r: r, persons: persons)) {
                            Text("Gửi bảng so cho gia đình").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                                .frame(maxWidth: .infinity, minHeight: 52).overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                    Text(DaySlip.shared.FOOT).font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle("So các ngày dự định")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
        }
        .presentationDetents([.large])
        .onAppear {
            jds = (UserDefaults.standard.string(forKey: key) ?? "").split(separator: ",").compactMap { Int32($0) }
            if jds.isEmpty, !qa { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { adding = true } }
        }
        .task(id: jds) { await rank() }
        .sheet(isPresented: $adding) {
            PickDateSheet(title: "Thêm vào bảng so", today: today) { j in
                if !jds.contains(j) && jds.count < Int(DayCompare.shared.MAX) { save(jds + [j]) }
            }
        }
        .sheet(item: $opened) { d in PickDaySheet(purpose: purpose, persons: persons, female: female, jd: d.jd, onFull: { j in dismiss(); onFull(j) }) }
    }

    /// CI: danh sách đặt sẵn qua cmp_<mã việc> thì không tự mở lịch chọn.
    private var qa: Bool { UserDefaults.standard.string(forKey: "qa_pick") != nil }

    private func save(_ v: [Int32]) {
        jds = v
        UserDefaults.standard.set(v.map { String($0) }.joined(separator: ","), forKey: key)
    }

    private func rank() async {
        guard !jds.isEmpty else { result = nil; return }
        let pu = purpose, ps = persons, list = jds.map { KotlinInt(int: $0) }, t = today, f = fem
        let r = await Task.detached { DayCompare.shared.rank(purpose: pu, persons: ps, jds: list, today: t, female: f) }.value
        result = r
    }

    @ViewBuilder private func row(_ rank: Int, _ r: DayCompare.Row) -> some View {
        let d = r.e.day
        let bad = r.group == .clash || r.group == .taboo || r.group == .past
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Text("\(rank)").font(LAType.secondaryStrong).foregroundColor(rank == 1 && !bad ? .white : LAColor.ink2)
                    .frame(width: 32, height: 32).background(Circle().fill(rank == 1 && !bad ? LAColor.accFill : LAColor.paper))
                VStack(alignment: .leading, spacing: 1) {
                    Text(WeddingSchedule.shared.dateText(jd: d.jd)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(SpecialUi.shared.lunarLine(jd: d.jd)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                }
                Spacer(minLength: 6)
                Button { save(jds.filter { $0 != d.jd }) } label: {
                    Text("Bỏ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.horizontal, 12).frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Bỏ ngày này khỏi bảng so")
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(r.e.verdict).font(LAType.secondaryStrong).foregroundColor(bad ? LAColor.ink2 : r.e.verdict == "Cân nhắc" ? LAColor.lunar : LAColor.acc)
                Text(r.why).font(bad ? LAType.secondaryStrong : LAType.secondary).foregroundColor(bad ? LAColor.ink : LAColor.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                if let h = r.hours {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "clock").font(.system(size: 14)).foregroundColor(LAColor.acc).accessibilityHidden(true)
                        Text(h).font(LAType.secondary).foregroundColor(LAColor.ink)
                    }
                }
            }
            .padding(.leading, 42).padding(.trailing, 8)
        }
        .padding(.leading, 12).padding(.trailing, 4).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper2))
        .contentShape(Rectangle())
        .onTapGesture { opened = PickSheetDay(jd: d.jd) }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Xem chi tiết ngày này")
    }
}
