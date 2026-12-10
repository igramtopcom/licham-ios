import SwiftUI
import LichAmCore

/// Phiếu ngày (DaySlipImage Android, CN5): tờ dọc nền sáng, gáy xanh lá của app, để gửi Zalo hoặc in, mang đi hỏi thầy.
/// Ngang 360 (xuất ảnh gấp 3 = 1080), cao theo nội dung, không thấp hơn tỉ lệ A4. Chỉ in tuổi, không tên, không địa chỉ.
struct DaySlipCard: View {
    let s: DaySlip.Slip

    private enum K {
        static let bg = Color(hex: 0xF6F1E7), paper = Color(hex: 0xFFFDF8), ink = Color(hex: 0x1C2620), ink2 = Color(hex: 0x3E453F)
        static let line = Color(hex: 0xE6DCC8), green = Color(hex: 0x1B6A3E), greenTint = Color(hex: 0xE3EFE6), lunar = Color(hex: 0x945700)
        static let gold = Color(hex: 0xE8BE5A), goldTint = Color(hex: 0xF3E6C8), cream = Color(hex: 0xFFF3D6)
    }

    private func f(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font { ShareInk.font(size, w) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(DaySlip.shared.HEAD).font(f(10.5, .bold)).kerning(0.8).foregroundColor(K.gold)
                Text(s.title).font(f(22.5, .bold)).foregroundColor(K.cream).padding(.top, 5)
                ForEach(s.ages, id: \.self) { Text($0).font(f(13.3, .medium)).foregroundColor(K.cream).padding(.top, 3) }
                Text("Mốc xem: \(s.span)").font(f(11.3)).foregroundColor(K.cream.opacity(0.85)).padding(.top, 5)
            }
            .padding(.horizontal, 19).padding(.top, 21).padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(K.green)
            VStack(spacing: 2) {
                Rectangle().fill(K.gold).frame(height: 1.3)
                Rectangle().fill(K.gold).frame(height: 0.7)
            }
            VStack(alignment: .leading, spacing: 0) {
                if let e = s.empty { Text(e).font(f(12.7)).foregroundColor(K.ink2).padding(.bottom, 10) }
                if !s.days.isEmpty { label(DaySlip.shared.daysTitle(s: s)) }
                ForEach(Array(s.days.enumerated()), id: \.offset) { i, d in
                    if i > 0 { rule() }
                    HStack(alignment: .top, spacing: 9) {
                        Text("\(d.rank)").font(f(12.7, .bold)).foregroundColor(d.rank == 1 ? K.cream : K.green)
                            .frame(width: 21, height: 21).background(Circle().fill(d.rank == 1 ? K.green : K.greenTint))
                        VStack(alignment: .leading, spacing: 0) {
                            Text(d.date).font(f(15.3, .bold)).foregroundColor(K.ink)
                            Text(d.lunar).font(f(12.7, .medium)).foregroundColor(K.lunar).padding(.top, 2)
                            Text(d.grade).font(f(12.7, .bold)).foregroundColor(K.green).padding(.top, 5)
                            Text(d.why).font(f(12)).foregroundColor(K.ink2).padding(.top, 1)
                            Text(d.hours).font(f(12.7, .medium)).foregroundColor(K.ink).padding(.top, 3)
                            ForEach(d.notes, id: \.self) { Text($0).font(f(12)).foregroundColor(K.lunar).padding(.top, 2) }
                        }
                    }
                    .padding(.bottom, 11)
                }
                if !s.years.isEmpty {
                    rule(); label("Năm âm")
                    ForEach(s.years, id: \.self) { Text($0).font(f(12)).foregroundColor(K.ink2).padding(.bottom, 4) }
                }
                if !s.borrow.isEmpty {
                    rule(); label("Mượn tuổi")
                    ForEach(Array(s.borrow.enumerated()), id: \.offset) { _, l in lineView(l) }
                }
                if !s.family.isEmpty {
                    rule(); label(s.planTitle)
                    ForEach(Array(s.family.enumerated()), id: \.offset) { _, l in lineView(l) }
                }
                rule()
                Text("Đã xét").font(f(12, .bold)).foregroundColor(K.ink)
                Text(s.checked.joined(separator: "; ") + ".").font(f(12)).foregroundColor(K.ink2).padding(.top, 1).padding(.bottom, 7)
                Text("Chưa xét").font(f(12, .bold)).foregroundColor(K.ink)
                Text(s.unchecked.joined(separator: "; ") + ".").font(f(12)).foregroundColor(K.ink2).padding(.top, 1).padding(.bottom, 11)
                Text(DaySlip.shared.FOOT).font(f(12.7, .bold)).foregroundColor(K.lunar)
                    .padding(.horizontal, 11).padding(.vertical, 9).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 9).fill(K.goldTint))
                Color.clear.frame(height: 24)
                HStack(spacing: 5) {
                    Circle().fill(Color(hex: 0xEAD293)).frame(width: 11, height: 11)
                    Text("Lịch Âm").font(f(13.3, .bold)).foregroundColor(K.lunar)
                }
                .frame(maxWidth: .infinity).padding(.bottom, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 19).padding(.top, 19).padding(.bottom, 16)
        }
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(K.paper))
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 2, y: 3)
        .padding(16)
        .frame(width: 360)
        .frame(minHeight: 509, alignment: .top)
        .background(K.bg)
        .environment(\.colorScheme, .light)
    }

    private func label(_ t: String) -> some View {
        Text(t.uppercased()).font(f(10.7, .bold)).kerning(0.6).foregroundColor(K.green).padding(.bottom, 6)
    }

    private func rule() -> some View {
        Rectangle().fill(K.line).frame(height: 0.7).padding(.bottom, 11)
    }

    private func lineView(_ l: DaySlip.Line) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(l.title).font(f(12.7, .bold)).foregroundColor(K.ink)
            Text(l.detail).font(f(12)).foregroundColor(K.ink2)
        }
        .padding(.bottom, 6)
    }
}

/// Nút "Gửi phiếu ngày" (bản đầy đủ): viền xanh cả hàng, dòng nhỏ nói phiếu có gì. Ảnh dựng khi bấm (đúng mốc, bộ lọc đang xem).
struct PickSlipButton: View {
    let sub: String
    let slip: () -> DaySlip.Slip
    @State private var item: SlipShare?

    var body: some View {
        Button {
            let s = slip()
            if let img = ShareRender.image(DaySlipCard(s: s)) { item = SlipShare(image: img, text: DaySlip.shared.text(s: s)) }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "square.and.arrow.up").font(.system(size: 19)).foregroundColor(LAColor.acc).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Gửi phiếu ngày").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.acc)
            }
            .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 56)
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(LAColor.accLine, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(item: $item) { it in SlipShareSheet(share: it) }
        // CI: qa_share_card "slip" mở xem trước phiếu.
        .fullScreenCover(isPresented: .constant(UserDefaults.standard.string(forKey: "qa_share_card") == "slip")) {
            ScrollView { DaySlipCard(s: slip()) }.background(Color(hex: 0xF6F1E7).ignoresSafeArea())
        }
    }
}

struct SlipShare: Identifiable {
    let id = UUID()
    let image: Image
    let text: String
    var title = "Phiếu ngày"
}

/// Xem trước phiếu rồi gửi (Zalo, in, lưu ảnh), chữ của phiếu đi kèm.
struct SlipShareSheet: View {
    let share: SlipShare
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView { share.image.resizable().scaledToFit().padding(16) }
                .background(LAColor.bg.ignoresSafeArea())
                .navigationTitle(share.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        ShareLink(item: share.image, message: Text(share.text), preview: SharePreview(share.title, image: share.image)) { Text("Gửi") }
                    }
                }
        }
    }
}
