-- Verify the FINANCIAL inventory-risk objects and Gemini 3.7 Select AI profile.
-- Run as FINANCIAL after the demo schema/data scripts and profile setup.

set verify off echo off feedback on pagesize 100 linesize 180 trimspool on
set serveroutput on size unlimited
whenever sqlerror exit sql.sqlcode rollback

prompt === Connection ===
select sys_context('USERENV', 'SESSION_USER') as session_user,
       sys_context('USERENV', 'CURRENT_SCHEMA') as current_schema
  from dual;

declare
    l_count number;
begin
    if sys_context('USERENV', 'SESSION_USER') <> 'FINANCIAL' then
        raise_application_error(-20001, 'Connect as FINANCIAL before running this verification.');
    end if;

    select count(*)
      into l_count
      from user_tables
     where table_name = 'SC_INVENTORY_RISK_SUMMARY';

    if l_count = 0 then
        raise_application_error(
            -20002,
            'FINANCIAL.SC_INVENTORY_RISK_SUMMARY is missing. Run ' ||
            'sql/setup_inventory_risk_demo_schema.sql and ' ||
            'sql/seed_inventory_risk_demo_data.sql as FINANCIAL first.'
        );
    end if;

    select count(*)
      into l_count
      from user_cloud_ai_profile_attributes
     where profile_name = 'PAULPARK_SUPPLY_CHAIN_DEMO'
       and attribute_name = 'model'
       and attribute_value = 'gemini-3.7-flash';

    if l_count = 0 then
        raise_application_error(
            -20003,
            'Profile PAULPARK_SUPPLY_CHAIN_DEMO is not configured for gemini-3.7-flash. ' ||
            'Apply the Gemini 3.7 profile update, then rerun this verification.'
        );
    end if;
end;
/

prompt === Gemini profile provider/model ===
column attribute_name format a24
column attribute_value format a80
select attribute_name, attribute_value
  from user_cloud_ai_profile_attributes
 where profile_name = 'PAULPARK_SUPPLY_CHAIN_DEMO'
   and attribute_name in ('provider', 'model', 'max_tokens')
 order by attribute_name;

prompt === Available inventory-risk data periods ===
select distinct quarter_label
  from financial.sc_inventory_risk_summary
 order by quarter_label;

prompt === Generated SQL for the stockout-risk question ===
select dbms_cloud_ai.generate(
           prompt       => 'List SKUs with risk of stock outages, highest risk first.',
           profile_name => 'PAULPARK_SUPPLY_CHAIN_DEMO',
           action       => 'showsql'
       ) as generated_sql
  from dual;

prompt Review the generated SELECT before executing it.
