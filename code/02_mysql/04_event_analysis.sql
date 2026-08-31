-- 충격 전후(-3 ~ +3거래일) 회사별 주가 반응
-- 평균 변동률: 방향(오르는지 내리는지)
-- 평균 절대 변동률: 크기(얼마나 크게 움직이는지)
USE project_stock;

-- 1) 환율 충격
SELECT CASE WHEN e.충격일변동률 > 0 THEN '급등' ELSE '급락' END AS 방향,
       s.회사명,
       CAST(e.시점구분 AS SIGNED)          AS 시점,
       COUNT(*)                            AS 표본수,
       ROUND(AVG(s.변동률), 2)             AS 평균변동률,
       ROUND(AVG(ABS(s.변동률)), 2)        AS 평균절대변동률
FROM fx_event e
JOIN stock_price s ON s.날짜 = e.실제날짜
GROUP BY 방향, s.회사명, 시점
ORDER BY 방향, s.회사명, 시점;

-- 2) 유가 충격
SELECT CASE WHEN e.충격일변동률 > 0 THEN '급등' ELSE '급락' END AS 방향,
       s.회사명,
       CAST(e.시점구분 AS SIGNED)          AS 시점,
       COUNT(*)                            AS 표본수,
       ROUND(AVG(s.변동률), 2)             AS 평균변동률,
       ROUND(AVG(ABS(s.변동률)), 2)        AS 평균절대변동률
FROM oil_event e
JOIN stock_price s ON s.날짜 = e.실제날짜
GROUP BY 방향, s.회사명, 시점
ORDER BY 방향, s.회사명, 시점;

-- 3) 환율 vs 유가: 회사별 평균 절대 변동률 (전후 7거래일 전체)
SELECT s.회사명,
       ROUND(AVG(CASE WHEN x.지표 = '환율' THEN ABS(s.변동률) END), 2) AS 환율충격_평균절대변동률,
       ROUND(AVG(CASE WHEN x.지표 = '유가' THEN ABS(s.변동률) END), 2) AS 유가충격_평균절대변동률
FROM (
    SELECT '환율' AS 지표, 실제날짜 FROM fx_event
    UNION ALL
    SELECT '유가', 실제날짜 FROM oil_event
) x
JOIN stock_price s ON s.날짜 = x.실제날짜
GROUP BY s.회사명;

-- 4) Power BI용 뷰: 이벤트 × 회사 단위로 펼친 표
CREATE OR REPLACE VIEW v_fx_event_stock AS
SELECT e.충격일자, e.충격일변동률,
       CASE WHEN e.충격일변동률 > 0 THEN '급등' ELSE '급락' END AS 변동유형,
       CAST(e.시점구분 AS SIGNED) AS 시점구분, e.실제날짜, s.회사명,
       s.변동률 AS 주가변동률, ABS(s.변동률) AS 절대주가변동률
FROM fx_event e
JOIN stock_price s ON s.날짜 = e.실제날짜;

CREATE OR REPLACE VIEW v_oil_event_stock AS
SELECT e.충격일자, e.충격일변동률,
       CASE WHEN e.충격일변동률 > 0 THEN '급등' ELSE '급락' END AS 변동유형,
       CAST(e.시점구분 AS SIGNED) AS 시점구분, e.실제날짜, s.회사명,
       s.변동률 AS 주가변동률, ABS(s.변동률) AS 절대주가변동률
FROM oil_event e
JOIN stock_price s ON s.날짜 = e.실제날짜;
