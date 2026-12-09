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
xcrun simctl boot "$DEV" || true
xcrun simctl bootstatus "$DEV" -b
xcrun simctl install "$DEV" "$APP"

shot() { # tên, giao diện (light/dark), cỡ chữ, ngày, giờ, [cuộn tới], [lịch tháng: open], [bài khấn: list/read/offer], [chi tiết: open], [chi tiết cuộn tới]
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

# Lần mở đầu sau khi cài chậm (nạp font, khởi tạo core): mở trước một lần để ảnh đầu không trắng.
xcrun simctl launch "$DEV" com.rvn.licham >/dev/null; sleep 12
shot home-light light large 2026-12-09 10
shot home-dark dark large 2026-12-09 10
shot home-large light extra-extra-extra-large 2026-12-09 10
shot home-tet light large 2027-02-06 9
shot home-bottom light large 2026-12-09 10 nenky
shot home-tet-dark dark large 2027-02-06 9
shot home-bottom-large light extra-extra-extra-large 2026-12-09 10 nenky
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
