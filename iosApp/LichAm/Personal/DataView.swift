import SwiftUI
import UniformTypeIdentifiers
import LichAmCore

/// Sao lưu và chuyển máy (DataScreen Android): lưu ra tệp JSON cùng dạng với bản Android (mở được trên máy Android và ngược lại),
/// mở tệp để gộp vào máy này (chỉ thêm sự kiện, người thân chưa có, hồ sơ chỉ điền chỗ trống), xóa dữ liệu. Phần iPhone chưa dùng
/// (lá số, lời Thầy…) được giữ nguyên để lần xuất sau mang đủ sang máy Android.
struct DataView: View {
    @ObservedObject private var events = EventStore.shared
    @ObservedObject private var profile = ProfileStore.shared
    @State private var file: URL?
    @State private var importing = false
    @State private var pending: BackupContent?
    @State private var pendingBook: String?
    @State private var pendingNotes: String?
    @State private var message: String?
    @State private var confirmDelete = false
    @AppStorage("backup.lastExport") private var lastExport: Double = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Mang hồ sơ, sự kiện, thông tin điền trong văn khấn sang máy mới, iPhone hay Android đều được.")
                        .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    Text(counts).font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .padding(.horizontal, 4)

                card(icon: "square.and.arrow.up", title: "Lưu ra tệp", sub: lastLine) {
                    if let file {
                        ShareLink(item: file, preview: SharePreview(file.lastPathComponent)) {
                            buttonLabel("Lưu hoặc gửi tệp", filled: true)
                        }
                        .simultaneousGesture(TapGesture().onEnded { lastExport = Date().timeIntervalSince1970 })
                    } else {
                        Button { prepare() } label: { buttonLabel("Tạo tệp sao lưu", filled: true) }.buttonStyle(.plain)
                    }
                    Text("Tệp có thể có năm sinh và thông tin trong bài khấn. Chỉ gửi cho chính bạn (Lưu vào Tệp, iCloud Drive, hoặc gửi qua Zalo cho máy mới).")
                        .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                }

                card(icon: "square.and.arrow.down", title: "Mở tệp sao lưu", sub: "Từ máy cũ (iPhone hoặc Android)") {
                    Button { importing = true } label: { buttonLabel("Chọn tệp", filled: false) }.buttonStyle(.plain)
                    Text("Chỉ thêm sự kiện chưa có; hồ sơ chỉ điền chỗ còn trống, không đè dữ liệu trên máy này.")
                        .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                }

                if let message {
                    Text(message).font(LAType.secondary).foregroundColor(LAColor.ink)
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.accContainer))
                }

                Button(role: .destructive) { confirmDelete = true } label: {
                    Label("Xóa dữ liệu trên máy này", systemImage: "trash").font(LAType.secondaryStrong).foregroundColor(LAColor.red)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .padding(.top, 8)
            }
            .padding(16)
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle("Sao lưu & chuyển máy")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(LAColor.bg, for: .navigationBar)
        .onAppear { prepare() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .plainText, .data]) { result in
            guard case .success(let url) = result else { return }
            open(url)
        }
        .confirmationDialog("Mở tệp sao lưu", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible) {
            Button("Gộp vào máy này") { if let c = pending { merge(c) }; pending = nil }
            Button("Hủy", role: .cancel) { pending = nil }
        } message: {
            if let c = pending { Text(preview(c)) }
        }
        .confirmationDialog("Xóa dữ liệu?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Xóa hết", role: .destructive) { deleteAll() }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text("Xóa hồ sơ, người thân, sự kiện, thông tin trong văn khấn và phần đã giữ từ tệp sao lưu. Không hoàn tác được; nên lưu ra tệp trước.")
        }
    }

    private var counts: String {
        let n = events.events.filter { !$0.id.hasPrefix("fam-") }.count
        let f = FamilyStore.shared.members.count
        return "Trên máy: \(n) sự kiện" + (f > 0 ? ", \(f) người thân" : "") + (profile.birthYear != nil ? ", hồ sơ năm sinh \(profile.birthYear!)" : "")
    }

    private var lastLine: String {
        guard lastExport > 0 else { return "Chưa lưu lần nào" }
        let f = DateFormatter(); f.locale = Locale(identifier: "vi_VN"); f.dateFormat = "d/M/yyyy"
        return "Lần lưu gần nhất: \(f.string(from: Date(timeIntervalSince1970: lastExport)))"
    }

    private func card<C: View>(icon: String, title: String, sub: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundColor(LAColor.acc)
                    .frame(width: 40, height: 40).background(Circle().fill(LAColor.accContainer))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink3)
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.paper))
    }

    private func buttonLabel(_ t: String, filled: Bool) -> some View {
        Text(t).font(LAType.bodyStrong).foregroundColor(filled ? .white : LAColor.acc)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Capsule().fill(filled ? LAColor.accFill : LAColor.accContainer))
    }

    // MARK: xuất

    private func prepare() {
        let d = UserDefaults.standard
        var vk: [String: String] = [:]
        if let f = d.dictionary(forKey: "vk.fields") as? [String: String], !f.isEmpty { vk["fields"] = Self.json(f) }
        for (k, v) in d.dictionaryRepresentation() where k.hasPrefix("vk.e:") || k.hasPrefix("vk.b:") {
            if let m = v as? [String: String], !m.isEmpty { vk[String(k.dropFirst(3))] = Self.json(m) }
        }
        var text = BackupFile.shared.export(events: events.events, name: profile.name, gender: Int32(profile.genderCode),
                                            birthYear: Int32(profile.birthYear ?? 0), vk: vk,
                                            family: FamilyStore.shared.raw, keep: d.string(forKey: "backup.keep") ?? "",
                                            at: Int64(Date().timeIntervalSince1970 * 1000))
        if let book = d.string(forKey: "thaybook.items"), !book.isEmpty { text = BackupFile.shared.withThayBook(file: text, items: book) }
        if !ThayMemoryStore.shared.notes.isEmpty { text = BackupFile.shared.withPref(file: text, group: "laodai", key: "notes", value: ThayMemoryStore.shared.raw) }
        let s = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(BackupFile.shared.fileName(y: s.year, m: s.month, d: s.day))
        do { try text.write(to: url, atomically: true, encoding: .utf8); file = url } catch { file = nil }
    }

    private static func json(_ m: [String: String]) -> String {
        (try? JSONSerialization.data(withJSONObject: m)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }

    private static func dict(_ s: String) -> [String: String] {
        guard let data = s.data(using: .utf8), let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return o.compactMapValues { $0 as? String ?? ($0 as? NSNumber)?.stringValue }
    }

    // MARK: nhập

    private func open(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), data.count <= 2 * 1024 * 1024, let raw = String(data: data, encoding: .utf8),
              let c = BackupFile.shared.read(raw: raw, today: AppZone.todayJd()) else {
            message = "Tệp này không phải tệp sao lưu của Lịch Âm."
            return
        }
        pendingBook = BackupFile.shared.thayBook(raw: raw)
        pendingNotes = BackupFile.shared.pref(raw: raw, group: "laodai", key: "notes")
        pending = c
    }

    private func preview(_ c: BackupContent) -> String {
        var parts = ["\(BackupFile.shared.ownEvents(c: c)) sự kiện"]
        if c.birthYear > 0 { parts.append("hồ sơ năm sinh \(c.birthYear)") }
        if c.family > 0 { parts.append("\(c.family) người thân") }
        return "Tệp có " + parts.joined(separator: ", ") + ". Chỉ thêm phần chưa có trên máy này."
    }

    private func merge(_ c: BackupContent) {
        let added = events.addMissing(c.events)
        let addedFamily = FamilyStore.shared.addMissing(Family.shared.read(raw: c.familyRaw))
        var filled = false
        if profile.name.isEmpty && !c.name.isEmpty { profile.name = c.name; filled = true }
        if profile.female == nil && c.gender >= 0 { profile.female = c.gender == 1; filled = true }
        if profile.birthYear == nil && c.birthYear > 0 { profile.birthYear = Int(c.birthYear); filled = true }
        let d = UserDefaults.standard
        for (k, v) in c.vk {
            let key = k == "fields" ? "vk.fields" : "vk.\(k)"
            var cur = d.dictionary(forKey: key) as? [String: String] ?? [:]
            for (fk, fv) in Self.dict(v) where cur[fk] == nil { cur[fk] = fv }
            d.set(cur, forKey: key)
        }
        VanKhanPrefs.shared.reload()
        if let b = pendingBook { ThayBookStore.shared.merge(json: b) }
        if let n = pendingNotes { ThayMemoryStore.shared.merge(raw: n) }
        let old = d.string(forKey: "backup.keep") ?? ""
        d.set(old.isEmpty ? c.keep : BackupFile.shared.mergeKeep(old: old, new: c.keep), forKey: "backup.keep")
        message = BackupFile.shared.mergeLine(events: Int32(added), profile: filled, family: Int32(addedFamily))
        prepare()
    }

    private func deleteAll() {
        events.deleteAll()
        FamilyStore.shared.deleteAll()
        profile.name = ""; profile.female = nil; profile.birthYear = nil
        let d = UserDefaults.standard
        for k in d.dictionaryRepresentation().keys where k.hasPrefix("vk.") || k == "backup.keep" || k == "convert.recent" {
            d.removeObject(forKey: k)
        }
        VanKhanPrefs.shared.reload()
        message = "Đã xóa dữ liệu trên máy này."
        prepare()
    }
}
