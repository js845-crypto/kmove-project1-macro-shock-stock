"""회사별 주가 CSV 통합

한국거래소(KRX)에서 회사별로 2년 단위로 내려받은 주가 CSV를 하나로 합친다.
- 필요한 컬럼(일자, 종가, 시가, 고가, 저가)만 남기고 회사명을 붙인다
- 날짜는 YYYY-MM-DD로 통일, 회사·날짜 기준 중복 제거
- 회사별 건수와 시작·종료일을 출력해 통합 결과를 확인한다

폴더 구조 예시
    raw/stock/대한항공_2016_2018.csv
    raw/stock/대한항공_2018_2020.csv
    ...
"""
import csv
import os
import re
from datetime import datetime

RAW_DIR = os.path.join("raw", "stock")
OUT_PATH = os.path.join("output", "stock_price_merged.csv")

COMPANIES = ["대한항공", "신한지주", "SK하이닉스", "한화에어로스페이스"]
KEEP = {"일자": "날짜", "종가": "종가", "시가": "시가", "고가": "고가", "저가": "저가"}


def to_date(text):
    """'2016/07/01', '2016.07.01', '20160701' 같은 표기를 YYYY-MM-DD로 맞춘다."""
    digits = re.sub(r"[^0-9]", "", text)
    return datetime.strptime(digits[:8], "%Y%m%d").strftime("%Y-%m-%d")


def to_number(text):
    text = text.replace(",", "").strip()
    return float(text) if text not in ("", "-") else None


def read_krx_csv(path):
    # KRX 다운로드 파일은 cp949인 경우가 많아서 순서대로 시도
    for enc in ("utf-8-sig", "cp949"):
        try:
            with open(path, encoding=enc, newline="") as f:
                return list(csv.DictReader(f))
        except UnicodeDecodeError:
            continue
    raise ValueError(f"인코딩을 알 수 없음: {path}")


def main():
    rows = {}
    for name in sorted(os.listdir(RAW_DIR)):
        if not name.endswith(".csv"):
            continue
        company = next((c for c in COMPANIES if name.startswith(c)), None)
        if company is None:
            print("건너뜀:", name)
            continue
        for r in read_krx_csv(os.path.join(RAW_DIR, name)):
            date = to_date(r["일자"])
            key = (company, date)                  # 2년 단위 파일 경계에서 겹치는 날짜 제거
            rows[key] = {
                "날짜": date,
                "회사명": company,
                **{KEEP[k]: to_number(r[k]) for k in ("종가", "시가", "고가", "저가")},
            }

    merged = sorted(rows.values(), key=lambda r: (r["회사명"], r["날짜"]))
    missing = [r for r in merged if any(r[c] is None for c in ("종가", "시가", "고가", "저가"))]
    print(f"전체 {len(merged)}행, 결측 포함 {len(missing)}행")

    for company in COMPANIES:
        part = [r for r in merged if r["회사명"] == company]
        if part:
            print(f"{company}: {len(part)}건 ({part[0]['날짜']} ~ {part[-1]['날짜']})")

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=["날짜", "회사명", "종가", "시가", "고가", "저가"])
        w.writeheader()
        w.writerows(r for r in merged if r not in missing)
    print("저장:", OUT_PATH)


if __name__ == "__main__":
    main()
