"""통합 CSV를 MySQL(project_stock)에 적재

비밀번호는 코드에 쓰지 않고 환경변수로 받는다.
    set MYSQL_PASSWORD=...   (Windows)
    export MYSQL_PASSWORD=... (macOS/Linux)
"""
import csv
import os

import pymysql

conn = pymysql.connect(
    host=os.getenv("MYSQL_HOST", "localhost"),
    user=os.getenv("MYSQL_USER", "root"),
    password=os.getenv("MYSQL_PASSWORD", ""),
    database="project_stock",
    charset="utf8mb4",
)


def load(path, table, columns):
    with open(path, encoding="utf-8-sig", newline="") as f:
        rows = [[(r[c] if r[c] != "" else None) for c in columns] for r in csv.DictReader(f)]
    placeholders = ", ".join(["%s"] * len(columns))
    sql = f"INSERT INTO {table} ({', '.join(columns)}) VALUES ({placeholders})"
    with conn.cursor() as cur:
        cur.executemany(sql, rows)
    conn.commit()
    print(f"{table}: {len(rows)}행 적재")


try:
    load("output/stock_price_merged.csv", "stock_price", ["날짜", "회사명", "종가", "시가", "고가", "저가"])
    load("output/macro_data.csv", "macro_data",
         ["날짜", "환율", "환율변동률", "금리", "금리변동률", "유가", "유가변동률", "물가", "물가변동률"])
finally:
    conn.close()
