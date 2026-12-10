import SwiftUI
import LichAmCore

/// Màu viền nâu vàng của dịp lễ (`nextBorder` ở Theme.kt).
let leEdge = LAColor.dyn(0xA07A26, 0xC9A04A)

/// Hình của dịp lễ. Android vẽ hình riêng (LichAmIcons); tạm dùng SF Symbols gần nghĩa, thay bằng hình riêng ở đợt sau.
func leSymbol(_ motif: String) -> String {
    switch motif {
    case "MOON_FULL": return "moonphase.full.moon"
    case "MOON_NEW": return "moon"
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
    let jd: Int32
    @State private var open = false
    @State private var reading: PrayerOpen?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let many = le.prayers.count > 1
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
            if let first = le.prayers.first {
                HStack(spacing: 8) {
                    Button {
                        if many { withAnimation(.easeInOut(duration: 0.2)) { open.toggle() } } else { reading = PrayerOpen(id: first.id, tab: 0) }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "flame").font(.system(size: 17, weight: .semibold))
                            Text("Đọc văn khấn" + (many ? " · \(le.prayers.count) bài" : "")).font(LAType.bodyStrong).lineLimit(1).minimumScaleFactor(0.8)
                            if many { Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .bold)) }
                        }
                        .foregroundColor(LeInk.on)
                        .padding(.horizontal, 14)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Capsule().fill(LeInk.button))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(many ? (open ? "Thu gọn danh sách bài khấn" : "Chọn bài khấn") : "Đọc \(first.title)")
                    Button { reading = PrayerOpen(id: first.id, tab: 1) } label: {
                        Text("Lễ vật").font(LAType.bodyStrong).foregroundColor(LAColor.lunar)
                            .padding(.horizontal, 16).frame(minHeight: 52)
                            .overlay(Capsule().strokeBorder(LAColor.lunar.opacity(0.55), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            if many && open {
                VStack(spacing: 0) {
                    ForEach(Array(le.prayers.enumerated()), id: \.offset) { i, p in
                        Button { reading = PrayerOpen(id: p.id, tab: 0) } label: {
                            HStack(spacing: 12) {
                                Text("\(i + 1)").font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                                    .frame(width: 28, height: 28)
                                    .background(Circle().fill(LAColor.gold.opacity(0.2)))
                                    .overlay(Circle().strokeBorder(LAColor.gold.opacity(0.5), lineWidth: 1))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(p.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                    if let n = p.note { Text(n).font(LAType.label).foregroundColor(LAColor.ink2) }
                                }
                                Spacer(minLength: 4)
                                Text("Đọc").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.lunar)
                            }
                            .padding(.vertical, 6).frame(minHeight: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Đọc \(p.title)")
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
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
        .sheet(item: $reading) { r in PrayerSheet(id: r.id, jd: jd, tab: r.tab) }
        .onAppear {
            // Chỉ cho ảnh chụp kiểm thử (CI): -qa_prayer list (sổ danh sách bài), read (mở bài đầu), offer (mở lễ vật).
            guard let q = UserDefaults.standard.string(forKey: "qa_prayer"), let first = le.prayers.first else { return }
            switch q {
            case "list": open = true
            case "read": reading = PrayerOpen(id: first.id, tab: 0)
            case "offer": reading = PrayerOpen(id: first.id, tab: 1)
            default: break
            }
        }
    }
}

/// Bài đang mở từ thẻ cúng: [tab] 0 bài khấn, 1 lễ vật.
struct PrayerOpen: Identifiable {
    let id: String
    let tab: Int
}

/// Màu nút đặc của thẻ cúng (leButton / leOnInk Android): nâu đồng đậm, chữ trắng; bản tối nâu đồng trầm, chữ kem.
enum LeInk {
    static let button = LAColor.dyn(0x945700, 0x6B5222)
    static let on = LAColor.dyn(0xFFFFFF, 0xF3E3BC)
}

/// Thẻ hôm trước ngày lễ (EveCard Android): nhiều nhà cúng từ tối hôm trước, nhắc lễ vật cần chuẩn bị.
struct EveCardView: View {
    let eve: SheetEve
    var onOpen: (() -> Void)? = nil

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
            if let open = onOpen {
                Button(action: open) {
                    Text("Xem lễ vật, văn khấn").font(LAType.secondaryStrong).foregroundColor(LeInk.on)
                        .padding(.horizontal, 18).frame(minHeight: 48)
                        .background(Capsule().fill(LeInk.button))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(LAColor.paper).overlay(shape.fill(LAColor.gold.opacity(0.1))))
        .overlay(shape.strokeBorder(LAColor.gold.opacity(0.45), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
