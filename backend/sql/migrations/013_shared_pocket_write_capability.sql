-- base-service database: register the explicit grant; never auto-upgrade existing roles.
INSERT INTO auth_capabilities (code, resource, action, description)
SELECT 'transactions:write', 'transactions', 'write',
       'Enter and modify the caller''s transactions in a shared pocket'
WHERE NOT EXISTS (
    SELECT 1 FROM auth_capabilities WHERE code = 'transactions:write' AND deleted = 0
);
