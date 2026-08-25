"""거시지표 4종을 날짜 기준 한 테이블(macro_data)로 합친다

입력 (모두 날짜,값 2열 CSV로 저장해 둔 상태)
    raw/macro/usd_krw.csv     원/달러 환율 (한국은행 ECOS, 일별)
    raw/macro/base_rate.csv   한국은행 기준금리 (ECOS, 변경일 기준)
    raw/macro/oil_dubai.csv   두바이유 ($/배럴, 네이버증권에서 받은 일별 시세)
    raw/macro/cpi.csv         소비자물가지수 (KOSIS, 월별 YYYY-MM)

처리
- 기준 날짜는 환율이 있는 날(국내 영업일)
- 금리는 마지막 변경값을 이어 붙이고, CPI는 해당 월 값을 그 달 모든 날짜에 채운다
- 유가는 해외 시장이라 국내 영업일과 안 맞는 날이 있어 직전 값으로 채우지 않고 비워 둔다
- 변동률(%) = (오늘 값 - 이전 값) / 이전 값 * 100
"""
import calendar
import csv
import os
import re
from datetime import date, datetime

RAW = os.path.join("raw", "macro")
OUT = os.path.join("output", "macro_data.csv")


def norm_date(text):
    d = re.sub(r"[^0-9]", "", text)
    return datetime.strptime(d[:8], "%Y%m%d").strftime("%Y-%m-%d")


def read_series(name, monthly=False):
    path = os.path.join(RAW, name)
    with open(path, encoding="utf-8-sig", newline="") as f:
        reader = csv.reader(f)
        next(reader)                                    # 헤더
        out = {}
        for row in reader:
            if len(row) < 2 or not row[1].strip():
                continue
            key = re.sub(r"[^0-9]", "", row[0])[:6] if monthly else norm_date(row[0])
            out[key] = float(row[1].replace(",", ""))
    return out


def month_days(ym):
    y, m = int(ym[:4]), int(ym[4:6])
    return [date(y, m, d).isoformat() for d in range(1, calendar.monthrange(y, m)[1] + 1)]


def pct(cur, prev):
    if cur is None or prev in (None, 0):
        return None
    return round((cur - prev) / prev * 100, 2)


def main():
    fx = read_series("usd_krw.csv")
    rate_changes = read_series("base_rate.csv")
    oil = read_series("oil_dubai.csv")
    cpi_month = read_series("cpi.csv", monthly=True)

    cpi = {d: v for ym, v in cpi_month.items() for d in month_days(ym)}

    changes = sorted(rate_changes.items())              # (변경일, 금리)
    i, last_rate = 0, None
    rows = []
    prev = {"환율": None, "금리": None, "유가": None, "물가": None}
    for d in sorted(fx):
        while i < len(changes) and changes[i][0] <= d:  # d 이전의 마지막 변경값
            last_rate = changes[i][1]
            i += 1
        cur = {"환율": fx[d], "금리": last_rate, "유가": oil.get(d), "물가": cpi.get(d)}
        rows.append({
            "날짜": d,
            "환율": cur["환율"], "환율변동률": pct(cur["환율"], prev["환율"]),
            "금리": cur["금리"], "금리변동률": pct(cur["금리"], prev["금리"]),
            "유가": cur["유가"], "유가변동률": pct(cur["유가"], prev["유가"]),
            "물가": cur["물가"], "물가변동률": pct(cur["물가"], prev["물가"]),
        })
        for k, v in cur.items():
            if v is not None:
                prev[k] = v

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader()
        w.writerows(rows)
    print(f"macro_data {len(rows)}행 저장 ({rows[0]['날짜']} ~ {rows[-1]['날짜']})")


if __name__ == "__main__":
    main()
