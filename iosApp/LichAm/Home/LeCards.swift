import SwiftUI
import LichAmCore

/// Màu viền nâu vàng của dịp lễ (`nextBorder` ở Theme.kt).
let leEdge = LAColor.dyn(0xA07A26, 0xC9A04A)

/// Hình của dịp lễ. Android vẽ hình riêng (LichAmIcons); tạm dùng SF Symbols gần nghĩa, thay bằng hình riêng ở đợt sau.
func leSymbol(_ motif: String) -> String {
    switch motif {
    case "MOON_FULL": return "moonphase.full.moon"
    case "MOON_NEW": return "moonphase.new.moon"
    case "LANTERN": return "lamp.ceiling"
    case "LOTUS": return "leaf"
    case "CARP": return "fish"
    case "BLOSSOM": return "camera.macro"
    case "INCENSE": return "flame"
    case "CAY_NEU": return "tree"
    default: return "sparkles"
    }
}

/// Ô vàng đồng nhạt chứa hình của dịp (khác ô xanh của công cụ), như LeBadge Android.
struct LeBadge: View {
    let motif: String
    var box: CGFloat = 48
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: box * 0.32)
        Image(systemName: leSymbol(motif))
            .font(.system(size: box * 0.44, weight: .regular))
            .foregroundColor(leEdge)
            .frame(width: box, height: box)
            .background(shape.fill(LAColor.paper).overlay(shape.fill(LAColor.gold.opacity(0.24))))
            .overlay(shape.strokeBorder(LAColor.gold.opacity(0.45), lineWidth: 1))
            .accessibilityHidden(true)
    }
}

/// Thẻ cúng lễ dưới tờ lịch (LeCard Android): nhãn, tiêu đề, giờ đẹp, các bài khấn của ngày, ghi chú.
/// Màn Văn khấn chưa có trên iPhone nên chưa có nút "Đọc văn khấn", "Lễ vật": chỉ liệt kê bài, không để nút giả.
struct LeCardView: View {
    let le: SheetLe

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                LeBadge(motif: le.motif)
                VStack(alignment: .leading, spacing: 1) {
                    Text(le.label).font(LAType.chip).kerning(0.6).foregroundColor(LAColor.lunar)
                    Text(le.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    if let sub = le.sub { Text(sub).font(LAType.label).foregroundColor(LAColor.ink2) }
                }
            }
            if let hours = le.hours {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "clock").foregroundColor(LAColor.ink2).accessibilityHidden(true)
                    Text(hours).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(le.prayers.enumerated()), id: \.offset) { i, p in
                    HStack(spacing: 12) {
                        Text("\(i + 1)").font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(LAColor.gold.opacity(0.2)))
                            .overlay(Circle().strokeBorder(LAColor.gold.opacity(0.5), lineWidth: 1))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(p.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            if let n = p.note { Text(n).font(LAType.label).foregroundColor(LAColor.ink2) }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            if let note = le.note {
                Text(note).font(LAType.label).foregroundColor(LAColor.ink2)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.gold.opacity(0.1)))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(LAColor.paper))
        .overlay(shape.strokeBorder(LAColor.gold.opacity(0.55), lineWidth: 1))
    }
}

/// Thẻ hôm trước ngày lễ (EveCard Android): nhiều nhà cúng từ tối hôm trước, nhắc lễ vật cần chuẩn bị.
struct EveCardView: View {
    let eve: SheetEve

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                LeBadge(motif: eve.motif, box: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(eve.title).font(LAType.emphasis).foregroundColor(LAColor.ink)
                    Text(eve.line).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text(eve.prepare).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(LAColor.paper).overlay(shape.fill(LAColor.gold.opacity(0.1))))
        .overlay(shape.strokeBorder(LAColor.gold.opacity(0.45), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
