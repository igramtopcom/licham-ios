package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.data.Lore
import com.rvn.licham.core.data.TrucLore
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.day.TravelAdvice
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.events.Holidays
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import kotlin.math.roundToInt

/**
 * Chi tiết ngày phần chung (chưa theo tuổi) cho iOS: cùng cách tính với DayDetailData.of Android khi chưa có năm sinh
 * (IosDayDetailParityTest so từng trường). Phần theo tuổi thêm ở đợt Cá nhân.
 */
data class DayDetailGeneral(
    val info: DayInfo,
    val deity: HoangDao.Deity,
    val isToday: Boolean,
    val tetMode: Boolean,
    val grade: Grade,
    val label: String,
    val reason: String,
    val gradeAdvice: String,
    val parts: List<ScorePart>,
    val issues: List<IssueView>,
    val purposes: List<PurposeScore>,
    val hours: List<HourCell>,
    val travel: List<TravelCell>,
    val hyThan: String,
    val taiThan: String,
    val taiClash: Boolean,
    val hacThan: String?,
    val dirs: XuatHanhDirections.Dirs,
    val advice: TravelAdvice.Advice,
    val avoid: List<AvoidItem>,
    /** Ngày gần nhất đi được: (jd, lời khuyên). */
    val nextTravelJd: Int?,
    val nextTravel: TravelAdvice.Advice?,
    val xuatHanh: Lore?,
    val lucDieu: Lore,
    val banhToHead: String,
    val banhToBody: String,
    val truc: TrucLore?,
    /** Tam hợp, lục hợp của chi ngày. */
    val tamHop: List<Chi>,
    val lucHop: Chi,
    /** (tên ngày lễ, tên hiển thị). */
    val holidayNames: List<String>,
    val holidayLabels: List<String>,
)

object DayDetails {
    fun of(jd: Int, todayJd: Int, hour: Int, minute: Int): DayDetailGeneral {
        val info = DayCalculator.of(jd)
        val deity = HoangDao.of(info)
        val isToday = jd == todayJd
        val nowChi = chiOfHour(hour)
        val P = DayDetailParts
        val g = PurposeRules.apply(DayScorer.score(info, Purpose.TOT_XAU_CHUNG), info)
        val gs = g.percentage.roundToInt()
        val tetMode = isTetPeriod(info)

        val good = info.gioHoangDao.toSet()
        val goodSt = P.states(Chi.entries.filter { it in good }, isToday, nowChi)
        val badSt = P.states(Chi.entries.filter { it !in good }, isToday, nowChi)
        val hours = Chi.entries.map { chi ->
            HourCell(chi, chiHourRange(chi), Traditions.hourCanChi(jd, chi).label, chi in good, (goodSt[chi] ?: badSt[chi])!!,
                HoangDao.ofHour(info.canChiDay.chi, chi).name)
        }
        val ltp = Traditions.lyThuanPhong(info.lunar)
        val ltpGoodSt = P.states(ltp.filter { it.good }.map { it.chi }, isToday, nowChi)
        val travel = ltp.map {
            TravelCell(
                it.chi, chiHourRange(it.chi), it.lore.name, it.lore.rating, it.good, ltpGoodSt[it.chi] ?: HourState.AHEAD,
                deity = HoangDao.ofHour(info.canChiDay.chi, it.chi).name, hoangDao = it.chi in good, description = it.lore.description,
            )
        }
        val tai = XuatHanhDirections.taiThan(info.canChiDay.can)
        val generalScored = P.scored(info, null)
        val gg = gradeOf(gs, deity.isHacDao)
        val advice = if (gg.ordinal < Grade.TOT.ordinal) gg.advice else DayReason.advice(gg, info, generalScored)
        val next = TravelAdvice.nextGood(jd, null)
        val (bt1, bt2) = Traditions.banhTo(info.canChiDay)
        val (tam, luc) = Traditions.hopChi(info.canChiDay.chi)
        val hs = Holidays.between(jd, jd)
        return DayDetailGeneral(
            info = info, deity = deity, isToday = isToday, tetMode = tetMode, grade = gg, label = scoreLabel(gs, deity.isHacDao),
            reason = DayReason.general(info, deity, gs, tetMode), gradeAdvice = advice,
            parts = P.parts(g, false), issues = P.issues(g, info), purposes = P.purposes(generalScored),
            hours = hours, travel = travel,
            hyThan = XuatHanhDirections.hyThan(info.canChiDay.can), taiThan = tai.direction,
            taiClash = XuatHanhDirections.hacThan(info.canChiDay)?.let { XuatHanhDirections.sameDirection(tai.direction, it) } == true,
            hacThan = XuatHanhDirections.hacThan(info.canChiDay),
            dirs = XuatHanhDirections.dirs(info.canChiDay),
            advice = TravelAdvice.of(info, nowChi.takeIf { isToday }, (hour * 60 + minute).takeIf { isToday }),
            avoid = P.avoidOf(info, generalScored),
            nextTravelJd = next?.first, nextTravel = next?.second,
            xuatHanh = Traditions.xuatHanh(info.xuatHanh), lucDieu = Traditions.lucDieu(info.lunar),
            banhToHead = bt1, banhToBody = bt2, truc = Traditions.truc(info.truc),
            tamHop = tam, lucHop = luc,
            holidayNames = hs.map { it.name }, holidayLabels = hs.map { MonthText.holidayLabel(it).first },
        )
    }
}
