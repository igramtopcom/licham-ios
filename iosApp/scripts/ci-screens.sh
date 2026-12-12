#!/bin/bash
# Build app iOS cho trình giả lập (không ký), cài, chụp màn Trang chủ ở vài trạng thái.
# Ảnh thu nhỏ (JPEG) in ra nhật ký dạng base64 giữa hai dòng "===SHOT tên===" và "===END===",
# vì kho artifact của tài khoản GitHub có thể hết hạn mức. Lấy về: tools/ios/shots.py <mã lượt chạy>.
set -euo pipefail
cd "$(dirname "$0")/.."

brew list xcodegen >/dev/null 2>&1 || brew install xcodegen
xcodegen generate
mkdir -p build

DEV=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
d = json.load(sys.stdin)["devices"]
phones = [x for k, v in d.items() if "iOS" in k for x in v if x["name"].startswith("iPhone")]
pref = [x for x in phones if x["name"] in ("iPhone 16", "iPhone 15", "iPhone 16 Pro")]
print((pref or phones)[0]["udid"])')
echo "Trình giả lập: $DEV"

xcodebuild -project LichAm.xcodeproj -scheme LichAm -configuration Debug \
  -destination "id=$DEV" -derivedDataPath build/dd CODE_SIGNING_ALLOWED=NO build > build/xcodebuild.log 2>&1   || { grep -E "error:|error -|: fatal|BUILD FAILED" -A2 build/xcodebuild.log | head -80; exit 1; }
grep -E "warning: .*\.swift" build/xcodebuild.log | sort -u | head -30 || true

APP=build/dd/Build/Products/Debug-iphonesimulator/LichAm.app
# Khai báo quyền riêng tư App Store đòi: phải có trong app và widget.
for f in "$APP/PrivacyInfo.xcprivacy" "$APP/PlugIns/LichAmWidget.appex/PrivacyInfo.xcprivacy" "$APP/AppIcon60x60@2x.png"; do [ -f "$f" ] && echo "CÓ $f" || echo "THIẾU $f"; done
xcrun simctl boot "$DEV" || true
xcrun simctl bootstatus "$DEV" -b
xcrun simctl install "$DEV" "$APP"

shot() { # tên, giao diện (light/dark), cỡ chữ, ngày, giờ, [cuộn tới], [lịch tháng: open], [bài khấn: list/read/offer], [chi tiết: open], [chi tiết cuộn tới]
  if [ -n "${ONLY:-}" ] && [[ "$1" != $ONLY ]]; then return 0; fi
  xcrun simctl ui "$DEV" appearance "$2"
  xcrun simctl ui "$DEV" content_size "$3"
  xcrun simctl terminate "$DEV" com.rvn.licham >/dev/null 2>&1 || true
  xcrun simctl launch "$DEV" com.rvn.licham -qa_date "$4" -qa_hour "$5" -qa_scroll "${6:-}" -qa_month "${7:-}" -qa_prayer "${8:-}" -qa_detail "${9:-}" -qa_detail_scroll "${10:-}" >/dev/null
  sleep 6
  xcrun simctl io "$DEV" screenshot "build/$1.png" >/dev/null
  sips -s format jpeg -s formatOptions 55 -Z 1000 "build/$1.png" --out "build/$1.jpg" >/dev/null
  echo "===SHOT $1==="
  base64 -i "build/$1.jpg" -b 2000
  echo "===END==="
}

xshot() { # tên, giao diện, cỡ chữ, ngày, giờ, rồi các cặp khóa qa thêm (-qa_tab 2 -qa_pick CUOI_HOI ...)
  local name=$1 look=$2 size=$3 date=$4 hour=$5; shift 5
  # ONLY (mẫu tên, ví dụ "ls-*"): lượt dò lỗi chỉ chụp các màn khớp.
  if [ -n "${ONLY:-}" ] && [[ "$name" != $ONLY ]]; then return 0; fi
  xcrun simctl ui "$DEV" appearance "$look"
  xcrun simctl ui "$DEV" content_size "$size"
  xcrun simctl terminate "$DEV" com.rvn.licham >/dev/null 2>&1 || true
  rm -f build/app.err
  xcrun simctl launch --stderr="$PWD/build/app.err" "$DEV" com.rvn.licham -qa_date "$date" -qa_hour "$hour" "$@" >/dev/null
  sleep 8
  xcrun simctl io "$DEV" screenshot "build/$name.png" >/dev/null
  # Màn trắng: app thoát hoặc treo. In lý do để sửa từ nhật ký CI.
  # Lấy danh sách trước rồi mới tìm: grep -q đóng ống sớm, pipefail coi là lỗi và báo nhầm app thoát.
  local procs; procs=$(xcrun simctl spawn "$DEV" launchctl list 2>/dev/null || true)
  if ! grep -q com.rvn.licham <<< "$procs"; then
    echo "===APP THOÁT: $name==="
    # Ngoại lệ Kotlin chưa bắt in ra stderr của app; báo cáo crash: chỉ in khung lệnh của luồng lỗi.
    [ -f build/app.err ] && grep -v "^$" build/app.err | grep -vi "UserNotifications" | head -40 || true
    for f in ~/Library/Logs/DiagnosticReports/LichAm*; do
      [ -f "$f" ] || continue
      python3 - "$f" <<'PY' || head -c 3000 "$f"
import json, sys
raw = open(sys.argv[1]).read()
body = json.loads(raw[raw.index(chr(10)) + 1:])
print("exception:", body.get("exception"), "asi:", body.get("asi"))
imgs = body.get("usedImages", [])
t = body["threads"][body.get("faultingThread", 0)]
for fr in t.get("frames", [])[:40]:
    img = imgs[fr["imageIndex"]].get("name", "?") if fr.get("imageIndex", -1) < len(imgs) else "?"
    print("  ", img, fr.get("symbol", hex(fr.get("imageOffset", 0))))
PY
      rm -f "$f"
    done
  elif [ "${DIAG:-}" = "$name" ]; then
    PID=$(grep com.rvn.licham <<< "$procs" | awk '{print $1}')
    echo "===MẪU LUỒNG CHÍNH: $name (pid $PID)==="
    [ -n "$PID" ] && [ "$PID" != "-" ] && sample "$PID" 2 2>/dev/null | grep -E "LichAm|Kotlin|kfun|SwiftUI" | head -40 || true
  fi
  sips -s format jpeg -s formatOptions 55 -Z 1000 "build/$name.png" --out "build/$name.jpg" >/dev/null
  echo "===SHOT $name==="
  base64 -i "build/$name.jpg" -b 2000
  echo "===END==="
}

# Lần mở đầu sau khi cài chậm (nạp font, khởi tạo core): mở trước một lần để ảnh đầu không trắng.
xcrun simctl launch "$DEV" com.rvn.licham >/dev/null; sleep 12
# App thoát lúc mở thì in lý do (Kotlin, Swift) để sửa từ nhật ký CI.
if ! xcrun simctl spawn "$DEV" launchctl list 2>/dev/null | grep -q com.rvn.licham; then
  echo "===APP KHÔNG CHẠY SAU KHI MỞ==="
  xcrun simctl spawn "$DEV" log show --last 3m --style compact --predicate 'process == "LichAm"' 2>/dev/null | grep -iE "exception|fatal|crash|abort|Uncaught|error" | head -60 || true
  for f in ~/Library/Logs/DiagnosticReports/LichAm*; do [ -f "$f" ] && head -c 6000 "$f"; done
fi
shot home-light light large 2026-12-09 10
shot home-dark dark large 2026-12-09 10
shot home-large light extra-extra-extra-large 2026-12-09 10
shot home-sotet light large 2027-01-31 9 sotet
shot home-tet light large 2027-02-06 9
shot home-bottom light large 2026-12-09 10 nenky
shot home-tet-dark dark large 2027-02-06 9
shot home-bottom-large light extra-extra-extra-large 2026-12-09 10 nenky
shot home-ask light large 2026-12-09 10 ask
shot home-ask-large light extra-extra-extra-large 2026-12-09 10 ask
shot home-tvn light large 2027-01-20 9 tuvinam
shot home-que light large 2026-12-09 10 que
shot home-que-ram dark large 2026-12-23 8 que
xshot home-gio light large 2026-12-28 8 -qa_events demo -qa_scroll gio
xshot home-upc light large 2026-12-09 10 -qa_events demo -qa_scroll upcoming
shot home-short light large 2026-12-09 10 shortcuts
shot home-short-large light extra-extra-extra-large 2026-12-09 10 shortcuts
shot home-guest light large 2026-12-09 10 guest
shot home-month light large 2026-12-09 10 "" open
shot home-month-dark dark large 2027-02-06 9 "" open
shot home-month-large light extra-extra-extra-large 2026-12-09 10 "" open
shot home-ram light large 2026-12-23 8 le
shot home-eve light large 2026-12-22 18 eve
shot home-sheet light large 2026-12-09 10 sheet
shot home-sheet-tet light large 2027-02-06 9 sheet
shot home-sheet-dark dark large 2026-12-23 8 sheet
shot home-greet light large 2026-11-20 10 greet
shot home-greet-tet light large 2027-02-06 9 greet
shot home-xuat light large 2027-02-06 9 xuat
shot home-xuat-dark dark large 2027-02-06 9 xuat
shot home-le-list light large 2026-12-23 8 le "" list
shot prayer-read light large 2026-12-23 8 le "" read
shot prayer-offer light large 2026-12-23 8 le "" offer
shot prayer-read-dark dark large 2026-12-23 8 le "" read
shot home-upcoming light large 2026-12-09 10 upcoming
shot home-chart light large 2026-12-09 10 chart
shot home-chart-dark dark large 2026-12-09 10 chart
shot home-chart-large light extra-extra-extra-large 2026-12-09 10 chart
shot detail-top light large 2026-12-09 10 "" "" "" open
shot detail-top-dark dark large 2026-12-09 10 "" "" "" open
shot detail-top-large light extra-extra-extra-large 2026-12-09 10 "" "" "" open
shot detail-hours light large 2026-12-09 10 "" "" "" open hours
shot detail-travel light large 2026-12-09 10 "" "" "" open travel
shot detail-lookup light large 2026-12-09 10 "" "" "" open lookup
shot detail-tet light large 2027-02-06 9 "" "" "" open
shot detail-ram-dark dark large 2026-12-23 8 "" "" "" open travel
xshot detail-age light large 2026-12-09 10 -qa_detail open -qa_birth 1990
xshot detail-age-compat light large 2026-12-09 10 -qa_detail open -qa_detail_scroll compat -qa_birth 1990
# Tiện ích, Xem ngày tốt
xshot tools light large 2026-12-09 10 -qa_tab 2
xshot tools-mid light large 2026-12-09 10 -qa_tab 2 -qa_hub sec:2
xshot tools-end light large 2026-12-09 10 -qa_tab 2 -qa_hub sec:5
xshot tools-search light large 2026-12-09 10 -qa_tab 2 -qa_hub "q:cưới"
xshot tools-dark dark large 2026-12-22 10 -qa_tab 2
xshot tools-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_hub sec:1
xshot tools-all-dark dark large 2026-12-09 10 -qa_tab 2 -qa_tools all -qa_hub sec:1
xshot pick-wedding light large 2026-12-09 10 -qa_tab 2 -qa_pick CUOI_HOI -qa_groom 1996 -qa_bride 1998
xshot pick-wedding-list light large 2026-12-09 10 -qa_tab 2 -qa_pick CUOI_HOI -qa_groom 1996 -qa_bride 1998 -qa_pick_scroll list
xshot pick-sheet light large 2026-12-09 10 -qa_tab 2 -qa_pick CUOI_HOI -qa_groom 1996 -qa_bride 1998 -qa_pick_sheet 2461395
xshot pick-month light large 2026-12-09 10 -qa_tab 2 -qa_pick KHAI_TRUONG -qa_birth 1990 -qa_full YES -qa_span m:3 -qa_pick_scroll spans
xshot home-abroad light large 2026-12-10 9 -qa_abroad YES -qa_scroll abroad
xshot home-ask-night light large 2026-12-10 22 -qa_scroll ask -qa_birth 1990
xshot pick-sheet-dark dark large 2026-12-09 10 -qa_tab 2 -qa_pick KHAI_TRUONG -qa_birth 1985 -qa_pick_sheet 2461397
xshot pick-slip light large 2026-12-09 10 -qa_tab 2 -qa_pick KHAI_TRUONG -qa_birth 1985 -qa_full 1 -qa_share_card slip
xshot pick-compare light large 2026-12-09 10 -qa_tab 2 -qa_pick CUOI_HOI -qa_groom 1996 -qa_bride 1998 -qa_full 1 -qa_pick_compare 1 -cmp_CUOI_HOI 2461395,2461402,2461409
xshot pick-family light large 2026-12-09 10 -qa_tab 2 -qa_pick CUOI_HOI -qa_groom 1996 -qa_bride 1998 -qa_full 1 -weddingJd 2461469 -weddingParents 1968,1970,0,1972 -qa_pick_scroll family
xshot pick-houseday light large 2026-12-09 10 -qa_tab 2 -qa_pick DONG_THO -qa_birth 1985 -qa_full 1 -houseJd_DONG_THO 2461402 -qa_pick_scroll house
xshot pick-years light large 2026-12-09 10 -qa_tab 2 -qa_pick CUOI_HOI -qa_groom 1996 -qa_bride 1998 -qa_pick_scroll years
xshot pick-house light large 2026-12-09 10 -qa_tab 2 -qa_pick DONG_THO -qa_birth 1985 -qa_pick_scroll houseyears
xshot pick-house-full light large 2026-12-09 10 -qa_tab 2 -qa_pick DONG_THO -qa_birth 1985 -qa_full 1 -qa_span 365
xshot pick-house-leader light large 2026-12-09 10 -qa_tab 2 -qa_pick DONG_THO -qa_birth 1982 -qa_full 1 -qa_pick_scroll houseyears
xshot pick-house-leader-top light large 2026-12-09 10 -qa_tab 2 -qa_pick DONG_THO -qa_birth 1982 -qa_full 1
xshot pick-travel-dark dark large 2026-12-09 10 -qa_tab 2 -qa_pick XUAT_HANH -qa_birth 1990
xshot pick-bep light large 2026-12-09 10 -qa_tab 2 -qa_pick DAT_BEP -qa_birth 1985
xshot pick-giuong light large 2026-12-09 10 -qa_tab 2 -qa_pick KE_GIUONG -qa_birth 1990 -qa_gender f -pick.bedPartner 1988
xshot pick-sangcat light large 2026-12-09 10 -qa_tab 2 -qa_pick SANG_CAT -pick.deceased 1940 -pick.leader 1968
xshot pick-star light large 2026-12-09 10 -qa_tab 2 -qa_pick CUNG_SAO_GIAI_HAN -qa_birth 1990 -qa_gender f
xshot pick-star-ask light large 2026-12-09 10 -qa_tab 2 -qa_pick CUNG_SAO_GIAI_HAN -qa_birth 1990
xshot pick-exam light large 2026-12-09 10 -qa_tab 2 -qa_pick THI_CU -qa_birth 2006 -pick.examDates 2461395,2461397
xshot pick-tet light large 2027-01-20 9 -qa_tab 2 -qa_pick XUAT_HANH -qa_birth 1990 -qa_pick_scroll special
xshot pick-travel-week light large 2026-12-09 10 -qa_tab 2 -qa_pick XUAT_HANH -qa_birth 1990 -qa_span 7 -qa_pick_scroll list
xshot pick-noage-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_pick KHAI_TRUONG
xshot events-empty light large 2026-12-09 10 -qa_tab 1
xshot events-demo light large 2026-12-09 10 -qa_tab 1 -qa_events demo
xshot events-dark dark large 2026-12-09 10 -qa_tab 1 -qa_events demo
xshot events-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 1 -qa_events demo
xshot event-detail light large 2026-12-09 10 -qa_tab 1 -qa_events demo -qa_event open
xshot event-add light large 2026-12-09 10 -qa_tab 1 -qa_add gio
xshot holiday-page light large 2026-12-09 10 -qa_tab 1 -qa_event holiday
xshot vk-list light large 2026-12-09 10 -qa_tab 2 -qa_vk demo -qa_events demo
xshot vk-list-dark dark large 2026-12-09 10 -qa_tab 2 -qa_vk demo
xshot vk-cat light large 2026-12-09 10 -qa_tab 2 -qa_vk cat:gia
xshot prayer-gio light large 2026-12-09 10 -qa_tab 1 -qa_events demo -qa_event open -qa_prayer gio
xshot prayer-fill light large 2026-12-09 10 -qa_tab 1 -qa_events demo -qa_event open -qa_prayer fill
xshot prayer-pray dark large 2026-12-09 10 -qa_tab 1 -qa_events demo -qa_event open -qa_prayer pray
xshot convert-solar light large 2026-12-09 10 -qa_tab 2 -qa_convert s -qa_events demo
xshot convert-lunar light large 2026-12-09 10 -qa_tab 2 -qa_convert l -qa_events demo
xshot convert-dark dark large 2026-12-09 10 -qa_tab 2 -qa_convert l
# Xem hướng hợp tuổi
xshot huong-form light large 2026-12-09 10 -qa_tab 2 -qa_huong nha
xshot huong-nha light large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1990 -qa_gender m -qa_family demo
xshot huong-nha-check light large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1990 -qa_gender m -qa_family demo -qa_house 2 -qa_huong_at check
xshot huong-plan light large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1990 -qa_gender m -qa_family demo -qa_house 2 -qa_plan demo -qa_huong_at plan
xshot huong-plan-dark dark large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1990 -qa_gender m -qa_family demo -qa_house 2 -qa_plan demo -qa_huong_at plan
xshot huong-fam light large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1990 -qa_gender m -qa_family demo -qa_huong_fam setup
xshot huong-fam-result light large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1990 -qa_gender m -qa_family demo -qa_huong_fam result
xshot huong-nha-dark dark large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1985 -qa_gender f -qa_house 0
xshot huong-nha-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_huong nha -qa_birth 1990 -qa_gender m
xshot huong-giuong-lock light large 2026-12-09 10 -qa_tab 2 -qa_huong giuong -qa_birth 1990 -qa_gender m -qa_family demo
xshot huong-giuong light large 2026-12-09 10 -qa_tab 2 -qa_huong giuong -qa_birth 1990 -qa_gender m -qa_family demo -qa_full 1 -qa_huong_at how
xshot huong-bep light large 2026-12-09 10 -qa_tab 2 -qa_huong bep -qa_birth 1990 -qa_gender m -qa_family demo -qa_full 1
xshot huong-blv-wall light large 2026-12-09 10 -qa_tab 2 -qa_huong blv -qa_birth 1990 -qa_gender m -qa_full 1 -qa_house 3 -qa_huong_at wall
xshot huong-bantho-year dark large 2026-12-09 10 -qa_tab 2 -qa_huong bantho -qa_birth 1966 -qa_gender m -qa_huong_at meaning
xshot loban-door light large 2026-12-09 10 -qa_tab 2 -qa_loban 1 -loban.tab 0 -loban.doorDim 0 -loban.door 81
xshot loban-bad light large 2026-12-09 10 -qa_tab 2 -qa_loban 1 -loban.tab 0 -loban.doorDim 1 -loban.doorH 198
xshot loban-altar dark large 2026-12-09 10 -qa_tab 2 -qa_loban 1 -loban.tab 2 -loban.dim 0 -loban.altarW 170
xshot loban-common light large 2026-12-09 10 -qa_tab 2 -qa_loban 1 -loban.tab 1 -loban.solidDim 0 -loban.solid 197 -qa_loban_at common
xshot loban-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_loban 1 -loban.tab 0 -loban.door 81
xshot tuoi-empty light large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m
xshot tuoi-pair light large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.wife 1992
xshot tuoi-years light large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.wife 1992 -qa_tuoi_at years
xshot tuoi-talk dark large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.wife 1992 -qa_tuoi_at talk
xshot tuoi-share light large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.wife 1992 -qa_tuoi_at talk -qa_share_card tuoi
xshot tuoi-sheet light large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.wife 1992 -qa_tuoi_sheet 2
xshot tuoi-bed light large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.wife 1992 -qa_tuoi_bed 1
xshot tuoi-biz light large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.business 1 -tuoi.bYear 1985 -tuoi.bMale 0
xshot tuoi-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_tuoi 1 -qa_birth 1989 -qa_gender m -tuoi.wife 1992
xshot xong-main light large 2026-12-09 10 -qa_tab 2 -qa_xong 1 -qa_birth 1989 -qa_gender m -qa_family demo
xshot xong-avoid light large 2026-12-09 10 -qa_tab 2 -qa_xong 1 -qa_birth 1989 -qa_gender m -qa_family demo -qa_xong_at avoid
xshot xong-time dark large 2026-12-09 10 -qa_tab 2 -qa_xong 1 -qa_birth 1989 -qa_gender m -qa_xong_at time -qa_xong_tips 1
xshot xong-guest light large 2026-12-09 10 -qa_tab 2 -qa_xong 1 -qa_birth 1989 -qa_gender m -qa_xong_guest 1996
xshot xong-band light large 2026-12-09 10 -qa_tab 2 -qa_xong 1 -qa_birth 1989 -qa_gender m -qa_xong_band 1
xshot xong-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_xong 1 -qa_birth 1989 -qa_gender m
xshot xong-empty light large 2026-12-09 10 -qa_tab 2 -qa_xong 1
xshot sotet-main light large 2026-12-09 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m
xshot sotet-don light large 2026-12-09 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m -qa_sotet_at s0
xshot sotet-share light large 2026-12-09 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m -qa_share_card tet
xshot sotet-chap light large 2027-01-30 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m -tetbook.done.2027 '(tao,taomo,baosai)' -qa_sotet_at s0
xshot sotet-tet dark large 2027-02-07 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m -tetbook.done.2027 '(tao,taomo,baosai,banhchung,tatnien,giaothua,mung1)'
xshot sotet-an dark large 2027-02-07 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m -qa_sotet_at s1
xshot sotet-abroad light large 2027-02-05 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m -qa_abroad 1 -tetbook.done.2027 '(tao,taomo,baosai,banhchung,tatnien)'
xshot sotet-hidden light large 2026-12-09 10 -qa_tab 2 -qa_sotet 1 -tetbook.hidden.2027 '(mohang,thantai)' -qa_sotet_at hidden
xshot sotet-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_sotet 1 -qa_birth 1989 -qa_gender m
xshot gq-rut light large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_gq_method 0 -qa_garden 3
xshot gq-keo light large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_gq_method 0 -qa_garden 3 -qa_gq_drawn 12
xshot gq-xu light large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_gq_method 1 -qa_garden 3 -qa_gq_sums 78968
xshot gq-rut-dark dark large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_gq_method 0 -qa_garden 6
xshot gq-res-rut light large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_garden 3 -qa_gq_open rut:12:2
xshot gq-res-xu dark large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_garden 3 -qa_gq_open xu:789687:1
xshot gq-garden light large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_garden 23 -qa_gq_sub garden
xshot gq-album light large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_garden 5 -qa_gq_sub album
xshot gq-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_gq 1 -qa_gq_method 1 -qa_garden 3 -qa_gq_sums 7896
xshot tuvi-main light large 2026-12-09 10 -qa_tab 2 -qa_tuvi 1 -qa_birth 1989 -qa_gender m
xshot tuvi-dark dark large 2026-12-09 14 -qa_tab 2 -qa_tuvi 1 -qa_birth 1962 -qa_gender f -qa_tuvi_day 2
xshot tuvi-empty light large 2026-12-09 10 -qa_tab 2 -qa_tuvi 1
xshot tuvi-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_tuvi 1 -qa_birth 1989 -qa_gender m
xshot tvn-main light large 2026-12-09 10 -qa_tab 2 -qa_tvn 1 -qa_birth 1989 -qa_gender m
xshot tvn-family light large 2026-12-09 10 -qa_tab 2 -qa_tvn 1 -qa_birth 1989 -qa_gender m -qa_family demo
xshot tvn-why dark large 2026-12-09 10 -qa_tab 2 -qa_tvn 1 -qa_birth 1990 -qa_gender f -qa_tvn_why 1 -qa_tvn_year 2026
xshot tvn-gender light large 2026-12-09 10 -qa_tab 2 -qa_tvn 1 -qa_birth 1989
xshot zd-main light large 2026-12-09 10 -qa_tab 2 -qa_zd 1 -qa_zd_date 1989-08-15 -qa_zd_tomorrow 0
xshot zd-cusp dark large 2026-12-09 20 -qa_tab 2 -qa_zd 1 -qa_zd_date 1990-04-20
xshot zd-grid light large 2026-12-09 10 -qa_tab 2 -qa_zd 1 -qa_zd_date 1989-08-15 -qa_zd_mode grid
xshot zd-compat light large 2026-12-09 10 -qa_tab 2 -qa_zd 1 -qa_zd_date 1989-08-15 -qa_zd_mode compat -qa_family demo
xshot zd-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_zd 1 -qa_zd_date 1989-08-15 -qa_zd_tomorrow 0
xshot zd-empty light large 2026-12-09 10 -qa_tab 2 -qa_zd 1 -qa_zd_date none
xshot ts-input light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_family demo
xshot ts-free light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990"
xshot ts-full light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_plus plus
xshot ts-pair dark large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_ts_pair "Trần Thị Lan|2|9|1992|thuong"
xshot ts-report light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_plus plus -qa_share_card report
xshot ts-pair-report light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_ts_pair "Trần Thị Lan|2|9|1992|thuong" -qa_plus plus -qa_share_card report
xshot ts-pair-full light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_ts_pair "Trần Thị Lan|2|9|1992|thuong" -qa_plus plus
xshot ts-card light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_share_card "Gửi kết quả"
xshot ts-pair-card light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_ts_pair "Trần Thị Lan|2|9|1992|thuong" -qa_share_card "Gửi ảnh"
xshot ts-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990"
xshot ts-core light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_plus plus -qa_ts_at core
xshot ts-chart dark large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_plus plus -qa_ts_at chart
xshot ts-pin light large 2026-12-09 10 -qa_tab 2 -qa_ts 1 -qa_ts_person "Nguyễn Văn An|15|4|1990" -qa_plus plus -qa_ts_at pin
xshot dt-home light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_saved 1
xshot dt-find light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen find
xshot dt-results light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen results
xshot dt-results-full dark large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen results -qa_plus plus
xshot dt-check light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen check -qa_dt_check "Nguyễn Minh Châu"
xshot dt-check-full light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen check -qa_dt_check "Trần Gia Bảo" -qa_plus plus
xshot dt-battu light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen battu -qa_plus plus -qa_dt_saved 1 -datten.born "2026-05-15 14:30"
xshot dt-battu-abroad dark large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen battu -qa_plus plus -datten.born "2026-07-02 09:15;z=Europe/Berlin"
xshot home-month-hl light large 2026-12-09 10 -qa_month open -month.highlight CUU_MANG
xshot home-month-hl-dark dark large 2026-12-09 10 -qa_month open -month.highlight XUAT_HANH
xshot dt-avoid light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen avoid
xshot dt-compare light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_saved 1 -qa_dt_screen compare -qa_plus plus
xshot dt-card light large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_saved 1 -qa_dt_screen compare -qa_plus plus -qa_share_card "Gửi ông bà bình chọn"
xshot dt-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_dt 1 -qa_datten seed -qa_dt_screen results
xshot ls-empty light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso empty
xshot ls-list light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed
xshot ls-new light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen new
xshot ls-free light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_intro 1 -qa_ls_screen chart:seed
xshot ls-full light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_read 1 -qa_plus plus -qa_ls_screen chart:seed
xshot ls-legacy light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_legacy 1 -qa_ls_screen legacy:seed
xshot ls-export light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen "chart:seed>export:seed"
xshot ls-export-dark dark large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen "chart:seed>export:seed"
xshot ls-ask light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_read 1 -qa_plus plus -qa_ls_screen chart:seed -qa_ls_scroll ask -laso.worries.seed "(cong_viec,tinh_cam=1)"
xshot ls-ask-free light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_intro 1 -qa_ls_screen chart:seed -qa_ls_scroll ask -laso.worries.seed "(tien_bac)"
xshot ls-grid light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen chart:seed:grid
xshot ls-guide light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_guide 1 -qa_ls_screen chart:seed:grid
xshot ls-grid-dark dark large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_year 1 -qa_ls_screen chart:seed:grid
xshot ls-story light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen 'chart:seed>story:seed:0'
xshot ls-locked light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen 'chart:seed>story:seed:2'
xshot ls-story-full light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_plus plus -qa_ls_screen 'chart:seed>story:seed:5'
xshot ls-year light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_plus plus -qa_ls_screen 'chart:seed>year:seed:2027'
xshot ls-year-free light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen 'chart:seed>year:seed:2028'
xshot ls-road light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_read 1 -qa_plus plus -qa_ls_scroll road -qa_ls_screen chart:seed
xshot ls-pair light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso family -qa_ls_read 1 -qa_plus plus -qa_ls_scroll pair -qa_ls_screen chart:seed
xshot ls-palace light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen 'chart:seed>palace:seed:-1'
xshot ls-palace-full light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_plus plus -qa_ls_screen 'chart:seed>palace:seed:4'
xshot ls-nohour light large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen chart:seed2
xshot ls-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_ls 1 -qa_laso seed -qa_ls_screen chart:seed
xshot tr-home light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1
xshot tr-daily light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_daily open
xshot tr-daily-dark dark large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_daily open
xshot tr-card light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_card m00
xshot tr-setup light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_open setup:untangle
xshot tr-pick light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_open pick:untangle
xshot tr-reveal light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_open reveal:1765300000000
xshot tr-result light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_open result:1765300000000
xshot tr-lean light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_open result:1762300000000
xshot tr-journal light large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_daily open -qa_tarot_journal daily
xshot tr-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_tarot 1 -qa_tarot_seed 1 -qa_tarot_daily open
xshot ns-empty light large 2026-12-09 10 -qa_tab 2 -qa_natal empty
xshot ns-cover light large 2026-12-09 10 -qa_tab 2 -qa_natal seed
xshot ns-cover-dark dark large 2026-12-09 10 -qa_tab 2 -qa_natal seed
xshot ns-keys light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_scroll themes
xshot ns-year light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_scroll year
xshot ns-invite light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_scroll invite
xshot ns-full-theme light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_plus plus -qa_natal_scroll themes
xshot ns-full-year light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_plus plus -qa_natal_scroll year
xshot ns-balance light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_plus plus -qa_natal_scroll balance
xshot ns-table light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_plus plus -qa_natal_open table -qa_natal_scroll deep
xshot ns-pair light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_pair lan
xshot ns-share-card light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_share_card "Chia sẻ ảnh bản đồ"
xshot ns-pair-card light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_pair lan -qa_share_card "Chia sẻ ảnh Hợp đôi"
xshot ns-share light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_scroll share
xshot ns-pair-dark dark large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_pair minh
xshot ns-pair-full light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_plus plus -qa_natal_pair lan -qa_natal_scroll pairpull
xshot ns-pair-deep light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_plus plus -qa_natal_pair lan -qa_natal_scroll pairdeep
xshot ns-time light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_plus plus -qa_natal_open time -qa_natal_scroll deep
xshot ns-chi light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_sel lan
xshot ns-unknown light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_sel minh
xshot ns-detail light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_detail b:moon
xshot ns-form light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_form edit
xshot ns-terms light large 2026-12-09 10 -qa_tab 2 -qa_natal seed -qa_natal_terms 1
xshot ns-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_natal seed
xshot th-empty light large 2026-12-09 10 -qa_tab 2 -qa_thay_demo empty
xshot th-chat light large 2026-12-09 10 -qa_tab 2 -qa_thay_demo chat
xshot th-dark dark large 2026-12-09 10 -qa_tab 2 -qa_thay_demo thinking
xshot th-error light large 2026-12-09 10 -qa_tab 2 -qa_thay_demo error
xshot th-memory light large 2026-12-09 10 -qa_tab 2 -qa_thay_demo chat -qa_thay_memory 1
xshot th-off light large 2026-12-09 10 -qa_tab 2 -qa_thay_demo off
xshot th-book light large 2026-12-09 10 -qa_tab 2 -qa_thay_demo chat -qa_thay_book demo
xshot th-book-card light large 2026-12-09 10 -qa_tab 2 -qa_thay_demo chat -qa_thay_book demo -qa_share_card thay
xshot th-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_thay_demo chat
xshot wg-light light large 2026-12-09 10 -qa_tab 2 -qa_widget 1
xshot wg-dark dark large 2027-02-06 9 -qa_tab 2 -qa_widget 1
xshot wg-ram light large 2026-12-24 15 -qa_tab 2 -qa_widget 1
xshot wg-event light large 2026-12-09 10 -qa_tab 2 -qa_widget 1 -qa_events demo
xshot wg-month light large 2026-12-09 10 -qa_tab 2 -qa_widget 2 -qa_events demo
xshot wg-month-dark dark large 2027-02-06 9 -qa_tab 2 -qa_widget 2
xshot wg-month-xl light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_widget 2
xshot wl-1 light large 2026-12-09 10 -qa_welcome 1
xshot wl-2 dark large 2026-12-09 10 -qa_welcome 1 -qa_welcome_step 1
xshot wl-3 light large 2026-12-09 10 -qa_welcome 1 -qa_welcome_step 2
xshot wl-large light extra-extra-extra-large 2026-12-09 10 -qa_welcome 1
xshot laban-measure light large 2026-12-09 10 -qa_tab 2 -qa_laban 1 -qa_heading 225 -qa_compass_tab measure
xshot laban-match light large 2026-12-09 10 -qa_tab 2 -qa_laban 1 -qa_heading 225 -qa_birth 1990 -qa_gender m
xshot laban-eight light large 2026-12-09 10 -qa_tab 2 -qa_laban 1 -qa_heading 100 -qa_birth 1990 -qa_gender m -qa_compass_at eight
xshot laban-travel dark large 2026-12-09 10 -qa_tab 2 -qa_laban 1 -qa_heading 90 -qa_compass_tab travel
xshot laban-noisy dark large 2026-12-09 10 -qa_tab 2 -qa_laban 1 -qa_heading 200 -qa_compass noisy -qa_compass_tab measure -qa_birth 1985 -qa_gender f
xshot laban-none light large 2026-12-09 10 -qa_tab 2 -qa_laban 1 -qa_compass none -qa_compass_tab measure
xshot laban-large light extra-extra-extra-large 2026-12-09 10 -qa_tab 2 -qa_laban 1 -qa_heading 225 -qa_birth 1990 -qa_gender m
xshot personal-guest light large 2026-12-09 10 -qa_tab 3
xshot personal light large 2026-12-09 10 -qa_tab 3 -qa_birth 1990 -qa_events demo -qa_family demo
xshot personal-dark dark large 2026-12-09 10 -qa_tab 3 -qa_birth 1966
xshot personal-edit light large 2026-12-09 10 -qa_tab 3 -qa_profile edit
xshot personal-data light large 2026-12-09 10 -qa_tab 3 -qa_profile data -qa_events demo
xshot personal-widget light large 2026-12-09 10 -qa_tab 3 -qa_profile widget
xshot personal-year light large 2026-12-09 10 -qa_tab 3 -qa_birth 1990 -qa_gender m -qa_profile year
xshot personal-yearcard light large 2026-12-09 10 -qa_tab 3 -qa_birth 1990 -qa_gender m
xshot personal-member light large 2026-12-09 10 -qa_tab 3 -qa_profile member
xshot plus-paywall light large 2026-12-11 10 -qa_tab 3 -qa_paywall general
xshot plus-paywall-dark dark extra-extra-extra-large 2026-12-11 10 -qa_tab 3 -qa_paywall general
xshot plus-thanks light large 2026-12-11 10 -qa_tab 3 -qa_paywall general -qa_thanks plus_nam
