
# 🏏 Cricket Match Data Pipeline – Snowflake ELT

This project is a complete end-to-end ELT pipeline built on **Snowflake**, designed to process and transform raw JSON cricket match data into clean, query-ready tables. It covers everything from file ingestion to raw data parsing, dimensional modeling, and automated fact table population — all using native Snowflake features like **Streams** and **Tasks**.

---

## 🚀 What This Project Does

- Takes **semi-structured JSON** match files (with nested arrays/objects)
- Ingests them into a raw table using a scheduled `COPY INTO` task
- Parses and flattens the data into **cleaned match, player, and delivery tables**
- Builds **dimension tables** like teams, players, venues, and dates
- Populates two **fact tables**: `match_fact` and `delivery_fact`
- Uses **Streams and Tasks** to automate the entire pipeline
- Designed with **modularity, performance, and incremental loading** in mind

---

## 🧱 Layer Breakdown

### 1. Landing & Raw Layer
- Files land in a **Snowflake internal stage**
- JSON format uses `strip_outer_array = true` for easier parsing
- A scheduled task runs every 5 minutes to load files into `match_raw_tbl`
- We store full JSON structure + Snowflake’s `METADATA$` columns for traceability

### 2. Clean Layer
- Three streams track changes from the raw table:
  - Match stream → `match_detail_cleaned`
  - Player stream → `player_clean_tbl`
  - Delivery stream → `delivery_clean_tbl`
- All transformations are handled via SQL with `LATERAL FLATTEN`
- Clean tables normalize nested JSON arrays like teams, players, overs, and deliveries

### 3. Consumption Layer (Star Schema)
- Fact tables:
  - `match_fact`: core stats like scores, overs, wickets, outcomes
  - `delivery_fact`: granular info about each ball bowled
- Dimension tables:
  - `team_dim`, `player_dim`, `venue_dim`, `date_dim`, etc.
- Only new records are inserted using anti-join logic (`LEFT JOIN WHERE IS NULL`)

---

## 🔄 Automation Using Streams + Tasks

- **Streams** monitor new inserts in the raw table
- **Tasks** are chained and conditional, ensuring only new data is processed
- Task dependency flow looks like this:

```text
@my_stage (JSON files)
  → match_raw_tbl
    → match_detail_cleaned
      → player_clean_tbl
        → delivery_clean_tbl
          → dim tables (team, player, venue)
            → match_fact → delivery_fact
```

- Each task checks if its corresponding stream has data before running:
  ```sql
  WHEN SYSTEM$STREAM_HAS_DATA('cricket_db.raw.for_match_stream')
  ```

---

## 🧪 Data Integrity

- Clean tables use `NOT NULL`, data types, and case logic to handle edge cases
- Dimensional tables use `DISTINCT`, `GROUP BY`, and `MINUS` to prevent duplicates
- Fact tables are populated only if a match_id doesn’t already exist

---

## 📐 ER Diagram

The final schema follows a star model:

- Central **match_fact** and **delivery_fact**
- Linked to dimension tables like `team_dim`, `venue_dim`, `player_dim`, `date_dim`, etc.

You can visualize the structure using **dbdiagram.io** or tools like **dbt docs**.

---

## 🔧 Extending the Project

Here’s what you could add if you want to take this further:

- Add **unit tests** for each transformation step (e.g. with **dbt** or **Great Expectations**)
- Add **Airflow DAGs** with `TaskGroup` for each pipeline phase
- Push the logic into **dbt models** to modularize the codebase
- Set up **Slack/email alerts** for failed or skipped task runs
- Integrate **Power BI** or **Streamlit** for visualization

---

## 💡 What I Learned

This project helped me explore how Snowflake can be used as a full ELT engine without needing Spark or heavy orchestration tools. I got hands-on experience with:

- Flattening deeply nested JSON
- Designing star schemas from semi-structured data
- Automating pipelines using Snowflake-native features
- Thinking incrementally and building for reusability

---

## 📎 Optional Enhancements

If you’re using Git or sharing this project:

- Add `schema.sql` or `.dbml` files to `/docs` for your ERD
- Version the project with `snowflake-cli` or `Terraform`
- Create a `requirements.txt` or `environment.yml` if extending with dbt or Airflow

---

## 📝 Final Notes

Everything runs 100% inside Snowflake — no external scripts or tools are required to get from JSON to analytical tables. That said, the project is flexible and can easily integrate with dbt or orchestration tools like Airflow if you prefer.

Let me know if you'd like:
- A GitHub folder template for organizing this
- A dbt starter version of this project
- Airflow DAGs that mimic this logic using TaskGroups
