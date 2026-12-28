-- 00_diagnostic.sql -- Executer dans SQL*Plus ou SQLcl.
SET LINESIZE 180
SET PAGESIZE 100
SET SERVEROUTPUT ON
PROMPT ===== CONNEXION ORACLE =====
SELECT USER AS compte, SYS_CONTEXT('USERENV','CON_NAME') AS conteneur,
       SYS_CONTEXT('USERENV','DB_NAME') AS base FROM dual;
PROMPT ===== VERSION =====
SELECT product, version, status FROM PRODUCT_COMPONENT_VERSION;
PROMPT ===== TABLESPACE PAR DEFAUT =====
SELECT username, default_tablespace, temporary_tablespace FROM USER_USERS;
PROMPT ===== QUOTAS ACCESSIBLES =====
SELECT tablespace_name, bytes, max_bytes FROM USER_TS_QUOTAS;
PROMPT ===== PRIVILEGES SYSTEME =====
SELECT privilege FROM SESSION_PRIVS ORDER BY privilege;
