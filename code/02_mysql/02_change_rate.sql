-- 회사별 일간 변동률 계산
-- 변동률(%) = (오늘 종가 - 전 거래일 종가) / 전 거래일 종가 * 100
USE project_stock;

UPDATE stock_price s
JOIN (
    SELECT 날짜, 회사명,
           ROUND((종가 - LAG(종가) OVER (PARTITION BY 회사명 ORDER BY 날짜))
                 / LAG(종가) OVER (PARTITION BY 회사명 ORDER BY 날짜) * 100, 2) AS 변동률
    FROM stock_price
) t ON s.날짜 = t.날짜 AND s.회사명 = t.회사명
SET s.변동률 = t.변동률;

-- 확인: 회사별 건수, 기간, 첫날(NULL) 개수
SELECT 회사명,
       COUNT(*)              AS 거래일수,
       MIN(날짜)             AS 시작일,
       MAX(날짜)             AS 종료일,
       SUM(변동률 IS NULL)   AS 변동률_NULL,
       ROUND(AVG(ABS(변동률)), 2) AS 평균_절대변동률
FROM stock_price
GROUP BY 회사명;
