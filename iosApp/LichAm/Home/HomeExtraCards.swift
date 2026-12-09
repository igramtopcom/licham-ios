import SwiftUI
import UIKit
import LichAmCore

/// Thẻ ngày lễ lớn hôm nay (HolidayGreetingCard Android): dòng chào, lời của app; ngày người ta nhắn nhau thì có nút
/// "Gửi lời chúc" mở phần chọn người nhận ngay trong thẻ. Ngày lễ âm lịch dùng tông nâu đồng cho nút và chữ nhấn.
struct HolidayGreetingCardView: View {
    let g: SheetGreeting
    @Environment(\.tone) private var tone
    @Environment(\.dynamicTypeSize) private var dts
    @State private var open = false

    var body: some View {
        let ink = g.lunar ? LAColor.lunar : tone.acc
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(g.label).font(LAType.labelStrong).foregroundColor(ink)
                Text(g.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(g.line).font(LAType.secondary).foregroundColor(LAColor.ink2)
                .lineSpacing(LAType.spacing(15)).fixedSize(horizontal: false, vertical: true)
            if g.send {
                let toggle = Button { withAnimation(.easeInOut(duration: 0.2)) { open.toggle() } } label: {
                    HStack(spacing: 4) {
                        Text("Gửi lời chúc").font(LAType.bodyStrong)
                        Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(ink)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(g.lunar ? LAColor.gold.opacity(0.18) : tone.accContainer))
                }
                .buttonStyle(.plain)
                if dts >= .xxxLarge {
                    VStack(spacing: 4) { toggle; ReadLink(ink: ink) }
                } else {
                    HStack(spacing: 8) { toggle; ReadLink(ink: ink).frame(maxWidth: .infinity) }
                }
                if open { GreetingPicker(greetings: g.greetings, ink: ink, lunar: g.lunar) }
            } else {
                ReadLink(ink: tone.acc, chevron: true)
            }
        }
        .card()
    }
}

/// Lối "Đọc về ngày này". Trang bài viết ngày lễ đang làm ở đợt Sự kiện nên tạm thời chưa bấm được.
private struct ReadLink: View {
    let ink: Color
    var chevron = false
    var body: some View {
        HStack(spacing: 2) {
            Text("Đọc về ngày này").font(chevron ? LAType.secondaryStrong : LAType.bodyStrong)
            if chevron { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)) }
        }
        .foregroundColor(ink)
        .frame(minHeight: 44)
    }
}

/// Chọn người nhận, đọc lời, đổi lời khác, rồi gửi qua bảng chia sẻ của máy hoặc sao chép.
struct GreetingPicker: View {
    let greetings: [GreetingLine]
    let ink: Color
    let lunar: Bool
    @State private var who: String = ""
    @State private var idx = 0
    @State private var copied = false
    @Environment(\.tone) private var tone

    var body: some View {
        let names = greetings.reduce(into: [String]()) { if !$0.contains($1.to) { $0.append($1.to) } }
        let current = who.isEmpty ? (names.first ?? "") : who
        let list = greetings.filter { $0.to == current }
        let text = list.isEmpty ? "" : list[idx % list.count].text
        let fill = lunar ? LAColor.lunar : tone.accFill
        VStack(alignment: .leading, spacing: 12) {
            Text("Gửi cho ai?").font(LAType.secondary).foregroundColor(LAColor.ink2)
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(names, id: \.self) { n in
                    let on = n == current
                    Button { who = n; idx = 0; copied = false } label: {
                        HStack(spacing: 6) {
                            if on { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)) }
                            Text(n).font(LAType.secondaryStrong).lineLimit(1)
                        }
                        .foregroundColor(on ? ink : LAColor.ink)
                        .padding(.horizontal, 16).frame(minHeight: 44)
                        .background(Capsule().fill(on ? (lunar ? LAColor.gold.opacity(0.18) : tone.accContainer) : LAColor.paper))
                        .overlay(Capsule().stroke(on ? ink : LAColor.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(text).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(9).fixedSize(horizontal: false, vertical: true)
                if list.count > 1 {
                    Button { idx = (idx + 1) % list.count; copied = false } label: {
                        Text("Lời khác (\(idx % list.count + 1)/\(list.count))").font(LAType.labelStrong).foregroundColor(ink).frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                } else {
                    Spacer().frame(height: 10)
                }
            }
            .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
            HStack(spacing: 8) {
                ShareLink(item: text) {
                    Text("Gửi").font(LAType.bodyStrong).foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(fill))
                }
                Button { UIPasteboard.general.string = text; copied = true } label: {
                    HStack(spacing: 6) {
                        if copied { Image(systemName: "checkmark") }
                        Text(copied ? "Đã chép" : "Sao chép").font(LAType.bodyStrong)
                    }
                    .foregroundColor(ink)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .overlay(Capsule().stroke(ink.opacity(0.6), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Thẻ "Xuất hành đầu năm" (tháng Giêng trong dịp Tết): hướng Hỷ Thần, Tài Thần, Hạc Thần; giờ tốt theo Lý Thuần Phong.
struct XuatHanhCardView: View {
    let x: SheetXuat
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let large = dts >= .xxxLarge
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Xuất hành đầu năm", trailing: x.day)
            ForEach(x.gods, id: \.god) { g in
                let color = g.avoid ? LAColor.red : LAColor.lunar
                HStack(spacing: 10) {
                    Image(systemName: "safari").font(.system(size: 20)).foregroundColor(color)
                    if large {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(g.god).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            Text("\(g.direction) · \(g.note)").font(LAType.secondary).foregroundColor(color)
                        }
                        Spacer(minLength: 0)
                    } else {
                        Text(g.god).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        Spacer(minLength: 8)
                        Text(g.direction).font(LAType.bodyStrong).foregroundColor(color).lineLimit(1)
                        Text(g.note).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(1)
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(g.avoid ? LAColor.accLine : .clear, lineWidth: 1))
                .accessibilityElement(children: .combine)
            }
            Text(x.note).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            Text("Giờ tốt để xuất hành (theo Lý Thuần Phong)").font(LAType.secondary).foregroundColor(LAColor.ink3)
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(x.hours, id: \.name) { h in
                    HStack(spacing: 6) {
                        Text(h.name).font(LAType.secondaryStrong).foregroundColor(h.past ? LAColor.ink3 : LAColor.lunar)
                        Text(h.range + (h.past ? " · đã qua" : "")).font(LAType.secondary).foregroundColor(h.past ? LAColor.ink3 : LAColor.ink)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(h.past ? LAColor.paper2 : .clear))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(h.past ? .clear : LAColor.nextBorder, lineWidth: 1))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let n = x.clashNote {
                Rectangle().fill(LAColor.line2).frame(height: 1)
                Text(n).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
    }
}
