USE tourism_crm;
START TRANSACTION;
INSERT INTO AppUser
  (username, password_hash, role, agent_id)
VALUES
  ('invalid-agent-user', 'synthetic-noncredential', 'Agent', NULL);
ROLLBACK;
