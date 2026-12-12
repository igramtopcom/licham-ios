import SwiftUI
import LichAmCore

/// Trang đọc một bài văn khấn (VkDetail Android): bài khấn hoặc lễ vật, cách cúng; ngày âm, năm tự điền theo ngày khấn. Thẻ
/// "Thông tin trong bài" mở bảng điền tên người khấn, địa chỉ, người được giỗ…; ô chưa điền nhắc tự đọc. Nút Khấn mở toàn màn
/// chữ to, bỏ lời dặn, màn hình không tắt. Mở từ giỗ trong tab Sự kiện ([eventId]) thì điền sẵn người được giỗ, ngày mất.
struct PrayerSheet: View {
    let id: String
    let jd: Int32
    /// 0 = bài khấn, 1 = lễ vật và cách cúng.
    @State var tab: Int
    var eventId: String? = nil
    @AppStorage("vk.region") private var region = "b"
    @AppStorage("vk.size") private var size: Double = 17
    @State private var variant = 0
    @State private var filling = false
    @State private var praying = false
    @State private var askFill: [String] = []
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
                            ShareLink(item: PrayerText.shared.shareWith(id: id, tpl: tplIndex, values: values)) { Image(systemName: "square.and.arrow.up") }
                                .accessibilityLabel("Chia sẻ bài khấn")
                        }
                    }
                    .tint(LAColor.lunar)
                    .sheet(isPresented: $filling) {
                        PersonalizeSheet(id: id, tpl: tplIndex, event: event, personKey: personKey)
                    }
                    .onAppear {
                        switch UserDefaults.standard.string(forKey: "qa_prayer") {
                        case "fill": filling = true
                        case "pray": praying = true
                        default: break
                        }
                    }
                    .fullScreenCover(isPresented: $praying) {
                        PrayingView(title: doc.title, blocks: PrayerText.shared.blocksWith(id: id, tpl: tplIndex, values: values, hideNotes: true), size: CGFloat(size))
                    }
            } else {
                Text("Không tìm thấy bài khấn").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
        }
    }

    private var tplIndex: Int32 { PrayerText.shared.templateIndex(id: id, region: region, variant: Int32(variant)) }

    private var event: UserEvent? { eventId.flatMap { EventStore.shared.event(id: $0) } }

    private var personKey: String { eventId.map { "e:\($0)" } ?? PrayerFill.shared.personKey(id: id) }

    /// Bộ giá trị đọc bài: ô chung đã điền, người mất (theo giỗ hoặc theo bài), tự điền theo ngày.
    private var values: [String: String] {
        var stored = prefs.fields
        // Tên người khấn chưa điền: lấy tên trong hồ sơ Cá nhân (như VanKhanStore.defaults Android).
        if (stored["ten_nguoi_khan"] ?? "").isEmpty, !ProfileStore.shared.name.isEmpty { stored["ten_nguoi_khan"] = ProfileStore.shared.name }
        if stored["nam_sinh"] == nil, let by = ProfileStore.shared.birthYear, by > 0 {
            stored["nam_sinh"] = PrayerFill.shared.birthYearText(year: Int32(by))
        }
        let person = prefs.person(personKey)
        let e = event
        let rel = Int(person["rel"] ?? "") ?? e.map { Int(PrayerFill.shared.guessGioRelation(eventTitle: $0.title)) } ?? -1
        let deceased = PrayerFill.shared.gioDeceased(relation: Int32(rel), fullName: person["name"] ?? "")
        let death = e.map { PrayerFill.shared.deathText(e: $0) } ?? person["ngay_mat"] ?? ""
        return PrayerFill.shared.values(jd: jd, stored: stored, deceased: deceased, death: death, grave: person["mo_tang"] ?? "",
                                        tienThuong: PrayerFill.shared.tienThuong(event: e, jd: jd))
    }

    @ViewBuilder
    private func content(_ doc: PrayerDoc) -> some View {
        let v = values
        let inputs = PrayerFill.shared.inputs(id: id, tpl: tplIndex)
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
                    if !inputs.isEmpty { infoCard(inputs, v) }
                    ForEach(inputs.filter { $0.choice != nil && v[$0.key] == nil }, id: \.key) { inp in
                        if let c = inp.choice { ChoiceAsk(choice: c) { prefs.saveChoice(c.key, $0) } }
                    }
                    Button {
                        // Còn chỗ trống (tên, địa chỉ, bố mẹ còn hay đã khuất): hỏi điền trước, không đưa người khấn vào bài toàn chỗ trống.
                        let m = PrayerFill.shared.missing(id: id, tpl: tplIndex, values: v)
                        if m.isEmpty { praying = true } else { askFill = m }
                    } label: {
                        Label("Mở bài để khấn", systemImage: "flame").font(LAType.bodyStrong).foregroundColor(LeInk.on)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Capsule().fill(LeInk.button))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Mở bài toàn màn hình, chữ to, màn hình không tắt")
                    Text("Chữ to, màn hình luôn sáng").font(LAType.label).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity).padding(.top, -6)
                    .alert("Điền tên trước?", isPresented: Binding(get: { !askFill.isEmpty }, set: { if !$0 { askFill = [] } })) {
                        Button("Điền thông tin") { askFill = []; filling = true }
                        Button("Khấn luôn") { askFill = []; praying = true }
                    } message: {
                        Text("Bài còn chỗ trống: \(askFill.map { $0.lowercased() }.joined(separator: ", ")). Điền một lần, bài nào cũng tự điền. Khấn luôn thì chỗ trống hiện lời nhắc để tự đọc.")
                    }
                    PrayerBody(blocks: PrayerText.shared.blocksWith(id: id, tpl: tplIndex, values: v, hideNotes: false), size: CGFloat(size))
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

    /// Thẻ "Thông tin trong bài": các ô đã điền, ô còn thiếu, nút điền.
    private func infoCard(_ inputs: [PrayerInput], _ v: [String: String]) -> some View {
        let missing = PrayerFill.shared.missing(id: id, tpl: tplIndex, values: v)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Thông tin trong bài").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                Spacer()
                Button(missing.isEmpty ? "Sửa" : "Điền thông tin") { filling = true }
                    .font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).frame(minHeight: 44)
            }
            ForEach(inputs.filter { $0.choice == nil }, id: \.key) { inp in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(inp.label).font(LAType.label).foregroundColor(LAColor.ink3).frame(width: 118, alignment: .leading)
                    if let val = v[inp.key], !val.isEmpty {
                        Text(val).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(inp.optional ? "Không bắt buộc" : "Chưa điền").font(LAType.secondary).foregroundColor(LAColor.ink3)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if !missing.isEmpty {
                Text("Chưa điền thì khi khấn tự đọc chỗ đó.").font(LAType.label).foregroundColor(LAColor.ink3)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.gold.opacity(0.1)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(LAColor.gold.opacity(0.35), lineWidth: 1))
    }
}

/// Hỏi ngay trong bài khi chưa chọn (bố mẹ còn hay đã khuất): không đoán thay người khấn.
private struct ChoiceAsk: View {
    let choice: PrayerChoice
    let onPick: (Int) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(choice.ask).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            if !choice.hint.isEmpty { Text(choice.hint).font(LAType.label).foregroundColor(LAColor.ink2) }
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(Array(choice.options.enumerated()), id: \.offset) { i, o in
                    Button { onPick(i) } label: {
                        Text(o.label).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(Capsule().stroke(LAColor.lunar.opacity(0.6), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper2))
    }
}

/// Bảng điền thông tin (PersonalizeSheet Android): ô chữ, ô chọn, người được giỗ (danh xưng + họ tên), ngày mất, nơi an táng.
struct PersonalizeSheet: View {
    let id: String
    let tpl: Int32
    let event: UserEvent?
    let personKey: String
    @Environment(\.dismiss) private var dismiss
    @State private var text: [String: String] = [:]
    @State private var choice: [String: Int] = [:]
    @State private var rel = -1
    @State private var name = ""
    @State private var death = ""
    @State private var grave = ""
    @State private var loaded = false

    var body: some View {
        let inputs = PrayerFill.shared.inputs(id: id, tpl: tpl)
        NavigationStack {
            Form {
                ForEach(inputs, id: \.key) { inp in
                    section(inp)
                }
                Section {
                    Text("Tên, địa chỉ dùng chung cho mọi bài. Người mất chỉ điền cho \(event != nil ? "lần giỗ này" : "bài này"). Chỉ lưu trên máy.")
                        .font(LAType.label).foregroundColor(LAColor.ink3)
                }
            }
            .scrollContentBackground(.hidden)
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Thông tin trong bài")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Lưu") { save(inputs) }.fontWeight(.bold) }
            }
            .tint(LAColor.lunar)
        }
        .onAppear { load(inputs) }
    }

    @ViewBuilder private func section(_ inp: PrayerInput) -> some View {
        Section {
            if let c = inp.choice {
                Picker(inp.label, selection: Binding(get: { choice[c.key] ?? -1 }, set: { choice[c.key] = $0 })) {
                    if c.fallback < 0 { Text("Chưa chọn").tag(-1) }
                    ForEach(Array(c.options.enumerated()), id: \.offset) { i, o in Text(o.label).tag(i) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } else if inp.key == "ten_nguoi_mat" {
                Picker("Danh xưng", selection: $rel) {
                    Text("Không ghi").tag(-1)
                    ForEach(Array(PrayerFill.shared.GIO_RELATIONS.enumerated()), id: \.offset) { i, r in Text(r).tag(i) }
                }
                TextField("Họ tên người mất", text: $name).textInputAutocapitalization(.words)
                let preview = PrayerFill.shared.gioDeceased(relation: Int32(rel), fullName: name)
                if !preview.isEmpty { Text("Đọc là: \(preview)").font(LAType.label).foregroundColor(LAColor.ink2) }
            } else if inp.key == "ngay_mat" {
                if let e = event {
                    Text(PrayerFill.shared.deathText(e: e)).foregroundColor(LAColor.ink2)
                } else {
                    TextField("VD: 16 tháng Mười năm Bính Thân", text: $death)
                }
            } else if inp.key == "mo_tang" {
                TextField("Nơi an táng (không bắt buộc)", text: $grave)
            } else {
                TextField(inp.label, text: Binding(get: { text[inp.key] ?? "" }, set: { text[inp.key] = $0 }))
                    .textInputAutocapitalization(inp.key.hasPrefix("ten") || inp.key == "ho_gia_dinh" ? .words : .sentences)
            }
        } header: {
            Text(inp.choice?.ask ?? inp.label)
        } footer: {
            if inp.key == "ngay_mat" && event != nil { Text("Lấy từ ngày giỗ trong tab Sự kiện.") }
            else if !inp.hint.isEmpty { Text(inp.hint) }
        }
    }

    private func load(_ inputs: [PrayerInput]) {
        guard !loaded else { return }
        loaded = true
        let p = VanKhanPrefs.shared
        for inp in inputs {
            if let c = inp.choice { choice[c.key] = Int(PrayerFill.shared.choiceIndex(c: c, stored: p.fields)) }
            else { text[inp.key] = p.fields[inp.key] ?? "" }
        }
        let person = p.person(personKey)
        rel = Int(person["rel"] ?? "") ?? event.map { Int(PrayerFill.shared.guessGioRelation(eventTitle: $0.title)) } ?? -1
        name = person["name"] ?? ""
        death = person["ngay_mat"] ?? ""
        grave = person["mo_tang"] ?? ""
    }

    private func save(_ inputs: [PrayerInput]) {
        var f: [String: String] = [:]
        for inp in inputs where !inp.aboutDeceased {
            if let c = inp.choice { if let i = choice[c.key], i >= 0 { f[c.key] = String(i) } }
            else { f[inp.key] = text[inp.key] ?? "" }
        }
        var person: [String: String] = ["rel": rel >= 0 ? String(rel) : "", "name": name, "mo_tang": grave]
        if event == nil { person["ngay_mat"] = death }
        VanKhanPrefs.shared.save(fields: f, personKey: personKey, person: person)
        dismiss()
    }
}

/// Bảng màu đọc khi khấn (READ_THEMES Android): Sáng, Kem, Tối.
struct ReadTheme {
    let name: String, bg: Color, ink: Color, ink3: Color, accent: Color, panel: Color, chip: Color
    static let all = [
        ReadTheme(name: "Sáng", bg: Color(hex: 0xFFFFFF), ink: Color(hex: 0x212121), ink3: Color(hex: 0x5F5F5F), accent: Color(hex: 0x6E4F0E),
                  panel: Color(hex: 0xFFFFFF), chip: Color.black.opacity(0.08)),
        ReadTheme(name: "Kem", bg: Color(hex: 0xF5E6C4), ink: Color(hex: 0x2C1A0E), ink3: Color(hex: 0x6B5434), accent: Color(hex: 0x7A4A12),
                  panel: Color(hex: 0xFFF8E8), chip: Color(hex: 0x2C1A0E).opacity(0.1)),
        ReadTheme(name: "Tối", bg: Color(hex: 0x141414), ink: Color(hex: 0xE5DDD0), ink3: Color(hex: 0xA39C90), accent: Color(hex: 0xE6C27A),
                  panel: Color(hex: 0x242424), chip: Color(hex: 0xE5DDD0).opacity(0.1)),
    ]
}

/// Chế độ khấn (VanKhanReader Android): toàn màn, chỉ còn lời cần đọc, màn hình không tự tắt. Nút "Aa" mở bảng cách hiển thị
/// (Sáng / Kem / Tối, cỡ chữ Vừa / To / Rất to, tự cuộn Tắt / Chậm / Vừa / Nhanh). Chạm nửa dưới màn hình là lật xuống một đoạn.
/// Tự cuộn dừng ở chỗ sang bài kế ("vái rồi khấn tiếp") và ở cuối bài.
struct PrayingView: View {
    let title: String
    let blocks: [PrayerBlock]
    let size: CGFloat
    @Environment(\.dismiss) private var dismiss
    @AppStorage("vk.readTheme") private var theme = 1
    @AppStorage("vk.readSize") private var sizeIx = 1
    @State private var speed = 0
    @State private var panel = false
    @State private var at = 0
    @State private var paused: String?

    private static let sizes: [(String, CGFloat)] = [("Vừa", 26), ("To", 32), ("Rất to", 40)]
    private static let speeds = ["Tắt", "Chậm", "Vừa", "Nhanh"]

    var body: some View {
        let t = ReadTheme.all[min(max(theme, 0), 2)]
        let fs = Self.sizes[min(max(sizeIx, 0), 2)].1
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        PrayerBody(blocks: blocks, size: fs, ink: t.ink, ink3: t.ink3, accent: t.accent)
                        Color.clear.frame(height: 240)
                    }
                    .padding(.horizontal, 22).padding(.vertical, 20)
                }
                .background(t.bg.ignoresSafeArea())
                .overlay(alignment: .bottom) {
                    // Chạm nửa dưới: lật xuống một đoạn (đặt máy lên bàn thờ, tay cầm hương vẫn chạm được).
                    Color.clear.contentShape(Rectangle()).frame(maxWidth: .infinity).frame(height: 180)
                        .onTapGesture { step(proxy) }
                        .accessibilityHidden(true)
                }
                .overlay(alignment: .bottom) { if panel { controls(t) } }
                .overlay(alignment: .top) {
                    if let msg = paused {
                        Text(msg).font(LAType.secondaryStrong).foregroundColor(t.ink).padding(.horizontal, 14).padding(.vertical, 10)
                            .background(Capsule().fill(t.panel)).overlay(Capsule().stroke(t.ink3.opacity(0.3), lineWidth: 1)).padding(.top, 8)
                    }
                }
                .task(id: "\(speed)|\(at)|\(sizeIx)") { await autoStep(proxy) }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(t.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(theme == 2 ? .dark : .light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Xong") { dismiss() }.fontWeight(.bold) }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { withAnimation { panel.toggle() } } label: { Text("Aa").font(.system(size: 18, weight: .bold)) }
                        .accessibilityLabel("Cách hiển thị")
                }
            }
            .tint(t.accent)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func step(_ proxy: ScrollViewProxy) {
        guard at < blocks.count - 1 else { return }
        paused = nil
        at += 1
        withAnimation(.easeInOut(duration: 0.5)) { proxy.scrollTo(at, anchor: .top) }
    }

    /// Tự cuộn theo đoạn: thời gian mỗi đoạn theo độ dài chữ và tốc độ; tới đầu bài kế hoặc cuối bài thì dừng.
    private func autoStep(_ proxy: ScrollViewProxy) async {
        guard speed > 0, at < blocks.count else { return }
        let chars = Double(blocks[at].text.count + blocks[at].lines.reduce(0) { $0 + $1.reduce(0) { $0 + $1.text.count } })
        let perChar = [0, 0.16, 0.11, 0.07][speed] * Double(Self.sizes[min(max(sizeIx, 0), 2)].1) / 32
        try? await Task.sleep(nanoseconds: UInt64(max(2.5, chars * perChar) * 1_000_000_000))
        guard !Task.isCancelled else { return }
        if at >= blocks.count - 1 { paused = "Đã hết bài"; speed = 0; return }
        if blocks[at + 1].kind == 0 { paused = "Vái rồi khấn tiếp, chạm nửa dưới để sang bài kế"; speed = 0; return }
        step(proxy)
    }

    private func controls(_ t: ReadTheme) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cách hiển thị").font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (17))).foregroundColor(t.ink)
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { i in
                    let rt = ReadTheme.all[i]
                    Button { theme = i } label: {
                        VStack(spacing: 4) {
                            Text("Aa").font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (16))).foregroundColor(rt.ink)
                                .frame(width: 44, height: 44).background(Circle().fill(rt.bg))
                                .overlay(Circle().stroke(theme == i ? Color(hex: 0xC9962C) : t.ink3, lineWidth: theme == i ? 3 : 1.5))
                            Text(rt.name).font(.custom(theme == i ? "BeVietnamPro-Bold" : "BeVietnamPro-Regular", size: LAType.textScale * (13))).foregroundColor(t.ink)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(theme == i ? [.isSelected] : [])
                }
            }
            Text("Cỡ chữ").font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (15))).foregroundColor(t.ink)
            choices(t, Self.sizes.map(\.0), sizeIx) { sizeIx = $0 }
            Text("Tự cuộn").font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (15))).foregroundColor(t.ink)
            choices(t, Self.speeds, speed) { speed = $0; paused = nil }
            Text("Nút Aa ở góc trên mở lại bảng này. Chạm nửa dưới màn hình để lật xuống.").font(.custom("BeVietnamPro-Regular", size: LAType.textScale * (13))).foregroundColor(t.ink3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20).fill(t.panel))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(t.ink3.opacity(0.25), lineWidth: 1))
        .padding(12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func choices(_ t: ReadTheme, _ opts: [String], _ sel: Int, _ pick: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(opts.enumerated()), id: \.offset) { i, o in
                Button { pick(i) } label: {
                    Text(o).font(.custom(i == sel ? "BeVietnamPro-Bold" : "BeVietnamPro-Regular", size: LAType.textScale * (15)))
                        .foregroundColor(i == sel ? (t.name == "Tối" ? Color(hex: 0x2A1E06) : .white) : t.ink)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 22).fill(i == sel ? t.accent : Color.clear))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(i == sel ? [.isSelected] : [])
            }
        }
        .padding(4).background(RoundedRectangle(cornerRadius: 26).fill(t.chip))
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
    var ink: Color = LAColor.ink
    var ink3: Color = LAColor.ink3
    var accent: Color = LAColor.lunar

    var body: some View {
        let headings = blocks.filter { $0.kind == 0 }.count
        VStack(alignment: .leading, spacing: size * 0.55) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { i, b in
                Group {
                switch b.kind {
                case 0:
                    let n = blocks[...i].filter { $0.kind == 0 }.count
                    VStack(alignment: .leading, spacing: 4) {
                        Rectangle().fill(ink3.opacity(0.35)).frame(height: 1)
                        Text((headings > 1 ? "Bài \(n)/\(headings) · " : "") + b.text)
                            .font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (size * 0.72), relativeTo: .body)).foregroundColor(accent)
                    }
                    .padding(.top, size * 0.4)
                    .accessibilityAddTraits(.isHeader)
                case 1:
                    Text(b.text).font(.custom("BeVietnamPro-Regular", size: LAType.textScale * (size * 0.7), relativeTo: .body).italic()).foregroundColor(ink3)
                        .fixedSize(horizontal: false, vertical: true)
                case 2:
                    HStack(spacing: 10) {
                        Text(b.text).font(prayerFont)
                        if b.times > 1 {
                            Text("×\(b.times) · \(b.cue ?? "vái")")
                                .font(.custom("BeVietnamPro-Bold", size: LAType.textScale * (max(14, size * 0.62)), relativeTo: .body)).foregroundColor(accent)
                                .padding(.horizontal, 10).padding(.vertical, 2)
                                .overlay(Capsule().stroke(accent.opacity(0.6), lineWidth: 1))
                        }
                    }
                    .foregroundColor(ink)
                default:
                    Text(attributed(b.lines)).font(prayerFont).foregroundColor(ink)
                        .lineSpacing(size * 0.7).fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                }
                .id(i)
            }
        }
    }

    private var prayerFont: Font { .custom("BeVietnamPro-Regular", size: LAType.textScale * (size), relativeTo: .body) }

    private func attributed(_ lines: [[PrayerSeg]]) -> AttributedString {
        var out = AttributedString()
        for (i, line) in lines.enumerated() {
            if i > 0 { out += AttributedString("\n") }
            for seg in line {
                var a = AttributedString(seg.text)
                if seg.blank {
                    a.foregroundColor = ink3
                    a.backgroundColor = LAColor.gold.opacity(0.2)
                }
                out += a
            }
        }
        return out
    }
}
