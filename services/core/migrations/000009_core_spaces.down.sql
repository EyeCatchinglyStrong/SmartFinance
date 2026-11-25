-- 000009_core_spaces.down.sql
DROP TABLE IF EXISTS core.space_settlements;
DROP TRIGGER IF EXISTS trg_check_space_expense_shares_sum ON core.space_expense_shares;
DROP FUNCTION IF EXISTS core.check_space_expense_shares_sum();
DROP TABLE IF EXISTS core.space_expense_shares;
DROP TABLE IF EXISTS core.space_expenses;
DROP TABLE IF EXISTS core.space_members;
DROP TABLE IF EXISTS core.spaces;
