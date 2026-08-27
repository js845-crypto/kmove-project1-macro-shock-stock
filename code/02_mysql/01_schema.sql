-- 프로젝트 DB: project_stock
-- 기획서의 테이블 명세서 기준 (주가 / 거시지표 / 환율충격 / 유가충격)

CREATE DATABASE IF NOT EXISTS project_stock DEFAULT CHARACTER SET utf8mb4;
USE project_stock;

DROP TABLE IF EXISTS fx_event;
DROP TABLE IF EXISTS oil_event;
DROP TABLE IF EXISTS stock_price;
DROP TABLE IF EXISTS macro_data;

-- 1. 회사 주가 (사실 테이블)
CREATE TABLE stock_price (
    날짜    DATE          NOT NULL,
    회사명  VARCHAR(30)   NOT NULL,
    종가    DECIMAL(15,2),
    시가    DECIMAL(15,2),
    고가    DECIMAL(15,2),
    저가    DECIMAL(15,2),
    변동률  DECIMAL(7,2)  COMMENT '전 거래일 대비 종가 변동률(%)',
    PRIMARY KEY (날짜, 회사명)
);

-- 2. 거시지표 (날짜별 환율·금리·유가·물가와 각 변동률)
CREATE TABLE macro_data (
    날짜        DATE NOT NULL PRIMARY KEY,
    환율        DECIMAL(10,2),
    환율변동률  DECIMAL(5,2),
    금리        DECIMAL(5,2),
    금리변동률  DECIMAL(5,2),
    유가        DECIMAL(10,2),
    유가변동률  DECIMAL(5,2),
    물가        DECIMAL(10,3),
    물가변동률  DECIMAL(5,2)
);

-- 3. 환율 충격 (±1.5% 이상) 이벤트와 전후 3거래일
CREATE TABLE fx_event (
    충격일자      DATE         NOT NULL,
    충격일변동률  DECIMAL(15,2) NOT NULL,
    시점구분      VARCHAR(10)  NOT NULL COMMENT '-3 ~ +3',
    실제날짜      DATE         NOT NULL,
    PRIMARY KEY (충격일자, 시점구분)
);

-- 4. 유가 충격 (±10% 이상) 이벤트와 전후 3거래일
CREATE TABLE oil_event (
    충격일자      DATE         NOT NULL,
    충격일변동률  DECIMAL(15,2) NOT NULL,
    시점구분      VARCHAR(10)  NOT NULL COMMENT '-3 ~ +3',
    실제날짜      DATE         NOT NULL,
    PRIMARY KEY (충격일자, 시점구분)
);
