"""Lấy ảnh chụp trình giả lập iOS từ nhật ký một lượt CI (iosApp/scripts/ci-screens.sh in ảnh dạng base64).

Dùng: python -I tools/ios/shots.py <mã lượt chạy> [thư mục ra, mặc định build/ios-shots]
Cần `gh` đã đăng nhập. Repo CI mặc định igramtopcom/licham-ios (bản xuất công khai); đổi bằng biến IOS_CI_REPO.
"""
import base64
import os
import re
import subprocess
import sys


def main() -> None:
    run = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join("build", "ios-shots")
    os.makedirs(out, exist_ok=True)
    log = subprocess.run(
        ["gh", "run", "view", run, "--repo", os.environ.get("IOS_CI_REPO", "igramtopcom/licham-ios"), "--log"],
        check=True, capture_output=True, text=True, encoding="utf-8",
    ).stdout
    name, buf = None, []
    for line in log.splitlines():
        # Mỗi dòng nhật ký: "<job>\t<bước>\t<giờ ISO> <nội dung>".
        text = re.sub(r"^.*?\d{4}-\d\d-\d\dT[\d:.]+Z ", "", line)
        m = re.match(r"===SHOT (\S+)===", text)
        if m:
            name, buf = m.group(1), []
        elif text.startswith("===END===") and name:
            path = os.path.join(out, name + ".jpg")
            with open(path, "wb") as f:
                f.write(base64.b64decode("".join(buf)))
            print(path)
            name = None
        elif name:
            buf.append(text.strip())


if __name__ == "__main__":
    main()
