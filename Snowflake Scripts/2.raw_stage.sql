-- lets create a table inside the raw layer
create or replace transient table cricket_db.raw.match_raw_tbl (
    meta object not null,
    info variant not null, 
    innings ARRAY not null,
    stage_file_name text not null,
    stage_file_row_number int not null,
    stage_file_hashkey text not null,
    stage_modified_ts timestamp not null
)
comment = 'This is raw table to store all the json data file with root elements extracted'
;

-- we have total JSON files.CRICKET_DB.LANDING.MY_STAGECRICKET_DB.LANDING.MY_STAGE
copy into cricket_db.raw.match_raw_tbl from 
    (
    select 
        t.$1:meta::object as meta, 
        t.$1:info::variant as info, 
        t.$1:innings::array as innings, 
        --
        metadata$filename,
        metadata$file_row_number,
        metadata$file_content_key,
        metadata$file_last_modified
    from @cricket_db.landing.my_stage/cricket_db/json (file_format => 'cricket_db.landing.json_format') t
    )
    on_error = continue;

SELECT * FROM match_raw_tbl LIMIT 10;
    