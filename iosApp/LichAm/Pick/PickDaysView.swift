import SwiftUI
import LichAmCore

/// Xem ngày tốt cho một việc (PickDaysScreen Android, bố cục v4 dễ xem): tuổi đang xét, ô ngày đẹp nhất, hàng mốc xem, các nhóm
/// ngày (năm âm hoặc tháng), ngày nên tránh. Bộ tính và chữ ở lõi (`PickPages`), cùng nội dung với Android.
struct PickDaysView: View {
    let purpose: Purpose
    /// Xem cho tuổi người thân (từ màn Người thân); nil là tuổi chủ máy.
    var forYear: Int? = nil
    @ObservedObject private var profile = ProfileStore.shared
    @State private var plan: PickPlan?
    @State private var planKey = ""
    @State private var range = ""
    @State private var avoid7 = true
    @State private var weekendOnly = false
    @State private var noAge = false
    /// Mở từ "Tô ngày tốt" của lịch tháng: tháng và các ngày đã tô.
    @State private var fromMonth: PickFromMonth.Request?
    @State private var asking: AgeAsk?
    @State private var openJd: Int32?
    @State private var showDetail = false
    @State private var expanded: Set<String> = []
    @State private var avoidOpen = false
    @State private var offer: PaywallOffer?
    @State private var ask: UnlockAsk?
    @State private var creditAsk: CreditAsk?
    @ObservedObject private var premium = Premium.shared
    /// Kiểm tra một ngày tự chọn; ngày thi đã định (Thi cử, tối đa 3, lưu trên máy); giới tính xem sao hạn.
    @State private var checking = false
    @State private var infoOpen = false
    @State private var monthOpen = false
    @State private var pickingExam = false
    @AppStorage("pick.examDates") private var examDates = ""
    @State private var starFemale: Bool?
    @State private var sheetDay: PickSheetDay?
    @State private var kimLau: PickWarn.KimLau?
    @State private var comparing = false
    @AppStorage("weddingJd") private var weddingJdRaw = 0
    @AppStorage("weddingParents") private var parentsCsv = ""
    @State private var schedule: WeddingSchedule.Schedule?
    @State private var scrollFamily = false
    /// Chỉ xem ngày của một năm âm (từ "Xem ngày tốt năm …" ở thẻ Chọn năm cưới).
    @State private var only: Int32?
    @State private var jump: String?
    @AppStorage("houseJd_DONG_THO") private var houseDongTho = 0
    @AppStorage("houseJd_NHAP_TRACH") private var houseNhapTrach = 0
    @AppStorage("houseJd_MUA_NHA_DAT") private var houseMuaNha = 0
    @AppStorage("houseJd_YEM_TRAN") private var houseYemTran = 0
    @State private var housePlan: HouseHours.Plan?
    /// Cách tính tuổi khi xét Kim Lâu: từ Đông Chí hay từ Tết (mặc định). Cùng khóa với Android.
    @AppStorage("ageFromDongChi") private var dongChi = false
    @State private var years: PickPages.YearsBlock?
    @State private var houseYears: PickPages.HouseBlock?
    /// Mượn tuổi đứng lễ khi làm nhà (bản đầy đủ): "năm gia chủ:người đứng lễ"; 0 chưa chọn (app gợi ý), -1 không mượn.
    @AppStorage("pick.houseLeader") private var houseLeaderRaw = ""
    @State private var effLeader: Int32 = 0
    @State private var leaderNone = false
    @State private var leaderCanAuto = false
    @State private var yearChips: [[HouseLeaderUi.Chip]] = []
    @State private var leaderSteps: [String] = []
    /// Kê giường: tuổi người nằm cùng (vợ, chồng); 0 là ngủ một mình.
    @AppStorage("pick.bedPartner") private var bedPartner = 0
    @State private var choreHow = false
    /// Sang cát: tuổi người mất (chấm ngày) và người đứng lễ (chỉ tránh ngày xung), riêng với năm sinh của bạn.
    @AppStorage("pick.deceased") private var deceased = 0
    @AppStorage("pick.leader") private var ritualLeader = 0

    private var today: Int32 { AppZone.todayJd() }
    private var wedding: Bool { purpose.code == "CUOI_HOI" || purpose.code == "DINH_HON" }
    /// Phần đầy đủ của việc này: Plus, đã mua lẻ hoặc đã mở bằng lượt miễn phí (Items.pick Android: việc cưới, việc làm nhà chung một khóa).
    private var full: Bool { profile.full || premium.open(PItem.pick(purpose.code)) }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ageStrip
                if ChoreText.shared.isChore(p: purpose) { choreCard.id("chore") }
                if familyOn, let w = weddingJd {
                    PickFamilyCard(weddingJd: w, s: schedule, parentsCsv: parentsCsv, dongChi: $dongChi,
                                   onWedding: { open(w) }, onClear: { weddingJdRaw = 0 },
                                   onParent: { i in
                                       let y = Int(FamilyUi.shared.parentAt(csv: parentsCsv, i: Int32(i)))
                                       asking = AgeAsk(who: "parent\(i)", title: "Tuổi " + FamilyUi.shared.roles()[i].lowercased(), current: y > 0 ? y : nil)
                                   },
                                   onClearParents: { parentsCsv = "" })
                        .id("family")
                }
                if let h = houseJd {
                    PickHouseDayCard(purpose: purpose, jd: h, p: housePlan,
                                     pinned: plan.flatMap { planKey == key ? HouseDayUi.shared.pinned(p: $0, jd: h, avoid7: avoid7) : nil },
                                     onDay: { open(h) }, onClear: { houseRaw = 0 },
                                     leaderNow: borrowOn ? effLeader : 0, leaderAuto: leaderAuto,
                                     onChoose: borrowOn ? { chooseLeader($0) } : nil,
                                     onOther: { asking = AgeAsk(who: "houseLeader", title: "Tuổi người đứng lễ", current: effLeader > 0 ? Int(effLeader) : nil) })
                        .id("house")
                }
                if let h = houseYears, !noAge, houseJd == nil {
                    PickHouseYearsCard(b: h, chips: borrowOn ? yearChips : [], leader: borrowOn ? effLeader : 0, leaderAuto: leaderAuto,
                                       chosenNote: borrowOn && effLeader > 0 && !leaderAuto ? HouseLeaderUi.shared.chosenNote(leader: effLeader) : nil,
                                       steps: borrowOn && !leaderSteps.isEmpty ? leaderSteps : nil,
                                       otherLabel: borrowOn ? HouseLeaderUi.shared.otherLabel(effective: effLeader) : nil,
                                       onChoose: { chooseLeader($0) },
                                       onOther: { asking = AgeAsk(who: "houseLeader", title: "Tuổi người đứng lễ", current: effLeader > 0 ? Int(effLeader) : nil) })
                        .id("houseyears")
                }
                if yearsOn {
                    if years != nil {
                        NavigationLink {
                            ThayView(screen: PickThay.shared.screen(purpose: purpose),
                                     suggestions: ["Nên cưới năm nay hay năm sau?"] + Array(PickThay.shared.ASK.prefix(2)),
                                     extra: { [purpose, persons, range, today, avoid7, weekendOnly] in
                                         PickThay.shared.pickThayContext(purpose: purpose, persons: persons, plan: nil, range: range, today: today,
                                                                         avoid7: avoid7, weekendOnly: weekendOnly)
                                     })
                        } label: {
                            HStack(spacing: 12) {
                                ThayAvatar(size: 40)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Hỏi Thầy về năm cưới").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                    Text("Thầy đã thấy hai tuổi và các năm dưới đây").font(LAType.label).foregroundColor(LAColor.ink2)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink3)
                            }
                            .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 56)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.accContainer))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Hỏi Thầy Lão Đại")
                    }
                    if let y = years {
                        PickYearsCard(b: y, engagement: purpose.code == "DINH_HON", dongChi: $dongChi,
                                      onYear: purpose.code == "CUOI_HOI" && full ? { ly in
                                          only = ly
                                          if let last = PickPages.shared.spans(purpose: purpose).last { range = last.code }
                                          jump = "list"
                                      } : nil)
                        .id("years")
                    }
                }
                if let p = plan, planKey == key {
                    let page = PickPages.shared.page(p: p, persons: persons, today: today, range: range, avoid7: avoid7, weekendOnly: weekendOnly, full0: full)
                    content(page, p)
                } else {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Đang xem ngày…").font(LAType.secondary).foregroundColor(LAColor.ink3)
                    }
                    .padding(.horizontal, 4).padding(.top, 12)
                }
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 28)
        }
        .onChange(of: planKey) { _ in
            // CI: qa_pick_sheet (jd) mở bảng một ngày.
            let qj = UserDefaults.standard.integer(forKey: "qa_pick_sheet")
            if UserDefaults.standard.bool(forKey: "qa_pick_compare"), !comparing { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { comparing = true } }
            if qj > 0, sheetDay == nil { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { sheetDay = PickSheetDay(jd: Int32(qj)) } }
            // CI chụp màn: qa_pick_scroll cuộn tới một phần (list: danh sách ngày, spans: hàng mốc).
            if let t = UserDefaults.standard.string(forKey: "qa_pick_scroll"), !t.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo(t, anchor: .top) }
            }
        }
        .onChange(of: jump) { t in
            guard let t else { return }
            jump = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { withAnimation { proxy.scrollTo(t, anchor: .top) } }
        }
        .onChange(of: purpose.code) { _ in only = nil }
        .onChange(of: scrollFamily) { on in
            guard on else { return }
            scrollFamily = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { withAnimation { proxy.scrollTo(houseOn ? "house" : "family", anchor: .top) } }
        }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationTitle(PurposeCatalog.shared.screenTitle(p: purpose))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { infoOpen = true } label: { Image(systemName: "info.circle") }.accessibilityLabel("Cách tính")
            }
        }
        .sheet(isPresented: $infoOpen) { PickInfoSheet(purpose: purpose, hasAge: !planPersons.isEmpty) }
        .sheet(isPresented: $monthOpen) {
            if let pl = plan {
                PickMonthSheet(plan: pl, range: range, weekendOnly: weekendOnly, avoid7: $avoid7) { r in
                    range = r; expanded = []; avoidOpen = false; monthOpen = false
                }
            }
        }
        // Thầy nổi: biết việc đang chọn, tuổi đang xét và các ngày tốt trên màn.
        .thayFloat(PickThay.shared.screen(purpose: purpose), suggestions: PickThay.shared.ASK, extra: {
            PickThay.shared.pickThayContext(purpose: purpose, persons: persons, plan: planKey == key ? plan : nil, range: range, today: today,
                                            avoid7: avoid7, weekendOnly: weekendOnly)
        })
        .navigationBarTitleDisplayMode(.inline)
        .task(id: key) { await load() }
        .task(id: "\(key)|\(avoid7)|\(yearsOn)") { await loadYears() }
        .task(id: "\(key)|\(avoid7)|\(weddingJdRaw)|\(parentsCsv)|\(familyOn)") { await loadSchedule() }
        .task(id: "\(key)|\(houseRaw)|\(houseOn)") { await loadHouse() }
        .task(id: "\(purpose.code)|\(persons.map { "\($0.year)" })|\(houseLeaderRaw)|\(full)|\(noAge)|\(avoid7)|\(today)") { await loadLeader() }
        .onAppear {
            if range.isEmpty {
                range = PickPages.shared.defaultSpan(purpose: purpose, full: full)
                avoid7 = PickPages.shared.avoid7Default(purpose: purpose)
                if let r = PickFromMonth.take(purpose.code) {
                    fromMonth = r
                    range = MonthHighlight.shared.fromMonthRange(code: r.code, year: r.year, month: r.month, today: today, full0: full)
                }
                if let r = UserDefaults.standard.string(forKey: "qa_span"), !r.isEmpty { range = r }
            }
        }
        .sheet(item: $asking) { a in
            YearPickerSheet(title: a.title, note: a.note, year: a.current ?? 1990) { y in set(a, y) }
        }
        .unlockAlerts($ask, offer: $offer)
        // Đang có Plus và xem mốc xa (phần đầy đủ): giữ việc này, hết Plus vẫn xem được (SPEC-033 §3).
        .keepPlus(PItem.pick(purpose.code), premium.plusAlive && purpose.code != "SANG_CAT" && Picks.shared.paidRange(code: range))
        .alert("Dùng lượt chọn ngày đã mua?", isPresented: Binding(get: { creditAsk != nil }, set: { if !$0 { creditAsk = nil } }), presenting: creditAsk) { c in
            Button("Để sau", role: .cancel) {}
            Button("Dùng lượt") { if premium.useCredit(StoreID.pick, c.item) { c.then() } }
        } message: { c in
            Text("Mở \(c.what) bằng một lượt đã mua, dùng mãi cho mọi tuổi trong nhà. Bạn còn \(premium.credit(StoreID.pick)) lượt.")
        }
        .sheet(isPresented: Binding(get: { kimLau != nil }, set: { if !$0 { kimLau = nil } })) {
            if let k = kimLau { KimLauSheet(k: k) }
        }
        .sheet(item: $sheetDay) { d in
            PickDaySheet(purpose: purpose, persons: persons, female: profile.female, jd: d.jd, onFull: openFull,
                         onPlan: familyOn ? { j in weddingJdRaw = Int(j); scrollFamily = true } : houseOn ? { j in houseRaw = Int(j); scrollFamily = true } : nil,
                         plannedJd: familyOn ? weddingJd : houseOn ? houseJd : nil,
                         planLabel: houseOn ? HouseDayUi.shared.planLabel(purpose: purpose) : "Chọn làm ngày cưới, xem ngày ăn hỏi",
                         plannedText: houseOn ? HouseDayUi.shared.plannedText(purpose: purpose) : "Đây là ngày cưới đã chọn. Lịch cả đám ở đầu màn.")
        }
        .sheet(isPresented: $comparing) {
            PickCompareSheet(purpose: purpose, persons: persons, female: profile.female, onFull: { j in DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { openFull(j) } })
        }
        .sheet(isPresented: $checking) {
            PickDateSheet(title: "Kiểm tra một ngày", today: today, purposeCode: purpose.code, markYear: persons.first.map { Int($0.year) }, action: "Kiểm tra ngày này") { jd in open(jd) }
        }
        .sheet(isPresented: $pickingExam) {
            PickDateSheet(title: "Ngày thi, phỏng vấn", today: today) { jd in
                var l = examList.filter { $0 != jd }; l.append(jd)
                examDates = l.suffix(3).map(String.init).joined(separator: ",")
            }
        }
        .navigationDestination(isPresented: $showDetail) {
            if let jd = openJd { DayDetailView(jd: jd, todayJd: today) }
        }
    }

    // MARK: - Tuổi

    private var persons: [Person] {
        if noAge { return [] }
        if wedding {
            var out: [Person] = []
            if let g = profile.groom { out.append(Person(role: "Chú rể", year: Int32(g))) }
            if let b = profile.bride { out.append(Person(role: "Cô dâu", year: Int32(b))) }
            return out
        }
        if purpose.code == "SANG_CAT" {
            var out: [Person] = []
            if deceased > 0 { out.append(Person(role: "Người mất", year: Int32(deceased))) }
            if ritualLeader > 0 { out.append(Person(role: "Người đứng lễ", year: Int32(ritualLeader))) }
            return out
        }
        guard let y = forYear ?? profile.birthYear else { return [] }
        if purpose.code == "KE_GIUONG" && bedPartner > 0 {
            let f = profile.female
            let (a, b) = f == true ? ("Vợ", "Chồng") : f == false ? ("Chồng", "Vợ") : ("Người nằm", "Người nằm cùng")
            return [Person(role: a, year: Int32(y)), Person(role: b, year: Int32(bedPartner))]
        }
        let role: String
        switch purpose.code {
        case "SANG_CAT": role = "Người mất"
        case "DAT_BEP": role = "Người nấu"
        case "MUA_NHA_DAT", "DONG_THO", "NHAP_TRACH", "YEM_TRAN": role = "Gia chủ"
        default: role = ""
        }
        return [Person(role: role, year: Int32(y))]
    }

    private var yearsOn: Bool { wedding && !noAge && profile.groom != nil && profile.bride != nil && !(familyOn && weddingJd != nil) }

    /// Lịch cả đám (CN2, bản đầy đủ): cưới hỏi đủ tuổi hai người.
    private var familyOn: Bool { purpose.code == "CUOI_HOI" && full && !noAge && persons.count == 2 }
    private var weddingJd: Int32? { weddingJdRaw > Int(today) ? Int32(weddingJdRaw) : nil }

    /// Lịch ngày động thổ / nhập trạch (CN7, bản đầy đủ): ngày làm nhà đã chọn theo từng việc.
    private var houseOn: Bool { HouseDayUi.shared.on(purpose: purpose) && full }
    private var houseRaw: Int {
        get {
            switch purpose.code {
            case "DONG_THO": return houseDongTho
            case "NHAP_TRACH": return houseNhapTrach
            case "MUA_NHA_DAT": return houseMuaNha
            case "YEM_TRAN": return houseYemTran
            default: return 0
            }
        }
        nonmutating set {
            switch purpose.code {
            case "DONG_THO": houseDongTho = newValue
            case "NHAP_TRACH": houseNhapTrach = newValue
            case "MUA_NHA_DAT": houseMuaNha = newValue
            case "YEM_TRAN": houseYemTran = newValue
            default: break
            }
        }
    }
    private var houseJd: Int32? { houseOn && houseRaw > Int(today) ? Int32(houseRaw) : nil }

    private var borrowOn: Bool { !noAge && HouseLeaderUi.shared.borrowOn(purpose: purpose, full: full, owner: persons) }
    private var houseLeader: Int {
        let f = houseLeaderRaw.split(separator: ":")
        guard f.count == 2, let o = persons.first?.year, Int32(f[0]) == o else { return 0 }
        return Int(f[1]) ?? 0
    }
    private func setHouseLeader(_ v: Int) {
        guard let o = persons.first?.year else { return }
        houseLeaderRaw = "\(o):\(v)"
    }
    private var leaderAuto: Bool { houseLeader == 0 && effLeader > 0 }
    /// Người chấm cho kế hoạch ngày: người đứng lễ (nếu có) rồi gia chủ.
    private var planPersons: [Person] { HouseLeaderUi.shared.planPersons(owner: persons, effective: effLeader) }

    private func loadLeader() async {
        guard borrowOn else { effLeader = 0; leaderNone = false; leaderCanAuto = false; yearChips = []; leaderSteps = []; return }
        let pu = purpose, ow = persons, t = today, l = Int32(houseLeader), a7 = avoid7, fu = full
        let fem: KotlinBoolean? = profile.female.map { KotlinBoolean(bool: $0) }
        let r = await Task.detached(priority: .userInitiated) { () -> (Int32, Bool, Bool, [[HouseLeaderUi.Chip]], [String]) in
            let U = HouseLeaderUi.shared
            let e = U.effective(purpose: pu, full: fu, owner: ow, leader: l, today: t, female: fem)
            return (e, U.autoNone(purpose: pu, full: fu, owner: ow, leader: l, today: t, female: fem), U.canAuto(owner: ow, today: t, female: fem),
                    U.yearChips(purpose: pu, owner: ow, today: t, female: fem, avoid7: a7), U.steps(purpose: pu, owner: ow, today: t, female: fem, avoid7: a7, effective: e))
        }.value
        effLeader = r.0; leaderNone = r.1; leaderCanAuto = r.2; yearChips = r.3; leaderSteps = r.4
    }

    /// Chọn từ ô tuổi mượn: bấm lại người đã chọn thì về người app gợi ý; người app gợi ý bấm vào thì thành người nhà chọn.
    private func chooseLeader(_ y: Int32) {
        if Int(y) == houseLeader && !leaderAuto { setHouseLeader(0) } else { setHouseLeader(Int(y)) }
    }

    @ViewBuilder private var leaderStrip: some View {
        let U = HouseLeaderUi.shared
        if effLeader > 0 {
            HStack(spacing: 10) {
                Image(systemName: "person.2").font(.system(size: 18)).foregroundColor(LAColor.acc).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(U.stripTitle(auto: leaderAuto)).font(LAType.label).foregroundColor(LAColor.ink3)
                    Text("\(CanChiCalculator.shared.year(lunarYear: effLeader).label) · \(String(effLeader))").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                }
                Spacer(minLength: 8)
                Button("Đổi") { asking = AgeAsk(who: "houseLeader", title: "Tuổi người đứng lễ", current: Int(effLeader)) }
                    .font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minWidth: 44, minHeight: 44)
                Button("Không mượn") { setHouseLeader(-1) }.font(LAType.label).foregroundColor(LAColor.ink3).frame(minHeight: 44)
            }
            if leaderAuto {
                Text(U.autoNote(owner: persons, today: today, female: profile.female.map { KotlinBoolean(bool: $0) }, effective: effLeader))
                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
        } else if houseLeader == -1 {
            if leaderCanAuto { smallLink("Chấm theo tuổi mượn gợi ý") { setHouseLeader(0) } }
        } else if leaderNone {
            Text(U.NONE_NOTE).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func loadHouse() async {
        guard let h = houseJd else { housePlan = nil; return }
        let pu = purpose, ps = planPersons
        let fem: KotlinBoolean? = profile.female.map { KotlinBoolean(bool: $0) }
        housePlan = nil
        housePlan = await Task.detached(priority: .userInitiated) { HouseDayUi.shared.plan(purpose: pu, jd: h, persons: ps, female: fem) }.value
    }

    private func loadSchedule() async {
        guard familyOn, let w = weddingJd else { schedule = nil; return }
        let ps = persons, t = today, a7 = avoid7, csv = parentsCsv, dc = dongChi
        schedule = nil
        schedule = await Task.detached(priority: .userInitiated) {
            FamilyUi.shared.schedule(weddingJd: w, persons: ps, today: t, avoid7: a7, parentsCsv: csv, dongChi: dc)
        }.value
    }

    private var key: String {
        "\(dongChi)|\(bedPartner)|\(deceased)|\(ritualLeader)|\(effLeader)|\(purpose.code)|\(persons.map { "\($0.role)\($0.year)" }.joined(separator: ","))|\(profile.female.map { $0 ? "f" : "m" } ?? "-")|\(today)"
    }

    private func load() async {
        let k = key, ps = planPersons, t = today, pu = purpose, dc = dongChi
        let fem: KotlinBoolean? = profile.female.map { KotlinBoolean(bool: $0) }
        let p = await Task.detached(priority: .userInitiated) {
            PickPages.shared.planDc(purpose: pu, persons: ps, today: t, female: fem, dongChi: dc)
        }.value
        if k == key { plan = p; planKey = k }
    }

    /// Thẻ năm cưới: tính riêng (đổi tháng 7 âm, cách tính tuổi thì tính lại).
    private func loadYears() async {
        let ps0 = persons, t0 = today, pu = purpose, a70 = avoid7, fu0 = full
        let fem: KotlinBoolean? = profile.female.map { KotlinBoolean(bool: $0) }
        if !noAge && PickPages.shared.houseYearsOn(purpose: pu, persons: ps0, today: t0) {
            houseYears = await Task.detached(priority: .userInitiated) {
                PickPages.shared.houseYears(purpose: pu, persons: ps0, today: t0, female: fem, avoid7: a70, full: fu0)
            }.value
        } else {
            houseYears = nil
        }
        guard yearsOn else { years = nil; return }
        let ps = persons, t = today, dc = dongChi, a7 = avoid7, fu = full
        years = await Task.detached(priority: .userInitiated) {
            PickPages.shared.weddingYears(persons: ps, today: t, avoid7: a7, dongChi: dc, showDay: fu)
        }.value
    }

    @ViewBuilder private var ageStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            if noAge {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "person.crop.circle.badge.questionmark").font(.system(size: 20)).foregroundColor(LAColor.ink3)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Đang xem ngày tốt chung, không theo tuổi").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        Text("Thêm tuổi để app bỏ ngày, giờ xung tuổi.").font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                    Spacer(minLength: 0)
                }
                smallLink("Xem theo tuổi") { noAge = false }
            } else if purpose.code == "SANG_CAT" {
                HStack(spacing: 10) {
                    ageTile("Người mất", deceased > 0 ? deceased : nil) { asking = AgeAsk(who: "deceased", title: "Tuổi người mất", current: deceased > 0 ? deceased : nil) }
                    ageTile("Người đứng lễ", ritualLeader > 0 ? ritualLeader : nil) { asking = AgeAsk(who: "leader", title: "Tuổi người đứng lễ", current: ritualLeader > 0 ? ritualLeader : nil) }
                }
                Text("Ngày chấm theo tuổi người mất; người đứng lễ (thường con trưởng, cháu đích tôn hoặc trưởng họ) chỉ cần tránh ngày xung tuổi. Người tuổi xung nên đứng xa lúc mở nắp quan, nhặt cốt; người có thai, trẻ nhỏ không nên có mặt.")
                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                if deceased == 0 { smallLink("Chưa biết tuổi? Xem ngày tốt chung") { noAge = true } }
            } else if wedding {
                HStack(spacing: 10) {
                    ageTile("Chú rể", profile.groom) { asking = AgeAsk(who: "groom", title: "Tuổi chú rể", current: profile.groom) }
                    ageTile("Cô dâu", profile.bride) { asking = AgeAsk(who: "bride", title: "Tuổi cô dâu", current: profile.bride) }
                }
                if profile.groom == nil || profile.bride == nil {
                    smallLink("Chưa biết tuổi? Xem ngày tốt chung") { noAge = true }
                }
            } else if let y = forYear ?? profile.birthYear {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle").font(.system(size: 22)).foregroundColor(LAColor.acc)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(roleTitle).font(LAType.label).foregroundColor(LAColor.ink3)
                        Text("\(CanChiCalculator.shared.year(lunarYear: Int32(y)).label) · \(String(y))").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    }
                    Spacer(minLength: 8)
                    Button("Đổi") { asking = AgeAsk(who: "me", title: roleTitle, current: y) }
                        .font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                        .frame(minWidth: 44, minHeight: 44)
                    Button("Không theo tuổi") { noAge = true }
                        .font(LAType.label).foregroundColor(LAColor.ink3)
                        .frame(minHeight: 44)
                }
                if borrowOn { leaderStrip }
                if purpose.code == "KE_GIUONG" {
                    if bedPartner > 0 {
                        HStack(spacing: 10) {
                            Image(systemName: "person.2").font(.system(size: 18)).foregroundColor(LAColor.acc).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(persons.count > 1 ? persons[1].role : "Người nằm cùng").font(LAType.label).foregroundColor(LAColor.ink3)
                                Text("\(CanChiCalculator.shared.year(lunarYear: Int32(bedPartner)).label) · \(String(bedPartner))").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            }
                            Spacer(minLength: 8)
                            Button("Đổi") { asking = AgeAsk(who: "partner", title: "Tuổi người nằm cùng", current: bedPartner) }
                                .font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minWidth: 44, minHeight: 44)
                            Button("Ngủ một mình") { bedPartner = 0 }.font(LAType.label).foregroundColor(LAColor.ink3).frame(minHeight: 44)
                        }
                    } else {
                        smallLink("Thêm tuổi người nằm cùng (vợ, chồng)") { asking = AgeAsk(who: "partner", title: "Tuổi người nằm cùng", current: nil) }
                    }
                }
            } else {
                Text("Bạn tuổi gì?").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text("App bỏ ngày, giờ xung tuổi bạn. Năm sinh chỉ lưu trên máy.").font(LAType.label).foregroundColor(LAColor.ink3)
                HStack(spacing: 10) {
                    Button { asking = AgeAsk(who: "me", title: roleTitle, current: nil) } label: {
                        Text("Nhập năm sinh").font(LAType.secondaryStrong).foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 44).background(Capsule().fill(LAColor.accFill))
                    }
                    .buttonStyle(.plain)
                    Button { noAge = true } label: {
                        Text("Xem chung").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                            .frame(maxWidth: .infinity, minHeight: 44).overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.paper))
    }

    private var roleTitle: String {
        switch purpose.code {
        case "SANG_CAT": return "Tuổi người mất"
        case "DAT_BEP": return "Tuổi người nấu chính"
        case "MUA_NHA_DAT", "DONG_THO", "NHAP_TRACH", "YEM_TRAN": return "Tuổi gia chủ"
        default: return "Xem theo tuổi"
        }
    }

    private var ageNote: String? {
        switch purpose.code {
        case "DAT_BEP": return "Bếp xem theo tuổi người nấu nhiều nhất."
        default: return nil
        }
    }

    private func ageTile(_ role: String, _ year: Int?, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(role).font(LAType.label).foregroundColor(LAColor.ink3)
                if let y = year {
                    Text(CanChiCalculator.shared.year(lunarYear: Int32(y)).label).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    Text(String(y)).font(LAType.label).foregroundColor(LAColor.ink2)
                } else {
                    Text("Chọn tuổi").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                    Text("Năm sinh âm").font(LAType.label).foregroundColor(LAColor.ink3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(role): \(year.map { String($0) } ?? "chưa chọn tuổi")")
    }

    private func set(_ a: AgeAsk, _ y: Int) {
        switch a.who {
        case "groom": profile.groom = y
        case "partner": bedPartner = y
        case "deceased": deceased = y
        case "leader": ritualLeader = y
        case "houseLeader": setHouseLeader(y); return
        case "bride": profile.bride = y
        case "parent0", "parent1", "parent2", "parent3":
            parentsCsv = FamilyUi.shared.setParent(csv: parentsCsv, i: Int32(Int(String(a.who.last!))!), year: Int32(y))
            return
        default: profile.birthYear = y
        }
        noAge = false
    }

    // MARK: - Nội dung

    @ViewBuilder private func content(_ page: PickPage, _ p: PickPlan) -> some View {
        if let n = page.ageNote { PickNote(text: n) }
        if let n = page.funeralNote { PickNote(text: n) }
        if let n = ageNote, !noAge, profile.birthYear != nil { PickNote(text: n) }
        if let r = fromMonth, !r.days.isEmpty { fromMonthCard(r) }
        // Nhiều nhà đã có sẵn ngày: kiểm tra ngày đó (Thi cử có thẻ chọn ngày riêng).
        // Bản đầy đủ: so 2–5 ngày (CN6); bản miễn phí kiểm một ngày.
        if purpose.code != "THI_CU" {
            PickCheckRow(sub: full ? "Kiểm tra một ngày, hoặc so 2–5 ngày" : nil) { if full { comparing = true } else { checking = true } }.id("check")
        }
        specialCards.id("special")
        if purpose.code == "THI_CU" || purpose.code == "CUNG_SAO_GIAI_HAN" {
            Text(purpose.code == "THI_CU" ? "Nếu bạn tự chọn được ngày" : "Ngày tốt khác để cúng").font(LAType.title).foregroundColor(LAColor.ink)
                .padding(.horizontal, 4).padding(.top, 6).accessibilityAddTraits(.isHeader)
        }
        if let h = page.hero { PickHeroCard(h: h, onOpen: open) }
        // Kim Lâu luôn miễn phí: năm phạm nằm ngoài mốc đang xem thì nói trước, kèm lời khuyên. Cưới: chạm mở "Kim Lâu là gì?".
        // Thẻ Chọn năm cưới / Chọn năm làm nhà đã nói điều này thì không lặp.
        if !full, !(yearsOn && purpose.code == "CUOI_HOI"), houseYears == nil,
           let w = PickWarn.shared.yearWarn(purpose: purpose, p: p, range: range, today: today, persons: persons, female: profile.female.map { KotlinBoolean(bool: $0) }) {
            VStack(alignment: .leading, spacing: 4) {
                PickNote(text: w.text)
                if let k = w.kimLau {
                    Button { kimLau = k } label: {
                        HStack(spacing: 3) {
                            Text("Kim Lâu là gì, hóa giải thế nào").font(LAType.secondaryStrong)
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(LAColor.acc).frame(minHeight: 44).padding(.leading, 27)
                    }
                    .buttonStyle(.plain)
                }
            }
            .id("yearwarn")
        }
        spanBar(page).id("spans")
        if let f = page.few {
            VStack(alignment: .leading, spacing: 6) {
                Text(f).font(LAType.secondary).foregroundColor(LAColor.ink)
                if let l = page.fewLink, let c = page.fewCode { smallLink(l) { range = c } }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.lunar.opacity(0.09)))
        }
        if let t = page.listTitle {
            Text(t).font(LAType.title).foregroundColor(LAColor.ink).padding(.horizontal, 4).padding(.top, 6)
                .accessibilityAddTraits(.isHeader)
                .id("list")
        } else {
            Color.clear.frame(height: 0).id("list")
        }
        if let o = only {
            HStack(spacing: 8) {
                Text("Chỉ năm \(CanChiCalculator.shared.year(lunarYear: o).label) \(String(o))").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                Spacer(minLength: 6)
                Button { only = nil } label: {
                    Text("Xem tất cả").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.horizontal, 8).frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .background(Capsule().fill(LAColor.accContainer))
        }
        ForEach(page.groups.filter { g in only.map { g.key == "y\($0)" } ?? true }, id: \.key) { g in groupView(g) }
        if let t = page.avoidTitle { avoidView(page, t) }
        // Phiếu ngày (CN5, bản đầy đủ): ngày nên chọn trong mốc đang xem, đúng bộ lọc đang bật. Gửi Zalo hoặc in.
        let fam = familyOn && weddingJd != nil ? schedule : nil
        let hplan = houseJd != nil ? housePlan : nil
        let extra: String? = fam != nil ? "lịch cả đám" : hplan != nil ? HouseDayUi.shared.slipExtra(purpose: purpose) : nil
        if full, let sub = DaySlip.shared.buttonSub(p: p, range: range, today: today, avoid7: avoid7, weekendOnly: weekendOnly, extra: extra) {
            let ps = persons, r = range, t = today, a = avoid7, w = weekendOnly, fem = profile.female.map { KotlinBoolean(bool: $0) }
            let parents = FamilyUi.shared.parents(csv: parentsCsv)
            PickSlipButton(sub: sub) {
                DaySlip.shared.build(p: p, persons: ps, range: r, today: t, avoid7: a, weekendOnly: w, female: fem, schedule: fam, house: hplan, parents: parents)
            }
            .id("slip")
        }
        if let t = page.inviteTitle, let b = page.inviteBody { PlusInviteCard(title: t, text: b) { lockedTap(page) } }
        Button { infoOpen = true } label: {
            (Text(page.foot + " ") + Text("Cách tính ›").font(LAType.labelStrong).foregroundColor(LAColor.acc))
                .font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).padding(.horizontal, 4).padding(.top, 4)
        .accessibilityHint("Xem cách tính")
    }

    /// Thẻ việc nhà (đặt bếp, kê giường): xét gì, câu an toàn, cách làm theo lệ, lối sang Xem hướng.
    @ViewBuilder private var choreCard: some View {
        let ct = ChoreText.shared
        VStack(alignment: .leading, spacing: 6) {
            Text(ct.kicker(p: purpose)).font(LAType.labelStrong).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
            Text(ct.rules(p: purpose, persons: Int32(persons.count))).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            NavigationLink { HuongView(roomCode: ct.room(p: purpose)) } label: {
                HStack(spacing: 3) {
                    Text(ct.link(p: purpose)).font(LAType.secondaryStrong)
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(LAColor.acc).frame(minHeight: 44)
            }
            if let sf = ct.safety(p: purpose) { Text(sf).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            Button { withAnimation(.easeInOut(duration: 0.2)) { choreHow.toggle() } } label: {
                HStack {
                    Text("Cách làm theo lệ phổ biến").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Spacer()
                    Image(systemName: choreHow ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink2)
                }
                .frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            if choreHow {
                ForEach(ct.howTo(p: purpose), id: \.self) { t in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Circle().fill(LAColor.acc).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                        Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text(ct.HOW_FOOT).font(LAType.label).foregroundColor(LAColor.ink3).padding(.vertical, 4)
            }
        }
        .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
    }

    private var examList: [Int32] { examDates.split(separator: ",").compactMap { Int32($0) } }

    /// Ba chế độ riêng: Cúng sao giải hạn, Thi cử, Xuất hành (dịp Tết).
    @ViewBuilder private var specialCards: some View {
        switch purpose.code {
        case "CUNG_SAO_GIAI_HAN":
            let y = noAge ? nil : forYear ?? profile.birthYear
            PickStarCard(s: SpecialUi.shared.star(birthYear: y.map { KotlinInt(int: Int32($0)) }, female: (starFemale ?? profile.female).map { KotlinBoolean(bool: $0) }, today: today),
                         onFemale: { starFemale = $0 }, onAddAge: { asking = AgeAsk(who: "me", title: roleTitle, current: nil) }, onOpen: open)
        case "THI_CU":
            PickExamCard(checks: SpecialUi.shared.exams(jds: examList.map { KotlinInt(int: $0) }, persons: persons, today: today),
                         onAdd: { pickingExam = true }, onRemove: { j in examDates = examList.filter { $0 != j }.map(String.init).joined(separator: ",") }, onOpen: open)
        case "XUAT_HANH":
            if let t = SpecialUi.shared.tet(persons: persons, today: today) { PickTetCard(t: t, onOpen: open) }
        default:
            EmptyView()
        }
    }

    /// Chạm một ngày: bảng "Ngày này cho việc …"; từ bảng mở được lịch đầy đủ của ngày.
    private func open(_ jd: Int32) { sheetDay = PickSheetDay(jd: jd) }

    /// Thẻ "Ngày tô trên lịch tháng": nêu lại đúng các ngày đã tô, chạm ngày là mở bảng ngày đó.
    private func fromMonthCard(_ r: PickFromMonth.Request) -> some View {
        let H = MonthHighlight.shared
        let body = H.fromMonthBody(code: r.code, year: r.year, month: r.month, days: r.days.map { KotlinInt(int: $0) }, label: r.label, birthYear: r.birthYear,
                                   today: today, monthMode: range.hasPrefix("m:"), viewYear: noAge ? 0 : (persons.first?.year ?? 0))
        return VStack(alignment: .leading, spacing: 8) {
            Text("Ngày tô trên lịch tháng \(r.month)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            FlowLayout(hSpacing: 8, vSpacing: 8) {
                ForEach(r.days, id: \.self) { jd in
                    let label = H.dayChip(jd: jd, today: today)
                    Button { open(jd) } label: {
                        Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(Capsule().fill(LAColor.paper))
                            .overlay(Capsule().strokeBorder(LAColor.accLine, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(label + ", xem ngày này")
                }
            }
            Text(body).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
    }

    private func openFull(_ jd: Int32) {
        openJd = jd
        showDetail = true
    }

    /// Bấm mục khóa: còn lượt xem đầy đủ miễn phí thì hỏi rồi mở ngay đúng mục vừa bấm ([then]); không thì màn trả phí.
    private func lockedTap(_ page: PickPage, then: @escaping () -> Void = {}) {
        let code = purpose.code
        let name = code == "CUNG_SAO_GIAI_HAN" ? "Cúng sao" : PurposeCatalog.shared.label(p: purpose)
        let wed = code == "CUOI_HOI" || code == "DINH_HON"
        let house = code == "DONG_THO" || code == "NHAP_TRACH" || code == "YEM_TRAN"
        let viec = name.hasPrefix("Việc") ? name.lowercased() : "việc \(name)"
        let locked = page.spans.filter { $0.locked }.map { $0.label.replacingOccurrences(of: " tới", with: "") }
        var inc: [String] = []
        if !locked.isEmpty { inc.append("Mốc " + locked.joined(separator: ", ")) }
        if let pl = plan, PickPages.shared.monthsOffered(p: pl) { inc.append("Chọn tháng bất kỳ") }
        if wed { inc.append("Các ngày tốt trong năm Kim Lâu, cả khung sau Đông Chí") }
        if code == "CUOI_HOI" {
            inc.append("Chọn xong ngày cưới: gợi ý ngày ăn hỏi, lại mặt hợp tuổi hai người")
            inc.append("Lịch giờ ngày cưới: giờ nhà trai đi, đón dâu, cô dâu vào cửa, hướng xuất hành")
        }
        if code == "DONG_THO" || code == "NHAP_TRACH" {
            inc.append("Năm phạm: tuổi hợp để mượn, các bước mượn tuổi theo tuổi gia chủ")
            inc.append("Mượn tuổi tự động: chọn người đứng lễ, app lọc lại ngày giờ theo tuổi người đó")
        }
        if house { inc.append("Mở một lần dùng cho cả động thổ, nhập trạch, trấn trạch") }
        if code == "DONG_THO" { inc.append("Lịch giờ ngày động thổ: giờ khấn, hướng khởi công, người đứng lễ") }
        if code == "NHAP_TRACH" { inc.append("Lịch giờ ngày nhập trạch: giờ vào nhà, ai vào trước, mang gì") }
        inc.append("So 2–5 ngày dự định; phiếu ngày gửi Zalo, in được")
        let head = page.inviteTitle ?? "Xem trước 3 tháng"
        let o = PaywallOffer(
            title: head + (wed ? " cho trọn việc cưới" : house ? " cho trọn việc làm nhà" : " cho \(viec)"),
            body: wed ? "Một lần mở dùng cho cả dạm ngõ, ăn hỏi và cưới. Biết sớm các ngày tốt để kịp sắp xếp, đặt chỗ."
                : house ? "Một lần mở dùng cho cả động thổ, nhập trạch và trấn trạch. Biết sớm các ngày tốt để kịp sắp xếp thợ, dọn nhà."
                : "Biết sớm các ngày tốt cho \(viec.lowercased()) để kịp sắp xếp, đặt chỗ.",
            includes: inc, single: StoreID.pick,
            singleLabel: wed ? "Mở trọn việc cưới" : house ? "Mở trọn việc làm nhà" : "Mở việc \(name)",
            singleNote: "Trả một lần, dùng mãi, mọi tuổi trong nhà", target: PItem.pick(code),
            what: wed ? "trọn việc cưới (dạm ngõ, ăn hỏi, cưới)" : house ? "trọn việc làm nhà (động thổ, nhập trạch, trấn trạch)" : "việc \(name)")
        let askWhat = wed ? "trọn việc cưới (dạm ngõ, ăn hỏi và cưới tính chung một việc)"
            : house ? "trọn việc làm nhà (động thổ, nhập trạch và trấn trạch tính chung một việc)" : "việc \(name)"
        // Còn lượt mở Chọn ngày đã mua: hỏi dùng cho việc này.
        if premium.credit(StoreID.pick) > 0, !premium.isPlus {
            creditAsk = CreditAsk(item: PItem.pick(code), what: askWhat, then: then)
            return
        }
        unlock(o, trial: .pick, item: PItem.pick(code), what: askWhat, ask: &ask, offer: &offer, onOpened: then)
    }

    @ViewBuilder private func spanBar(_ page: PickPage) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Khoảng xem").font(LAType.labelStrong).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(page.spans, id: \.code) { s in
                        let on = s.code == page.span
                        Button {
                            if s.locked { lockedTap(page) { range = s.code; expanded = []; avoidOpen = false } } else { range = s.code; expanded = []; avoidOpen = false }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(s.label).font(LAType.secondaryStrong)
                                    if s.locked { Image(systemName: "lock.fill").font(.system(size: 11, weight: .bold)) }
                                }
                                .foregroundColor(on ? .white : LAColor.ink)
                                Text(s.count).font(LAType.label).foregroundColor(on ? Color.white.opacity(0.9) : LAColor.ink3)
                                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .frame(minWidth: 108, minHeight: 60, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(on ? LAColor.accFill : LAColor.paper))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(on ? Color.clear : LAColor.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(s.label), \(s.count.replacingOccurrences(of: "\n", with: " "))\(s.locked ? ", cần phần đầy đủ" : "")")
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 2)
            }
            if let pl = plan, PickPages.shared.monthsOffered(p: pl) {
                if let ml = PickPages.shared.monthLabel(p: pl, range: range) {
                    HStack(spacing: 8) {
                        Button { monthOpen = true } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "calendar").font(.system(size: 14, weight: .semibold))
                                Text(ml).font(LAType.secondaryStrong)
                            }
                            .foregroundColor(.white).padding(.horizontal, 14).frame(minHeight: 44)
                            .background(Capsule().fill(LAColor.accFill))
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Chọn tháng khác")
                        Button { range = PickPages.shared.defaultSpan(purpose: purpose, full: full); expanded = [] } label: {
                            Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink2)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Bỏ chọn tháng")
                    }
                } else {
                    Button { if full { monthOpen = true } else { lockedTap(page) { monthOpen = true } } } label: {
                        HStack(spacing: 6) {
                            Image(systemName: full ? "calendar" : "lock.fill").font(.system(size: 13, weight: .semibold))
                            Text("Chọn tháng bất kỳ").font(LAType.secondaryStrong)
                        }
                        .foregroundColor(LAColor.acc).padding(.horizontal, 14).frame(minHeight: 44)
                        .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 8) {
                if page.weekendFilter { chip("Chỉ cuối tuần", weekendOnly) { weekendOnly.toggle() } }
                if PickPages.shared.avoid7Default(purpose: purpose) { chip("Tránh tháng 7 âm", avoid7) { avoid7.toggle() } }
            }
            if let s = page.summary { Text(s).font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4) }
        }
    }

    private func chip(_ t: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if on { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)) }
                Text(t).font(LAType.labelStrong)
            }
            .foregroundColor(on ? LAColor.acc : LAColor.ink2)
            .padding(.horizontal, 12).frame(minHeight: 36)
            .background(Capsule().fill(on ? LAColor.accContainer : LAColor.chip))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    @ViewBuilder private func groupView(_ g: PickGroup) -> some View {
        let open = expanded.contains(g.key)
        let rows: [PickRow] = g.folded && !open ? [] : (open ? g.rows : Array(g.rows.prefix(Int(g.initial))))
        let extraOpen = expanded.contains("x" + g.key)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(g.title).font(LAType.emphasis).foregroundColor(LAColor.ink)
                Spacer(minLength: 8)
                Text(g.count).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if !g.sub.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    if g.ok >= 0 {
                        Image(systemName: g.ok == 1 ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .font(.system(size: 14)).foregroundColor(g.ok == 1 ? LAColor.acc : LAColor.lunar).padding(.top, 2)
                    }
                    Text(g.sub).font(LAType.label).foregroundColor(g.ok == 0 ? LAColor.lunar : LAColor.ink3)
                }
            }
            ForEach(rows, id: \.jd) { r in PickRowView(r: r) { self.open(r.jd) } }
            if extraOpen { ForEach(g.extra, id: \.jd) { r in PickRowView(r: r) { self.open(r.jd) } } }
            let hidden = g.rows.count - rows.count
            if hidden > 0, let m = g.moreLabel {
                moreRow(m.replacingOccurrences(of: "%d", with: "\(hidden)")) { expanded.insert(g.key) }
            }
            if !extraOpen, let x = g.extraLabel { moreRow(x) { expanded.insert("x" + g.key) } }
        }
        .padding(.top, 6)
    }

    private func moreRow(_ t: String, _ action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.easeInOut(duration: 0.2)) { action() } }) {
            HStack {
                Text(t).font(LAType.secondaryStrong).foregroundColor(LAColor.acc).multilineTextAlignment(.leading)
                Spacer(minLength: 6)
                Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.acc)
            }
            .padding(.horizontal, 14).frame(minHeight: 48)
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(LAColor.accLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func avoidView(_ page: PickPage, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { avoidOpen.toggle() } } label: {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        if let s = page.avoidSub { Text(s).font(LAType.label).foregroundColor(LAColor.ink3) }
                    }
                    Spacer(minLength: 6)
                    Image(systemName: avoidOpen ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.ink3)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper2))
            }
            .buttonStyle(.plain)
            .accessibilityHint(avoidOpen ? "Thu gọn danh sách" : "Mở danh sách ngày nên tránh")
            if avoidOpen { ForEach(page.avoid, id: \.jd) { r in PickRowView(r: r) { self.open(r.jd) } } }
        }
        .padding(.top, 6)
    }

    private func smallLink(_ t: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Text(t).font(LAType.secondaryStrong)
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
            }
            .foregroundColor(LAColor.acc).frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }
}

struct PickSheetDay: Identifiable {
    let jd: Int32
    var id: Int32 { jd }
}

struct AgeAsk: Identifiable {
    let who: String
    let title: String
    let current: Int?
    var note: String? = nil
    var id: String { who }
}

// MARK: - Ô ngày đẹp nhất

struct PickHeroCard: View {
    let h: PickHero
    let onOpen: (Int32) -> Void
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(h.title).font(LAType.labelStrong).tracking(0.3).foregroundColor(LAColor.acc).accessibilityAddTraits(.isHeader)
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(h.weekday).font(LAType.secondary).foregroundColor(LAColor.ink2)
                    Text(h.date).font(LAType.dayNumber(28)).foregroundColor(LAColor.ink).minimumScaleFactor(0.8).lineLimit(1)
                }
                Spacer(minLength: 6)
                PickVerdict(verdict: h.verdict, grade: h.grade, usable: h.usable, big: true)
            }
            Text(h.lunar).font(LAType.bodyStrong).foregroundColor(LAColor.lunar)
            if let c = h.conditions { Text(c).font(LAType.secondary).foregroundColor(LAColor.ink) }
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "clock").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.acc).padding(.top, 2)
                Text(h.hours).font(LAType.secondary).foregroundColor(LAColor.ink)
            }
            .padding(.top, 2)
            if let d = h.direction {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "location.north.circle").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.acc).padding(.top, 2)
                    Text(d).font(LAType.secondary).foregroundColor(LAColor.ink)
                }
            }
            if let g = h.gradeLine { Text(g).font(LAType.secondary).foregroundColor(LAColor.ink2) }
            if !h.tags.isEmpty {
                FlowTags(tags: h.tags)
            }
            if let n = h.note { Text(n).font(LAType.secondary).foregroundColor(LAColor.ink2) }
            Button { onOpen(h.jd) } label: {
                HStack(spacing: 6) {
                    Text("Xem chi tiết ngày này").font(LAType.secondaryStrong)
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(LAColor.acc)
                .frame(maxWidth: .infinity, minHeight: 46)
                .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
            if let a = h.alt {
                Button { onOpen(a.jd) } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(a.caption).font(LAType.secondary).foregroundColor(LAColor.ink3)
                            Text(a.date).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(a.lunar).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                            ForEach(a.notes, id: \.self) { Text($0).font(LAType.label).foregroundColor(LAColor.ink2) }
                            if dts >= .xxLarge { PickVerdict(verdict: a.verdict, grade: a.grade, usable: a.usable, big: false).padding(.top, 4) }
                        }
                        Spacer(minLength: 6)
                        if dts < .xxLarge { PickVerdict(verdict: a.verdict, grade: a.grade, usable: a.usable, big: false) }
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.acc)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            if let c = h.closer {
                Button { onOpen(h.closerJd) } label: {
                    Text(c).font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            if let n = h.altNote { Text(n).font(LAType.label).foregroundColor(LAColor.ink3) }
        }
        .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 12)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
        .shadow(color: Color.black.opacity(0.06), radius: 10, y: 3)
    }
}

/// Nhãn kết luận: Tốt / Rất tốt nền xanh nhạt; "Dùng được" viền xanh; "Cân nhắc" chữ nâu đồng; "Nên tránh" xám.
struct PickVerdict: View {
    let verdict: String
    let grade: Grade
    let usable: Bool
    let big: Bool

    var body: some View {
        if usable || verdict.hasPrefix("Dùng được") {
            Text(verdict).font(LAType.labelStrong).foregroundColor(LAColor.acc)
                .padding(.horizontal, 10).padding(.vertical, 3)
                .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5))
        } else if verdict == "Cân nhắc" {
            Text(verdict).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
        } else if verdict == "Nên tránh" {
            Text(verdict).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
        } else {
            HStack(spacing: 5) {
                Circle().fill(LAColor.grade(grade.ordinal)).frame(width: big ? 9 : 7, height: big ? 9 : 7)
                Text(verdict).font(big ? LAType.bodyStrong : LAType.labelStrong).foregroundColor(LAColor.acc)
            }
            .padding(.horizontal, big ? 14 : 10).padding(.vertical, big ? 6 : 3)
            .background(Capsule().fill(LAColor.accContainer))
        }
    }
}

struct FlowTags: View {
    let tags: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(tags, id: \.self) { t in
                Text(t).font(LAType.label).foregroundColor(LAColor.lunar)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Capsule().fill(LAColor.lunar.opacity(0.11)))
            }
        }
    }
}

// MARK: - Dòng ngày

struct PickRowView: View {
    let r: PickRow
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let large = dts >= .xxLarge
        Button(action: onOpen) {
            HStack(spacing: 12) {
                VStack(spacing: 1) {
                    Text(r.date).font(LAType.stripDay).foregroundColor(r.dim ? LAColor.ink3 : LAColor.ink).lineLimit(1).minimumScaleFactor(0.7)
                    Text(r.weekday).font(LAType.label).foregroundColor(r.sunday ? LAColor.red : LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7)
                    if let y = r.year { Text(y).font(LAType.label).foregroundColor(LAColor.ink3) }
                }
                .frame(width: large ? 92 : 68)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LAColor.paper2))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(r.lunar).font(LAType.secondaryStrong).foregroundColor(r.dim ? LAColor.ink3 : LAColor.lunar)
                        if let t = r.tag {
                            Text(t).font(LAType.chip).foregroundColor(r.tagGreen ? LAColor.acc : LAColor.ink2)
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Capsule().fill(r.tagGreen ? LAColor.accContainer : LAColor.chip))
                        }
                    }
                    if large { PickVerdict(verdict: r.verdict, grade: r.grade, usable: r.usable, big: false) }
                    Text(r.line).font(LAType.secondary).foregroundColor(r.dim ? LAColor.ink3 : LAColor.ink2).lineLimit(3)
                        .multilineTextAlignment(.leading)
                    if let n = r.note { Text(n).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.leading) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !large { PickVerdict(verdict: r.verdict, grade: r.grade, usable: r.usable, big: false) }
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(LAColor.ink3)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(LAColor.paper))
            .opacity(r.dim ? 0.85 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Xem chi tiết ngày")
    }
}

struct PickNote: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle").font(.system(size: 15)).foregroundColor(LAColor.ink3).padding(.top, 2)
            Text(text).font(LAType.label).foregroundColor(LAColor.ink2)
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Phần đầy đủ

struct PlusInviteCard: View {
    let title: String
    let text: String
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").foregroundColor(LAColor.acc)
                Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink)
            }
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink2)
            Button(action: action) {
                Text("Xem phần đầy đủ").font(LAType.secondaryStrong).foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 46).background(Capsule().fill(LAColor.accFill))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.accContainer.opacity(0.6)))
        .padding(.top, 6)
    }
}

/// Hỏi dùng một lượt Chọn ngày đã mua cho [item].
struct CreditAsk {
    let item: String
    let what: String
    let then: () -> Void
}

// MARK: - Chọn năm sinh

struct YearPickerSheet: View {
    let title: String
    let note: String?
    @State var year: Int
    let onPick: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    private let years = Array((1925...Calendar.current.component(.year, from: Date())).reversed())

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(LAType.title).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
            Text(note ?? "Năm sinh âm lịch. Sinh tháng Chạp, tháng Giêng trước Tết thì chọn năm âm của ngày sinh.")
                .font(LAType.label).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity, alignment: .leading)
            Picker(title, selection: $year) {
                ForEach(years, id: \.self) { y in
                    Text("\(String(y)) · \(CanChiCalculator.shared.year(lunarYear: Int32(y)).label)").font(LAType.body).tag(y)
                }
            }
            .pickerStyle(.wheel)
            Button {
                onPick(year)
                dismiss()
            } label: {
                Text("Chọn tuổi \(CanChiCalculator.shared.year(lunarYear: Int32(year)).label)").font(LAType.secondaryStrong).foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(LAColor.accFill))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(LAColor.bg.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }
}

/// Bảng "Kim Lâu là gì?" (KimLauSheet Android): bốn câu ngắn, nút Đóng.
struct KimLauSheet: View {
    let k: PickWarn.KimLau
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Kim Lâu là gì?").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            ForEach(k.lines, id: \.self) { t in
                HStack(alignment: .top, spacing: 12) {
                    Circle().fill(LAColor.acc).frame(width: 7, height: 7).padding(.top, 8)
                    Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            Button { dismiss() } label: {
                Text("Đóng").font(LAType.bodyStrong).foregroundColor(LAColor.acc).frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 12)
        .presentationDetents([.medium, .large])
        .background(LAColor.paper.ignoresSafeArea())
    }
}

/// Bảng "Cách xem ngày …" (InfoSheet Android): chấm theo gì, tuổi, Kim Lâu, ngày không chọn, giờ, lời dặn.
struct PickInfoSheet: View {
    let purpose: Purpose
    let hasAge: Bool
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(PickInfo.shared.title(purpose: purpose)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    ForEach(PickInfo.shared.lines(purpose: purpose, hasAge: hasAge), id: \.self) { t in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(LAColor.acc).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { d in d[.bottom] }
                            Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(20)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Đóng") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}

/// Bảng "Chọn một tháng" (RangeSheet Android): lưới tháng có số ngày tốt, tháng 7 âm, có Tết; công tắc tránh tháng 7 âm.
struct PickMonthSheet: View {
    let plan: PickPlan
    let range: String
    let weekendOnly: Bool
    @Binding var avoid7: Bool
    let onRange: (String) -> Void
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let cells = PickPages.shared.monthCells(p: plan, avoid7: avoid7, weekendOnly: weekendOnly)
        let sel = range.hasPrefix("m:") ? Int(range.dropFirst(2)) : nil
        let cols = dts >= .xxxLarge ? 3 : 4
        let years = Array(Set(cells.map { Int($0.year) })).sorted()
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Chọn một tháng").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text(PickPages.shared.monthHeader(p: plan, avoid7: avoid7, weekendOnly: weekendOnly)).font(LAType.label).foregroundColor(LAColor.ink3)
                }
                ForEach(years, id: \.self) { yr in
                    if years.count > 1 { Text("Năm \(String(yr))").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2) }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: cols), spacing: 8) {
                        ForEach(cells.filter { Int($0.year) == yr }, id: \.index) { c in cell(c, on: Int(c.index) == sel) }
                    }
                }
                if plan.profile.month7Filter {
                    Toggle(isOn: $avoid7) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Tránh tháng 7 âm").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            Text("Nhiều nhà kiêng \(Picks.shared.WEDDING.contains(plan.purpose) ? "cưới" : "làm việc lớn") trong tháng 7 âm")
                                .font(LAType.label).foregroundColor(LAColor.ink3)
                        }
                    }
                    .tint(LAColor.accFill).frame(minHeight: 56)
                }
            }
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
    }

    private func cell(_ c: PickPages.MonthCell, on: Bool) -> some View {
        Button { onRange("m:\(c.index)") } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text("Th \(c.month)").font(LAType.secondaryStrong).foregroundColor(on ? .white : c.dim ? LAColor.ink3 : LAColor.ink)
                Text(c.count == 0 ? "không có" : "\(c.count) ngày").font(LAType.labelStrong)
                    .foregroundColor(on ? Color.white.opacity(0.85) : (c.count == 0 || c.dim) ? LAColor.ink3 : LAColor.acc)
                if c.dim || c.tet {
                    Text(c.dim ? "tháng 7 âm" : "có Tết").font(LAType.meta).foregroundColor(on ? Color.white.opacity(0.85) : LAColor.lunar)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(on ? LAColor.accFill : LAColor.paper2))
            .opacity(c.dim && !on ? 0.7 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tháng \(c.month), \(c.count == 0 ? "không có ngày tốt" : "\(c.count) ngày tốt")")
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}
