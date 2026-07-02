-- =====================================================
-- 01_创建表空间脚本
-- =====================================================

CREATE TABLESPACE your_tablespace_name
    DATAFILE 'your_tablespace_name.dbf'
    SIZE 100M
    AUTOEXTEND ON NEXT 10M
    MAXSIZE 500M
    EXTENT MANAGEMENT LOCAL
    SEGMENT SPACE MANAGEMENT AUTO;