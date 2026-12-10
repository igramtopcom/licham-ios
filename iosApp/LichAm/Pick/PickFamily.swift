import SwiftUI
import LichAmCore

/// Thẻ "Lịch cả đám" (FamilyCard Android, CN2): ngày cưới đã chọn, dạm ngõ, ăn hỏi, kê giường cưới, tiệc nhà gái, tuổi bố mẹ hai bên,
/// lịch giờ ngày cưới, lại mặt. Chữ lấy từ WeddingSchedule, WeddingHours (dùng chung với Android và phiếu ngày).
struct PickFamilyCard: View {
    let weddingJd: Int32
    let s: WeddingSchedule.Schedule?
    let parentsCsv: String
    @Binding var dongChi: Bool
    let onWedding: () -> Void
    let onClear: () -> Void
    let onParent: (Int) -> Void
    let onClearParents: () -> Void

    private let ws = WeddingSchedule.shared
    private let wh = WeddingHours.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("LỊCH CẢ ĐÁM").font(LAType.labelStrong).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
                Spacer()
                Button(action: onClear) {
                    Text("Bỏ chọn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.horizontal, 8).frame(minHeight: 44)
                }
                .buttonStyle(.plain).accessibilityLabel("Bỏ chọn ngày cưới")
            }
            Button(action: onWedding) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Ngày cưới").font(LAType.label).foregroundColor(LAColor.ink3)
                    Text(ws.dateText(jd: weddingJd)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    Text(SpecialUi.shared.lunarLine(jd: weddingJd)).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                    if let s, let k = ws.kimLauNote(s: s) { Text(k).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityHint("Xem ngày cưới")
            Button { dongChi.toggle() } label: {
                (Text("Tính tuổi từ \(dongChi ? "Đông Chí" : "Tết") · ").foregroundColor(LAColor.ink2)
                 + Text("Đổi sang \(dongChi ? "Tết" : "Đông Chí")").foregroundColor(LAColor.acc).bold())
                    .font(LAType.secondary).frame(minHeight: 44, alignment: .leading)
            }
            .buttonStyle(.plain)
            if let s { details(s) } else {
                Text("Đang xem ngày…").font(LAType.secondary).foregroundColor(LAColor.ink3).padding(.top, 8)
            }
        }
        .padding(.leading, 18).padding(.trailing, 14).padding(.top, 8).padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
    }

    @ViewBuilder private func details(_ s: WeddingSchedule.Schedule) -> some View {
        head("Dạm ngõ")
        ForEach(Array(s.meet.enumerated()), id: \.offset) { _, e in engageTile(e, ws.meetHead(e: e)) }
        Text(ws.meetNote(s: s)).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4)
        head("Ăn hỏi")
        Text(ws.ENGAGE_SUB).font(LAType.label).foregroundColor(LAColor.ink3)
        ForEach(Array(s.engage.enumerated()), id: \.offset) { _, e in engageTile(e, ws.engageHead(e: e)) }
        if let n = ws.engageNote(s: s) { Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4) }
        if !s.engage.isEmpty { Text(ws.ENGAGE_CUSTOM).font(LAType.label).foregroundColor(LAColor.ink3) }
        head(ws.BED_TITLE)
        if let b = s.bed {
            tile {
                Text(ws.dateText(jd: b.day.jd)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                Text(SpecialUi.shared.lunarLine(jd: b.day.jd)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                Text(ws.bedHead(b: b)).font(LAType.secondaryStrong).foregroundColor(b.day.good ? LAColor.acc : LAColor.ink2)
                Text(b.day.reason).font(LAType.secondary).foregroundColor(LAColor.ink2)
                clockLine(ws.bedHours(b: b))
            }
        }
        Text(ws.bedNote(s: s)).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4)
        if let pt = s.party {
            head(ws.PARTY_TITLE)
            VStack(alignment: .leading, spacing: 1) {
                Text(ws.partyHead(p: pt)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(ws.partyLine(p: pt)).font(LAType.secondary).foregroundColor(LAColor.ink2)
                if let t = ws.partyTaboo(p: pt) { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 2) }
            }
            .padding(.top, 4)
            Text(ws.PARTY_NOTE).font(LAType.label).foregroundColor(LAColor.ink3)
        }
        head("Bố mẹ hai bên (không bắt buộc)")
        Text("Nhập năm sinh để biết ai cần tạm tránh lúc cô dâu vào cửa. Không đổi hồ sơ của bạn.").font(LAType.label).foregroundColor(LAColor.ink3)
        let roles = FamilyUi.shared.roles()
        ForEach(0..<2, id: \.self) { r in
            HStack(spacing: 8) {
                ForEach(0..<2, id: \.self) { k in
                    let i = r * 2 + k
                    parentTile(roles[i], Int(FamilyUi.shared.parentAt(csv: parentsCsv, i: Int32(i)))) { onParent(i) }
                }
            }
            .padding(.top, 4)
        }
        if !parentsCsv.isEmpty {
            Button(action: onClearParents) {
                Text("Xóa tuổi bố mẹ").font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        dayHours(s.hours)
        head("Lại mặt, để tham khảo")
        ForEach(Array(s.returns.enumerated()), id: \.offset) { _, r in
            VStack(alignment: .leading, spacing: 1) {
                Text(ws.returnHead(r: r)).font(LAType.secondaryStrong).foregroundColor(r == s.returnPick ? LAColor.acc : LAColor.ink)
                Text(ws.returnLine(r: r)).font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            .padding(.top, 4)
        }
        Text(ws.returnNote(s: s)).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4)
    }

    /// Lịch giờ ngày cưới (CN4): mỗi mốc một dòng (việc, giờ, căn cứ, việc làm), hướng xuất hành, tuổi nên tạm tránh.
    @ViewBuilder private func dayHours(_ p: WeddingHours.Plan) -> some View {
        head("Lịch giờ ngày cưới")
        Text(wh.CUSTOM).font(LAType.label).foregroundColor(LAColor.ink3)
        if let n = wh.dayNote(p: p) { Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4) }
        let steps = wh.steps(p: p)
        if steps.isEmpty {
            Text(wh.noHours(p: p)).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(steps.enumerated()), id: \.offset) { _, st in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: st.clock == nil ? "safari" : "clock").font(.system(size: 15)).foregroundColor(LAColor.acc).frame(width: 18).padding(.top, 2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(st.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            if let c = st.clock { Text(c).font(LAType.bodyStrong).foregroundColor(LAColor.acc) }
                            Text(st.why).font(LAType.secondary).foregroundColor(LAColor.ink2)
                            if let t = st.todo { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink) }
                        }
                    }
                }
                if let t = wh.avoidText(p: p) {
                    peopleRow("Tuổi nên tạm tránh lúc cô dâu vào cửa", [t])
                }
                let lines = wh.parentLines(p: p)
                if !lines.isEmpty {
                    peopleRow("Bố mẹ hai bên", (wh.parentDayNote(p: p).map { [$0] } ?? []) + lines)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
            .padding(.top, 8)
        }
    }

    private func peopleRow(_ title: String, _ lines: [String]) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "person.2").font(.system(size: 14)).foregroundColor(LAColor.acc).frame(width: 18).padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                ForEach(lines, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink2) }
            }
        }
    }

    private func head(_ t: String) -> some View {
        Text(t).font(LAType.bodyStrong).foregroundColor(LAColor.ink).padding(.top, 12).accessibilityAddTraits(.isHeader)
    }

    private func tile<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 2, content: c)
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
            .padding(.top, 8)
    }

    private func clockLine(_ t: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "clock").font(.system(size: 14)).foregroundColor(LAColor.acc).accessibilityHidden(true)
            Text(t).font(LAType.secondary).foregroundColor(LAColor.ink)
        }
    }

    private func engageTile(_ e: WeddingSchedule.Engage, _ head: String) -> some View {
        tile {
            Text(ws.dateText(jd: e.day.jd)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
            Text(SpecialUi.shared.lunarLine(jd: e.day.jd)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
            Text(head).font(LAType.secondaryStrong).foregroundColor(e.fallback || e.trucNote != nil ? LAColor.ink2 : LAColor.acc)
            Text(ws.engageWhy(e: e)).font(LAType.secondary).foregroundColor(LAColor.ink2)
            clockLine(ws.engageHours(e: e))
        }
    }

    private func parentTile(_ role: String, _ year: Int, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            VStack(alignment: .leading, spacing: 1) {
                Text(role).font(LAType.label).foregroundColor(LAColor.ink3)
                Text(year > 0 ? "\(CanChiCalculator.shared.year(lunarYear: Int32(year)).label) \(year)" : "+ Thêm")
                    .font(LAType.secondaryStrong).foregroundColor(year > 0 ? LAColor.ink : LAColor.acc)
            }
            .padding(.horizontal, 10).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.paper2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel((year > 0 ? "Đổi tuổi " : "Thêm tuổi ") + role.lowercased())
    }
}

/// Thẻ "Lịch ngày động thổ / nhập trạch" (HouseDayCard Android, CN7, bản đầy đủ): ngày đã chọn, giờ, hướng khởi công hoặc các bước
/// vào nhà, người đứng lễ khi năm phạm, tuổi nên tạm tránh. Chữ từ HouseHours (dùng chung với phiếu ngày).
struct PickHouseDayCard: View {
    let purpose: Purpose
    let jd: Int32
    let p: HouseHours.Plan?
    let pinned: String?
    let onDay: () -> Void
    let onClear: () -> Void
    /// Bản đầy đủ: người đứng lễ đang dùng (0 không có), chọn tuổi mượn ngay trong thẻ.
    var leaderNow: Int32 = 0
    var leaderAuto = false
    var onChoose: ((Int32) -> Void)? = nil
    var onOther: () -> Void = {}
    @State private var pickOpen = false

    var body: some View {
        let hh = HouseHours.shared
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(hh.heading(purpose: purpose)).font(LAType.labelStrong).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
                Spacer()
                Button(action: onClear) {
                    Text("Bỏ chọn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.horizontal, 8).frame(minHeight: 44)
                }
                .buttonStyle(.plain).accessibilityLabel("Bỏ chọn ngày")
            }
            Button(action: onDay) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(HouseDayUi.shared.dayLabel(purpose: purpose)).font(LAType.label).foregroundColor(LAColor.ink3)
                    Text(WeddingSchedule.shared.dateText(jd: jd)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    Text(SpecialUi.shared.lunarLine(jd: jd)).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                    if let t = pinned { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).padding(.top, 4) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityHint("Xem ngày này")
            if let p {
                Text(hh.CUSTOM).font(LAType.label).foregroundColor(LAColor.ink3).padding(.top, 8)
                if let n = hh.dayNote(p: p) { Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4) }
                let steps = hh.steps(p: p)
                if steps.isEmpty {
                    Text(hh.noHours(p: p)).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { _, st in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: st.clock != nil ? "clock" : st.title.hasPrefix("Hướng") ? "safari" : "person.2")
                                    .font(.system(size: 15)).foregroundColor(LAColor.acc).frame(width: 18).padding(.top, 2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(st.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                    if let c = st.clock { Text(c).font(LAType.bodyStrong).foregroundColor(LAColor.acc) }
                                    Text(st.why).font(LAType.secondary).foregroundColor(LAColor.ink2)
                                    if let t = st.todo { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink) }
                                }
                            }
                        }
                        if let onChoose, HouseLeaderUi.shared.canPick(p: p) {
                            Button { pickOpen.toggle() } label: {
                                Text(HouseLeaderUi.shared.pickLabel(p: p)).font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            if pickOpen {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(HouseLeaderUi.shared.dayLine(p: p)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                                    FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                                        ForEach(HouseLeaderUi.shared.dayChips(p: p), id: \.year) { c in
                                            LeaderChipView(text: c.label, on: c.year == leaderNow, auto: leaderAuto && c.year == leaderNow) { pickOpen = false; onChoose(c.year) }
                                        }
                                        LeaderChipView(text: "Tuổi khác", on: false) { pickOpen = false; onOther() }
                                    }
                                }
                            }
                        }
                        if let t = hh.avoidText(p: p) {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "person.2").font(.system(size: 14)).foregroundColor(LAColor.acc).frame(width: 18).padding(.top, 2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hh.avoidTitle(p: p)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                    Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2)
                                }
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
                    .padding(.top, 8)
                }
            } else {
                Text("Đang xem giờ…").font(LAType.secondary).foregroundColor(LAColor.ink3).padding(.top, 8)
            }
        }
        .padding(.leading, 18).padding(.trailing, 14).padding(.top, 8).padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
    }
}
