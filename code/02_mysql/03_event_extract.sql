-- 충격 이벤트 추출과 전후 3거래일 매핑
-- 기준: 환율 일간 변동률 ±1.5% 이상, 유가(두바이유) ±10% 이상
--       (전체 관측일의 약 1% 수준만 남도록 정한 값)
-- 시점 계산은 달력 날짜가 아니라 '국내 주식 거래일' 순번으로 한다.
USE project_stock;

-- 0) 기준값별 후보 수 확인 (기준을 정할 때 사용)
SELECT '환율 ±1.5%' AS 기준,
       SUM(ABS(환율변동률) >= 1.5)                                  AS 이벤트수,
       ROUND(SUM(ABS(환율변동률) >= 1.5) / COUNT(환율변동률) * 100, 2) AS 비율
FROM macro_data
UNION ALL
SELECT '유가 ±10%',
       SUM(ABS(유가변동률) >= 10),
       ROUND(SUM(ABS(유가변동률) >= 10) / COUNT(유가변동률) * 100, 2)
FROM macro_data;

-- 1) 환율 이벤트
INSERT INTO fx_event (충격일자, 충격일변동률, 시점구분, 실제날짜)
WITH trading_day AS (          -- 주식 거래일에 순번 부여
    SELECT 날짜, ROW_NUMBER() OVER (ORDER BY 날짜) AS rn
    FROM (SELECT DISTINCT 날짜 FROM stock_price) d
),
shock AS (                      -- 거래일과 겹치는 충격일만
    SELECT m.날짜 AS 충격일자, m.환율변동률 AS 충격일변동률, t.rn
    FROM macro_data m
    JOIN trading_day t ON t.날짜 = m.날짜
    WHERE ABS(m.환율변동률) >= 1.5
),
offsets AS (
    SELECT -3 AS k UNION ALL SELECT -2 UNION ALL SELECT -1 UNION ALL SELECT 0
    UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
)
SELECT s.충격일자, s.충격일변동률, CAST(o.k AS CHAR), t.날짜
FROM shock s
CROSS JOIN offsets o
JOIN trading_day t ON t.rn = s.rn + o.k;

-- 2) 유가 이벤트 (해외 시세라 국내 휴장일에 걸린 충격은 JOIN에서 빠진다)
INSERT INTO oil_event (충격일자, 충격일변동률, 시점구분, 실제날짜)
WITH trading_day AS (
    SELECT 날짜, ROW_NUMBER() OVER (ORDER BY 날짜) AS rn
    FROM (SELECT DISTINCT 날짜 FROM stock_price) d
),
shock AS (
    SELECT m.날짜 AS 충격일자, m.유가변동률 AS 충격일변동률, t.rn
    FROM macro_data m
    JOIN trading_day t ON t.날짜 = m.날짜
    WHERE ABS(m.유가변동률) >= 10
),
offsets AS (
    SELECT -3 AS k UNION ALL SELECT -2 UNION ALL SELECT -1 UNION ALL SELECT 0
    UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3
)
SELECT s.충격일자, s.충격일변동률, CAST(o.k AS CHAR), t.날짜
FROM shock s
CROSS JOIN offsets o
JOIN trading_day t ON t.rn = s.rn + o.k;

-- 3) 이벤트 수 확인 (급등 / 급락)
SELECT '환율' AS 지표,
       COUNT(DISTINCT 충격일자) AS 전체,
       COUNT(DISTINCT CASE WHEN 충격일변동률 > 0 THEN 충격일자 END) AS 급등,
       COUNT(DISTINCT CASE WHEN 충격일변동률 < 0 THEN 충격일자 END) AS 급락
FROM fx_event
UNION ALL
SELECT '유가',
       COUNT(DISTINCT 충격일자),
       COUNT(DISTINCT CASE WHEN 충격일변동률 > 0 THEN 충격일자 END),
       COUNT(DISTINCT CASE WHEN 충격일변동률 < 0 THEN 충격일자 END)
FROM oil_event;
