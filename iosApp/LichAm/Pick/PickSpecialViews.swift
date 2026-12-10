import SwiftUI
import LichAmCore

/// Ba chế độ riêng của Xem ngày tốt (PickDaysSpecial Android): Cúng sao giải hạn, Xuất hành đầu năm, Thi cử – Phỏng vấn,
/// cùng dòng "Kiểm tra một ngày" và sổ chọn ngày. Chữ dựng sẵn ở lõi (`SpecialUi`).

private struct SPaper<C: View>: View {
    @ViewBuilder let content: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: 6, content: content)
            .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
    }
}

private struct SKicker: View {
    let text: String
    var body: some View {
        Text(text).font(LAType.labelStrong).kerning(0.3).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
    }
}

private struct SBigChoice: View {
    let text: String
    var on = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(on ? .white : LAColor.acc)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(on ? LAColor.accFill : Color.clear))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? Color.clear : LAColor.accLine, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

/// Dòng ngày bấm được: thứ + ngày dương, ngày âm bằng chữ (nâu đồng).
private struct SDateLine: View {
    let jd: Int32
    let today: Int32
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(SpecialUi.shared.dayTitle(jd: jd, today: today)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(SpecialUi.shared.lunarLine(jd: jd)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                }
                Spacer(minLength: 6)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .padding(.vertical, 6).frame(minHeight: 60).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// "Kiểm tra một ngày": nhiều nhà đã có sẵn ngày (người lớn đề xuất, lịch nhà hàng).
struct PickCheckRow: View {
    var sub: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "calendar").font(.system(size: 20)).foregroundColor(LAColor.acc).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Đã có ngày dự định?").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(sub ?? "Kiểm tra ngày đó có hợp không").font(LAType.label).foregroundColor(LAColor.ink2)
                }
                Spacer(minLength: 6)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.acc)
            }
            .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 56)
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(LAColor.accLine, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Sổ chọn một ngày dương (lịch đồ họa), từ hôm nay trở đi.
struct PickDateSheet: View {
    let title: String
    let today: Int32
    /// Có việc thì lịch tháng chấm xanh / đỏ theo việc đó (theo tuổi [markYear]).
    var purposeCode: String? = nil
    var markYear: Int? = nil
    var action: String = "Xem"
    let onPick: (Int32) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var sel: Int32

    init(title: String, today: Int32, purposeCode: String? = nil, markYear: Int? = nil, action: String = "Xem", onPick: @escaping (Int32) -> Void) {
        self.title = title; self.today = today; self.purposeCode = purposeCode; self.markYear = markYear; self.action = action; self.onPick = onPick
        _sel = State(initialValue: today)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    DayPickBody(sel: $sel, purposeCode: purposeCode, markYear: markYear)
                    Text(SpecialUi.shared.lunarLine(jd: sel)).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).padding(.horizontal, 4)
                    Button { let j = sel; dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onPick(j) } } label: {
                        Text(action).font(LAType.bodyStrong).foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
            }
        }
        .presentationDetents([.large])
    }
}

/// Cúng sao giải hạn: sao năm nay theo tuổi mụ, giới tính; ngày cúng hằng tháng; dâng sao đầu năm.
struct PickStarCard: View {
    let s: SpecialUi.Star
    let onFemale: (Bool) -> Void
    let onAddAge: () -> Void
    let onOpen: (Int32) -> Void
    @State private var refOpen = false

    var body: some View {
        let today = AppZone.todayJd()
        SPaper {
            SKicker(text: s.kicker)
            if s.state == 0 {
                Text(s.intro).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                SBigChoice(text: "Thêm tuổi", action: onAddAge).padding(.vertical, 6)
            } else if s.state == 1 {
                Text(s.intro).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    SBigChoice(text: "Nam") { onFemale(false) }
                    SBigChoice(text: "Nữ") { onFemale(true) }
                }
                .padding(.vertical, 6)
            } else {
                HStack(spacing: 12) {
                    Text(s.title).font(LAType.coverTitle).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                    Text(s.nature).font(LAType.secondaryStrong)
                        .foregroundColor(s.tone == 0 ? LAColor.acc : s.tone == 1 ? LAColor.ink2 : LAColor.lunar)
                        .padding(.horizontal, 10).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 12).fill(s.tone == 0 ? LAColor.accContainer : LAColor.gold.opacity(0.14)))
                }
                Text(s.who).font(LAType.secondary).foregroundColor(LAColor.ink2)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: "clock").foregroundColor(LAColor.acc).accessibilityHidden(true)
                    Text(s.monthlyLine).font(LAType.secondary).foregroundColor(LAColor.ink)
                }
                Text("Ngày cúng sắp tới").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.top, 6)
                ForEach(s.monthly.map { $0.int32Value }, id: \.self) { jd in SDateLine(jd: jd, today: today) { onOpen(jd) } }
                if let e = s.monthlyEmpty { Text(e).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                if let g = s.gieng?.int32Value {
                    Text(s.giengTitle).font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.top, 6)
                    Text(s.giengText).font(LAType.secondary).foregroundColor(LAColor.ink2)
                    SDateLine(jd: g, today: today) { onOpen(g) }
                    if let n = s.giengNote { Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                }
                if let r = s.ref {
                    Button { withAnimation(.easeInOut(duration: 0.2)) { refOpen.toggle() } } label: {
                        HStack {
                            Text("Tham khảo khi cúng (tùy vùng miền)").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                            Spacer()
                            Image(systemName: refOpen ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.acc)
                        }
                        .frame(minHeight: 48).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if refOpen { Text(r).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                }
                Button { onFemale(s.switchLabel.hasSuffix("nữ")) } label: {
                    HStack(spacing: 3) {
                        Text(s.switchLabel).font(LAType.secondaryStrong)
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(LAColor.acc).frame(minHeight: 48)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Xuất hành đầu năm: mùng 1–3 Tết, kết luận theo tuổi, giờ xuất hành, hướng Hỷ Thần / Tài Thần.
struct PickTetCard: View {
    let t: SpecialUi.TetBlock
    let onOpen: (Int32) -> Void
    var body: some View {
        SPaper {
            SKicker(text: t.kicker)
            Text(t.intro).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if let a = t.sameAvoid { Text(a).font(LAType.secondaryStrong).foregroundColor(LAColor.ink2) }
            ForEach(t.days, id: \.jd) { d in
                Button { onOpen(d.jd) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(d.label).font(LAType.bodyStrong).foregroundColor(LAColor.lunar)
                                Text(d.title).font(LAType.secondary).foregroundColor(LAColor.ink2)
                            }
                            Spacer(minLength: 6)
                            PickVerdict(verdict: d.verdict, grade: d.grade, usable: d.usable, big: false)
                        }
                        if let w = d.why { Text(w).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                        ForEach(Array(d.hours.enumerated()), id: \.offset) { i, h in
                            let strong = d.hoursStrong[i].boolValue
                            Text(h).font(strong ? LAType.secondaryStrong : LAType.secondary).foregroundColor(strong ? LAColor.ink : LAColor.ink2)
                        }
                        if let g = d.good { Text(g).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                        if let a = d.avoid { Text(a).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                    }
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 8).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Xem \(d.label)")
            }
        }
    }
}

/// Thi cử – phỏng vấn: ngày do nơi khác định; so tới 3 ngày, mỗi ngày kết luận, giờ đi, hướng, ngày đi lễ cầu thi.
struct PickExamCard: View {
    let checks: [SpecialUi.Exam]
    let onAdd: () -> Void
    let onRemove: (Int32) -> Void
    let onOpen: (Int32) -> Void

    var body: some View {
        let today = AppZone.todayJd()
        SPaper {
            SKicker(text: checks.count > 1 ? "SO CÁC NGÀY THI, PHỎNG VẤN" : "NGÀY THI, PHỎNG VẤN CỦA BẠN")
            if checks.isEmpty {
                Text("Ngày thi thường đã định sẵn. Chọn ngày để xem ngày đó thế nào, giờ nào nên đi, hướng nào thuận.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                SBigChoice(text: "Chọn ngày thi, phỏng vấn", on: true, action: onAdd).padding(.vertical, 6)
            } else {
                ForEach(checks, id: \.jd) { c in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 10) {
                            Button { onOpen(c.jd) } label: {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(c.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                    Text(c.lunar).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            PickVerdict(verdict: c.verdict, grade: c.grade, usable: c.usable, big: false)
                            Button { onRemove(c.jd) } label: {
                                Image(systemName: "xmark").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.ink3).frame(width: 44, height: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Bỏ ngày \(c.title)")
                        }
                        if let w = c.why { Text(w).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                        Text(c.hours).font(LAType.secondary).foregroundColor(LAColor.ink)
                        Text(c.good).font(LAType.secondary).foregroundColor(LAColor.ink2)
                        if let a = c.avoid { Text(a).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                        if let p = c.prayJd?.int32Value {
                            Text("Đi lễ cầu thi trước đó").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.top, 4)
                            SDateLine(jd: p, today: today) { onOpen(p) }
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 6)
                }
                if checks.count < 3 {
                    Button(action: onAdd) {
                        Text("+ So thêm ngày khác").font(LAType.bodyStrong).foregroundColor(LAColor.acc).frame(minHeight: 48)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// Thẻ "Chọn năm cưới" (YearsCard Android): hỏi cách tính tuổi (Tết hay Đông Chí), ba năm âm tới với kết luận, lý do, lời khuyên,
/// kế hoạch hai bước khi năm Kim Lâu.
struct PickYearsCard: View {
    let b: PickPages.YearsBlock
    let engagement: Bool
    @Binding var dongChi: Bool
    /// Bản đầy đủ của Cưới hỏi: xem ngay ngày tốt của năm đó (mốc xa nhất, chỉ năm đó).
    var onYear: ((Int32) -> Void)? = nil

    var body: some View {
        SPaper {
            SKicker(text: "CHỌN NĂM CƯỚI")
            if engagement { Text("Lễ ăn hỏi không xét Kim Lâu; thẻ này giúp chọn năm cưới.").font(LAType.label).foregroundColor(LAColor.ink3) }
            Text(b.ask).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                ageChip("Từ Tết", !dongChi) { dongChi = false }
                ageChip("Từ Đông Chí", dongChi) { dongChi = true }
            }
            Text(b.hint).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            ForEach(b.years, id: \.lunarYear) { y in
                VStack(alignment: .leading, spacing: 3) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { Text(y.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink); verdict(y) }
                        VStack(alignment: .leading, spacing: 4) { Text(y.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink); verdict(y) }
                    }
                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                    Text(y.span).font(LAType.label).foregroundColor(LAColor.ink3)
                    ForEach(y.reasons, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                    Text(y.advice).font(LAType.secondary).foregroundColor(LAColor.ink)
                    if !y.twoStep.isEmpty {
                        Text(b.twoStepTitle).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                        ForEach(Array(y.twoStep.enumerated()), id: \.offset) { i, t in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("\(i + 1).").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                                Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2)
                            }
                        }
                    }
                    ForEach(y.notes, id: \.self) { Text($0).font(LAType.label).foregroundColor(LAColor.ink3) }
                    if let onYear, y.goodDays > 0 {
                        Button { onYear(y.lunarYear) } label: {
                            HStack(spacing: 3) {
                                Text("Xem ngày tốt năm \(y.name)").font(LAType.secondaryStrong)
                                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                            }
                            .foregroundColor(LAColor.acc).frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                .padding(.top, 10)
            }
            Text(b.foot).font(LAType.label).foregroundColor(LAColor.ink3).padding(.top, 8).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 4)
    }

    @ViewBuilder private func verdict(_ y: PickPages.YearView) -> some View {
        switch y.verdict {
        case 0:
            Text(y.label).font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                .padding(.horizontal, 12).padding(.vertical, 2).background(RoundedRectangle(cornerRadius: 12).fill(LAColor.accContainer))
        case 1:
            Text(y.label).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                .padding(.horizontal, 10).padding(.vertical, 3).overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.accLine, lineWidth: 1.5))
        default:
            Text(y.label).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                .padding(.horizontal, 10).padding(.vertical, 3).overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.ink3, lineWidth: 1.5))
        }
    }

    private func ageChip(_ t: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if on { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)) }
                Text(t).font(LAType.secondaryStrong)
            }
            .foregroundColor(on ? LAColor.acc : LAColor.ink2)
            .padding(.horizontal, 14).frame(minHeight: 44)
            .background(Capsule().fill(on ? LAColor.accContainer : Color.clear))
            .overlay(Capsule().stroke(on ? LAColor.accLine : LAColor.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Thẻ "Chọn năm làm nhà / nhập trạch" (HouseYearsCard Android): ba năm âm tới, Kim Lâu, Hoang Ốc, Tam Tai; năm phạm thì cách mượn tuổi.
struct PickHouseYearsCard: View {
    let b: PickPages.HouseBlock
    /// Bản đầy đủ: tuổi mượn của từng năm (song song với b.years), người đứng lễ đang dùng, các bước theo người đó.
    var chips: [[HouseLeaderUi.Chip]] = []
    var leader: Int32 = 0
    var leaderAuto = false
    var chosenNote: String? = nil
    var steps: [String]? = nil
    var otherLabel: String? = nil
    var onChoose: (Int32) -> Void = { _ in }
    var onOther: () -> Void = {}

    var body: some View {
        SPaper {
            SKicker(text: b.heading)
            if let n = chosenNote { Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            ForEach(Array(b.years.enumerated()), id: \.offset) { yi, y in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(y.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                        yearVerdict(y)
                    }
                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                    Text(y.span).font(LAType.label).foregroundColor(LAColor.ink3)
                    ForEach(y.reasons, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                    Text(y.advice).font(LAType.secondary).foregroundColor(LAColor.ink)
                    ForEach(y.notes, id: \.self) { Text($0).font(LAType.label).foregroundColor(LAColor.ink3) }
                    ForEach(Array(y.twoStep.enumerated()), id: \.offset) { i, t in
                        Text(t).font(i == 0 ? LAType.secondaryStrong : LAType.secondary).foregroundColor(LAColor.ink).padding(.top, i == 0 ? 6 : 0)
                    }
                    if yi < chips.count, !chips[yi].isEmpty {
                        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                            ForEach(chips[yi], id: \.year) { c in LeaderChipView(text: c.label, on: c.year == leader, auto: leaderAuto && c.year == leader) { onChoose(c.year) } }
                        }
                        .padding(.top, 4)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                .padding(.top, 10)
            }
            if let t = b.stepsTitle {
                Text(t).font(LAType.bodyStrong).foregroundColor(LAColor.ink).padding(.top, 12).accessibilityAddTraits(.isHeader)
                ForEach(steps ?? b.steps, id: \.self) { s in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Circle().fill(LAColor.acc).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                        Text(s).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if b.stepsTitle != nil, let o = otherLabel {
                Button(action: onOther) {
                    HStack(spacing: 3) {
                        Text(o).font(LAType.secondaryStrong)
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(LAColor.acc).frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            Text(b.foot).font(LAType.label).foregroundColor(LAColor.ink3).padding(.top, 8).fixedSize(horizontal: false, vertical: true)
            Text(b.huong).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 4)
    }

    @ViewBuilder private func yearVerdict(_ y: PickPages.YearView) -> some View {
        switch y.verdict {
        case 0:
            Text(y.label).font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                .padding(.horizontal, 12).padding(.vertical, 2).background(RoundedRectangle(cornerRadius: 12).fill(LAColor.accContainer))
        case 1:
            Text(y.label).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                .padding(.horizontal, 10).padding(.vertical, 3).overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.accLine, lineWidth: 1.5))
        default:
            Text(y.label).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                .padding(.horizontal, 10).padding(.vertical, 3).overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.ink3, lineWidth: 1.5))
        }
    }
}

/// Ô chọn một tuổi mượn: đang chọn thì nền xanh nhạt, có dấu tích.
struct LeaderChipView: View {
    let text: String
    let on: Bool
    var auto = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if on { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(LAColor.acc) }
                Text(HouseLeaderUi.shared.chipText(label: text, on: on, auto: auto)).font(LAType.secondaryStrong).foregroundColor(on ? LAColor.acc : LAColor.ink2)
            }
            .padding(.horizontal, 14).frame(minHeight: 44)
            .background(Capsule().fill(on ? LAColor.accContainer : Color.clear))
            .overlay(Capsule().strokeBorder(on ? LAColor.accLine : LAColor.control, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
