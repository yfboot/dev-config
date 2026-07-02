-- =====================================================
-- 02_创建业务用户并授权
-- =====================================================

-- 创建用户 your_name，默认表空间 your_tablespace_name
CREATE USER your_name IDENTIFIED BY your_pwd
  DEFAULT TABLESPACE your_tablespace_name
  TEMPORARY TABLESPACE TEMP
  QUOTA UNLIMITED ON your_tablespace_name;

-- 授予常用权限
GRANT
  CONNECT,                -- 基本连接
  RESOURCE,               -- 创建表、索引、序列等
  CREATE VIEW,
  CREATE SYNONYM,
  CREATE SEQUENCE,
  CREATE PROCEDURE,
  CREATE TRIGGER
TO your_name;

-- 如需授予创建物化视图、类型等可追加：
-- GRANT CREATE MATERIALIZED VIEW, CREATE TYPE TO your_name;

COMMIT;