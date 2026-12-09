import SwiftUI
import LichAmCore

/// Trang đọc một bài văn khấn, mở từ thẻ cúng lễ ở Trang chủ (bài khấn hoặc lễ vật). Chữ bài theo trang chi tiết bài của Android
/// (cỡ 17, dòng 1,7); ngày âm, năm tự điền theo ngày khấn, ô chưa điền nhắc tự đọc. Phần điền tên, chế độ khấn toàn màn hình
/// thuộc đợt Văn khấn.
struct PrayerSheet: View {
    let id: String
    let jd: Int32
    /// 0 = bài khấn, 1 = lễ vật và cách cúng.
    @State var tab: Int
    @AppStorage("vk.region") private var region = "b"
    @AppStorage("vk.size") private var size: Double = 17
    @State private var variant = 0
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var prefs = VanKhanPrefs.shared

    var body: some View {
        NavigationStack {
            if let doc = PrayerText.shared.doc(id: id) {
                content(doc)
                    .navigationTitle(doc.title)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Đóng") { dismiss() }.font(LAType.secondaryStrong).tint(LAColor.lunar)
                        }
                        ToolbarItemGroup(placement: .topBarTrailing) {
                            Button { prefs.toggleFavorite(id) } label: {
                                Image(systemName: prefs.isFavorite(id) ? "pin.fill" : "pin")
                            }
                            .accessibilityLabel(prefs.isFavorite(id) ? "Bỏ ghim khỏi Bài nhà tôi" : "Ghim vào Bài nhà tôi")
                            Menu {
                                Button { size = max(15, size - 2) } label: { Label("Chữ nhỏ hơn", systemImage: "textformat.size.smaller") }
                                Button { size = min(29, size + 2) } label: { Label("Chữ to hơn", systemImage: "textformat.size.larger") }
                            } label: { Image(systemName: "textformat.size") }
                            .accessibilityLabel("Cỡ chữ bài khấn")
                            ShareLink(item: PrayerText.shared.share(id: id, tpl: tplIndex, jd: jd)) { Image(systemName: "square.and.arrow.up") }
                                .accessibilityLabel("Chia sẻ bài khấn")
                        }
                    }
                    .tint(LAColor.lunar)
            } else {
                Text("Không tìm thấy bài khấn").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
        }
    }

    private var tplIndex: Int32 { PrayerText.shared.templateIndex(id: id, region: region, variant: Int32(variant)) }

    @ViewBuilder
    private func content(_ doc: PrayerDoc) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !doc.sub.isEmpty {
                    Text(doc.sub).font(LAType.label).foregroundColor(LAColor.ink2)
                }
                Picker("Phần", selection: $tab) {
                    Text("Bài khấn").tag(0)
                    Text("Lễ vật, cách cúng").tag(1)
                }
                .pickerStyle(.segmented)
                if tab == 0 {
                    if !doc.variants.isEmpty {
                        Picker("Bản", selection: Binding(
                            get: { doc.regional ? max(0, doc.regionKeys.firstIndex(of: region) ?? 0) : variant },
                            set: { i in if doc.regional { region = doc.regionKeys[i] } else { variant = i } }
                        )) {
                            ForEach(Array(doc.variants.enumerated()), id: \.offset) { i, v in Text(v).tag(i) }
                        }
                        .pickerStyle(.segmented)
                    }
                    PrayerBody(blocks: PrayerText.shared.blocks(id: id, tpl: tplIndex, jd: jd, hideNotes: false), size: CGFloat(size))
                    if !doc.source.isEmpty {
                        Text(doc.source).font(LAType.label).foregroundColor(LAColor.ink3).padding(.top, 8)
                    }
                } else {
                    ListSection(title: "Lễ vật", lines: doc.offerings, numbered: false)
                    ListSection(title: "Cách cúng", lines: doc.instructions, numbered: true)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 16)
        }
        .background(LAColor.paper.ignoresSafeArea())
    }
}

private struct ListSection: View {
    let title: String
    let lines: [String]
    let numbered: Bool
    var body: some View {
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                ForEach(Array(lines.enumerated()), id: \.offset) { _, ln in
                    if ln.hasSuffix(":") {
                        Text(ln).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                    } else if numbered, let dot = ln.firstIndex(of: "."), ln[..<dot].allSatisfy(\.isNumber), !ln[..<dot].isEmpty {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(String(ln[..<dot])).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                                .frame(width: 24, height: 24).background(Circle().fill(LAColor.gold.opacity(0.18)))
                            Text(ln[ln.index(after: dot)...].trimmingCharacters(in: .whitespaces)).font(LAType.secondary).foregroundColor(LAColor.ink)
                                .lineSpacing(LAType.spacing(15)).fixedSize(horizontal: false, vertical: true)
                        }
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(LAColor.gold).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                            Text(ln).font(LAType.secondary).foregroundColor(LAColor.ink)
                                .lineSpacing(LAType.spacing(15)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper2))
        }
    }
}

/// Chữ bài khấn: tiêu đề phần (Bài 1/2 · …), lời dặn nghiêng nhạt, "Nam mô A Di Đà Phật!" kèm số lần, đoạn khấn; ô chưa điền tô nền vàng nhạt.
struct PrayerBody: View {
    let blocks: [PrayerBlock]
    let size: CGFloat

    var body: some View {
        let headings = blocks.filter { $0.kind == 0 }.count
        VStack(alignment: .leading, spacing: size * 0.55) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { i, b in
                switch b.kind {
                case 0:
                    let n = blocks[...i].filter { $0.kind == 0 }.count
                    VStack(alignment: .leading, spacing: 4) {
                        Rectangle().fill(LAColor.ink3.opacity(0.35)).frame(height: 1)
                        Text((headings > 1 ? "Bài \(n)/\(headings) · " : "") + b.text)
                            .font(.custom("SVN-GilroyBold", size: size * 0.72, relativeTo: .body)).foregroundColor(LAColor.lunar)
                    }
                    .padding(.top, size * 0.4)
                    .accessibilityAddTraits(.isHeader)
                case 1:
                    Text(b.text).font(.custom("SVN-Gilroy", size: size * 0.7, relativeTo: .body).italic()).foregroundColor(LAColor.ink3)
                        .fixedSize(horizontal: false, vertical: true)
                case 2:
                    HStack(spacing: 10) {
                        Text(b.text).font(prayerFont)
                        if b.times > 1 {
                            Text("×\(b.times) · \(b.cue ?? "vái")")
                                .font(.custom("SVN-GilroyBold", size: max(14, size * 0.62), relativeTo: .body)).foregroundColor(LAColor.lunar)
                                .padding(.horizontal, 10).padding(.vertical, 2)
                                .overlay(Capsule().stroke(LAColor.lunar.opacity(0.6), lineWidth: 1))
                        }
                    }
                    .foregroundColor(LAColor.ink)
                default:
                    Text(attributed(b.lines)).font(prayerFont).foregroundColor(LAColor.ink)
                        .lineSpacing(size * 0.7).fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private var prayerFont: Font { .custom("SVN-Gilroy", size: size, relativeTo: .body) }

    private func attributed(_ lines: [[PrayerSeg]]) -> AttributedString {
        var out = AttributedString()
        for (i, line) in lines.enumerated() {
            if i > 0 { out += AttributedString("\n") }
            for seg in line {
                var a = AttributedString(seg.text)
                if seg.blank {
                    a.foregroundColor = LAColor.ink3
                    a.backgroundColor = LAColor.gold.opacity(0.2)
                }
                out += a
            }
        }
        return out
    }
}
