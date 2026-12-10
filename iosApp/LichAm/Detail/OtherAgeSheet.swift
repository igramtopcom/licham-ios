import SwiftUI
import LichAmCore

/// Chip tuổi ở Tóm tắt ngày (AgeChips Android): tuổi của mình, người nhà có năm sinh, tuổi vừa xem, rồi nút "Tuổi khác".
struct DetailAgeChips: View {
    let mine: Int
    let shown: Int
    let recents: [Int]
    let onPick: (Int) -> Void
    let onOther: () -> Void
    @ObservedObject private var family = FamilyStore.shared
    @Environment(\.tone) private var tone

    static func label(_ y: Int) -> String { CanChiCalculator.shared.year(lunarYear: Int32(y)).label }

    var body: some View {
        let kin = family.members.filter { Int($0.year) > 0 && Int($0.year) != mine }
        let others = recents.filter { y in y != mine && !kin.contains { Int($0.year) == y } }
        VStack(alignment: .leading, spacing: 6) {
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                AgeChip(text: Self.label(mine), on: mine == shown, me: true) { onPick(mine) }
                ForEach(kin, id: \.id) { m in
                    AgeChip(text: "\(Self.who(m)) · \(Self.label(Int(m.year)))", on: Int(m.year) == shown) { onPick(Int(m.year)) }
                }
                ForEach(others, id: \.self) { y in
                    AgeChip(text: Self.label(y), on: y == shown) { onPick(y) }
                }
                Button(action: onOther) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus").font(.system(size: 13, weight: .bold))
                        Text("Tuổi khác").font(LAType.labelStrong)
                    }
                    .foregroundColor(tone.acc).padding(.horizontal, 12).frame(minHeight: 44)
                    .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            if shown != mine {
                let who = kin.first { Int($0.year) == shown }.map { "\(Self.who($0)), " } ?? ""
                Text("Đang xem tạm cho \(who)tuổi \(Self.label(shown)). Năm sinh của bạn vẫn là \(Self.label(mine)).")
                    .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    static func who(_ m: FamilyMember) -> String { m.name.isEmpty ? Family.shared.relation(code: m.relation).label : m.name }
}

/// Một chip tuổi: đang chọn thì nền giấy, viền xanh; "Tôi" cho tuổi của mình.
struct AgeChip: View {
    let text: String
    let on: Bool
    var me = false
    let action: () -> Void
    @Environment(\.tone) private var tone
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(text).font(on ? LAType.labelStrong : LAType.label).foregroundColor(on ? tone.acc : LAColor.ink2)
                if me { Text("Tôi").font(LAType.meta.bold()).foregroundColor(LAColor.ink3) }
            }
            .padding(.horizontal, 12).frame(minHeight: 44)
            .background(Capsule().fill(on ? LAColor.paper : LAColor.paper2))
            .overlay(Capsule().stroke(on ? LAColor.accLine : LAColor.line, lineWidth: on ? 1.5 : 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

/// Bảng "Xem cho tuổi khác" (OtherAgeSheet Android): chọn năm sinh người cần xem; chỉ xem tạm, năm sinh của bạn không đổi.
struct OtherAgeSheet: View {
    let initial: Int
    let recents: [Int]
    let onPick: (Int) -> Void
    let onOwnYear: () -> Void
    @State private var text = ""
    @ObservedObject private var family = FamilyStore.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.tone) private var tone

    private var year: Int? { Int(text).flatMap { (1900...2100).contains($0) ? $0 : nil } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Xem cho tuổi khác").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text("Chọn năm sinh của người cần xem. Chỉ để xem, năm sinh của bạn không đổi.")
                        .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 8) {
                    step("chevron.left", "Năm trước") { if let y = year { text = String(max(1900, y - 1)) } }
                    VStack(spacing: 2) {
                        TextField("", text: $text)
                            .keyboardType(.numberPad).multilineTextAlignment(.center)
                            .font(LAType.dateField).foregroundColor(LAColor.ink)
                            .onChange(of: text) { v in
                                let f = String(v.filter(\.isNumber).prefix(4))
                                if f != v { text = f }
                            }
                            .accessibilityLabel("Năm sinh âm lịch")
                        if let y = year {
                            let cc = CanChiCalculator.shared.year(lunarYear: Int32(y))
                            Text("\(cc.label) · \(Traditions.shared.napAm(cc: cc).name)").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                        } else {
                            Text("Nhập năm từ 1900 đến 2100").font(LAType.secondaryStrong).foregroundColor(LAColor.ink3)
                        }
                        Text("Chạm vào năm để gõ, hoặc bấm mũi tên").font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    step("chevron.right", "Năm sau") { if let y = year { text = String(min(2100, y + 1)) } }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper2))
                let kin = family.members.filter { $0.year > 0 }
                if !kin.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Gia đình").font(LAType.labelStrong).foregroundColor(LAColor.ink3)
                        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                            ForEach(kin, id: \.id) { m in
                                AgeChip(text: "\(DetailAgeChips.who(m)) · \(DetailAgeChips.label(Int(m.year)))", on: Int(m.year) == year) { text = String(m.year) }
                            }
                        }
                    }
                }
                if !recents.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Vừa xem").font(LAType.labelStrong).foregroundColor(LAColor.ink3)
                        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                            ForEach(recents, id: \.self) { y in
                                AgeChip(text: "\(DetailAgeChips.label(y)) · \(String(y))", on: y == year) { text = String(y) }
                            }
                        }
                    }
                }
                Button {
                    if let y = year { onPick(y); dismiss() }
                } label: {
                    Text(year.map { "Xem cho tuổi \(DetailAgeChips.label($0))" } ?? "Xem")
                        .font(LAType.bodyStrong).foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Capsule().fill(LAColor.accFill))
                }
                .buttonStyle(.plain).opacity(year == nil ? 0.5 : 1).disabled(year == nil)
                Button("Đổi năm sinh của bạn") { dismiss(); onOwnYear() }
                    .font(LAType.secondaryStrong).foregroundColor(tone.acc).buttonStyle(.plain)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 16)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .onAppear { if text.isEmpty { text = String(initial) } }
    }

    private func step(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundColor(tone.acc)
                .frame(width: 48, height: 48)
                .background(Circle().fill(LAColor.paper)).overlay(Circle().stroke(LAColor.line, lineWidth: 1))
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }
}
