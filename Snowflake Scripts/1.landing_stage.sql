use role sysadmin
use warehouse cricket_wh

create database if not exists cricket_db;
create schema if not exists cricket_db.landing;
create schema if not exists cricket_db.clean;
create schema if not exists cricket_db.consumption;
create schema if not exists cricket_db.raw;


use schema cricket_db.landing;

-- json file format
create or replace file format json_format
 type = json
 null_if = ('\\n', 'null', '')
    strip_outer_array = true
    comment = 'Json File Format with outer stip array flag true'; 

-- Create an internal stage
create or replace stage cricket_db.landing.my_stage;

-- list the internal stage
list @cricket_db.landing.my_stage;CRICKET_DB.LANDING.MY_STAGE

list @my_stage/cricket_db/json/;


select 
        t.$1:meta::variant as meta, 
        t.$1:info::variant as info, 
        t.$1:innings::array as innings, 
        metadata$filename as file_name,
        metadata$file_row_number int,
        metadata$file_content_key text,
        metadata$file_last_modified stg_modified_ts
     from  @my_stage/cricket_db/json/1384401.json (file_format => 'json_format') t;



