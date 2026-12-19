CREATE INDEX IF NOT EXISTS idx_snippets_status_updated_at
    ON snippets (snippet_status, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_snippets_created_by_id
    ON snippets (created_by_id);

CREATE INDEX IF NOT EXISTS idx_snippets_reviewed_by_id
    ON snippets (reviewed_by_id);

CREATE INDEX IF NOT EXISTS idx_folders_user_created_at
    ON folders (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_snippet_stars_user_starred_at
    ON snippet_stars (user_id, starred_at DESC);

CREATE INDEX IF NOT EXISTS idx_snippet_stars_snippet_id
    ON snippet_stars (snippet_id);

CREATE INDEX IF NOT EXISTS idx_snippet_folder_items_folder_added_at
    ON snippet_folder_items (folder_id, added_at DESC);

CREATE INDEX IF NOT EXISTS idx_snippet_folder_items_snippet_id
    ON snippet_folder_items (snippet_id);

CREATE INDEX IF NOT EXISTS idx_bundles_status_updated_at
    ON bundles (bundle_status, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_bundles_category
    ON bundles (bundle_category);

CREATE INDEX IF NOT EXISTS idx_bundles_created_by_id
    ON bundles (created_by_id);

CREATE INDEX IF NOT EXISTS idx_bundle_files_uploaded_by_id
    ON bundle_files (uploaded_by_id);

CREATE INDEX IF NOT EXISTS idx_notifications_user_is_read_updated_at
    ON notifications (user_id, is_read, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_notifications_actor_id
    ON notifications (actor_id);

CREATE INDEX IF NOT EXISTS idx_users_role
    ON users (role);
