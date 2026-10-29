-- Tourism CRM portfolio edition - clean installation entry point.
-- WARNING: this intentionally drops and recreates only the `tourism_crm` database.
-- Run from the repository root so these relative SOURCE paths resolve correctly.

SOURCE sql/00_database.sql;
SOURCE sql/01_schema.sql;
SOURCE sql/02_functions.sql;
SOURCE sql/03_triggers.sql;
SOURCE sql/04_views.sql;
SOURCE sql/05_seed.sql;
