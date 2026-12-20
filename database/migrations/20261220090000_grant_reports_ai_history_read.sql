-- +goose Up
-- AI inference read access. Reports API needs these joins to construct
-- ingredient-usage history from completed sales and recipe definitions.
DO $$ BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'reports_app') THEN
        GRANT SELECT ON sale_items, recipe_components, menu_items, branches TO reports_app;
    END IF;
END $$;

-- +goose Down
REVOKE SELECT ON sale_items, recipe_components, menu_items, branches FROM reports_app;
