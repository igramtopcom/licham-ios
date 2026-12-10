import SwiftUI
import LichAmCore

/// Bảng "Ngày này cho việc …" (DaySheet Android, good-days-v7): mở khi chạm một ngày trong danh sách hoặc khi kiểm tra một ngày.
/// Mức theo từng tuổi, vì sao tốt / cần lưu ý, giờ, hướng, ngày gần đó tốt hơn; nút Lưu, Gửi cho gia đình, Xem lịch đầy đủ.
struct PickDaySheet: View {
    let purpose: Purpose
    let persons: [Person]
    let female: Bool?
    @State var jd: Int32
    let onFull: (Int32) -> Void
    /// Cưới hỏi bản đầy đủ: lấy ngày này làm ngày cưới để xem Lịch cả đám; nil thì không có nút.
    var onPlan: ((Int32) -> Void)? = nil
    /// Ngày cưới đã chọn (ngày này trùng thì nói đã chọn).
    var plannedJd: Int32? = nil
    var planLabel = "Chọn làm ngày cưới, xem ngày ăn hỏi"
    var plannedText = "Đây là ngày cưới đã chọn. Lịch cả đám ở đầu màn."
    @Environment(\.dismiss) private var dismiss
    @State private var saving = false
    @State private var saved: String?

    var body: some View {
        let today = AppZone.todayJd()
        let s = DaySheetUi.shared.of(purpose: purpose, persons: persons, jd: jd, today: today, female: female.map { KotlinBoolean(bool: $0) })
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(s.kicker).font(LAType.labelStrong).kerning(0.3).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
                    HStack(alignment: .bottom, spacing: 12) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(s.weekday).font(LAType.secondary).foregroundColor(LAColor.ink2)
                            Text(s.date).font(LAType.dateField).foregroundColor(LAColor.ink)
                        }
                        Spacer(minLength: 6)
                        sheetVerdict(s.verdict, s.grade).padding(.bottom, 6)
                    }
                    Text(s.lunar).font(LAType.bodyStrong).foregroundColor(LAColor.lunar)
                    if let h = s.headline { Text(h).font(LAType.secondaryStrong).foregroundColor(LAColor.ink2) }
                    if s.past { Text("Ngày này đã qua.").font(LAType.secondary).foregroundColor(LAColor.ink3) }
                    ForEach(s.persons, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                    bullets(s.firstTitle, s.first, s.firstGood)
                    bullets(s.secondTitle, s.second, !s.firstGood)
                    Text("Giờ và hướng").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 8).accessibilityAddTraits(.isHeader)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "clock").foregroundColor(LAColor.acc).frame(width: 20).accessibilityHidden(true)
                        Text(s.hours).font(LAType.secondary).foregroundColor(LAColor.ink)
                    }
                    ForEach(s.dirs, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink).padding(.leading, 28) }
                    if let a = s.avoid { Text(a).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.leading, 28) }
                    if s.betterOn {
                        Text("Ngày gần đó tốt hơn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.top, 6)
                        if s.better.isEmpty {
                            Text("Trong 15 ngày quanh đó chưa có ngày Tốt. Xem danh sách ngày tốt ở màn trước.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                        }
                        ForEach(s.better, id: \.jd) { b in
                            Button { withAnimation { jd = b.jd } } label: {
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(b.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                        Text(b.lunar).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                                    }
                                    Spacer(minLength: 6)
                                    HStack(spacing: 5) {
                                        Circle().fill(LAColor.grade(b.grade.ordinal)).frame(width: 7, height: 7)
                                        Text(b.grade.label).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                                    }
                                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.acc)
                                }
                                .frame(minHeight: 60).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Xem ngày này")
                        }
                    }
                    if let m = saved { Text(m).font(LAType.secondaryStrong).foregroundColor(LAColor.acc).padding(.top, 6) }
                    if !s.past {
                        Button { saving = true } label: {
                            Text("Lưu ngày này, nhắc trước").font(LAType.bodyStrong).foregroundColor(.white)
                                .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                        }
                        .buttonStyle(.plain).padding(.top, 10)
                    }
                    if plannedJd == jd {
                        Text(plannedText).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4)
                    } else if let onPlan, !s.past, jd > today {
                        Button { let j = jd; dismiss(); onPlan(j) } label: {
                            Text(planLabel).font(LAType.bodyStrong).foregroundColor(LAColor.acc).multilineTextAlignment(.center)
                                .padding(.horizontal, 16).padding(.vertical, 8)
                                .frame(maxWidth: .infinity, minHeight: 52).overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                    ShareLink(item: s.share) {
                        Text("Gửi cho gia đình").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                            .frame(maxWidth: .infinity, minHeight: 52).overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    Button { let j = jd; dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onFull(j) } } label: {
                        HStack(spacing: 3) {
                            Text("Xem lịch đầy đủ ngày này").font(LAType.secondaryStrong)
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(LAColor.acc).frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 16)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.large])
        .sheet(isPresented: $saving) {
            EventEditSheet(initial: nil, preset: DaySheetUi.shared.eventType(purpose: purpose, persons: persons, jd: jd, today: today, female: female.map { KotlinBoolean(bool: $0) }),
                           presetJd: jd, onSave: { e in EventStore.shared.save(e); saved = "Đã lưu vào Sự kiện" },
                           presetTitle: s.eventTitle, presetNote: s.eventNote)
        }
    }

    /// Nhãn kết luận trong bảng: luôn có khung để không bị bỏ sót (cả "Nên tránh", "Cân nhắc").
    @ViewBuilder private func sheetVerdict(_ v: String, _ g: Grade) -> some View {
        let warm = v == "Cân nhắc" || v == "Nên tránh" || v == "Bình thường"
        HStack(spacing: 5) {
            if !warm { Circle().fill(LAColor.grade(g.ordinal)).frame(width: 9, height: 9) }
            Text(v).font(LAType.bodyStrong).foregroundColor(v == "Cân nhắc" ? LAColor.lunar : v == "Nên tránh" || v == "Bình thường" ? LAColor.ink2 : LAColor.acc)
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .background(Capsule().fill(warm ? Color.clear : LAColor.accContainer))
        .overlay(Capsule().stroke(warm ? LAColor.line : Color.clear, lineWidth: 1.5))
    }

    @ViewBuilder private func bullets(_ title: String, _ items: [String], _ good: Bool) -> some View {
        if !items.isEmpty {
            Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 8).accessibilityAddTraits(.isHeader)
            ForEach(items, id: \.self) { t in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: good ? "checkmark" : "exclamationmark.circle").font(.system(size: 13, weight: .semibold))
                        .foregroundColor(good ? LAColor.acc : LAColor.lunar).frame(width: 20).accessibilityHidden(true)
                    Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
