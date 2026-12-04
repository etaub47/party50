create table public.player (
    id         uuid        not null default gen_random_uuid(),
    name       text        null     default 'Player'::text,
    role       text        null,
    created_at timestamptz null     default now(),
    constraint player_pkey primary key (id),
    constraint player_id_fkey foreign KEY (id) references auth.users (id)
        on update CASCADE on delete CASCADE
);

-- Codenames are unique, case- and whitespace-insensitive. register_player gives the friendly
-- error; this index catches any other path (e.g. a direct UPDATE via player_manage_own).
CREATE UNIQUE INDEX IF NOT EXISTS player_name_unique ON player (lower(btrim(name)));

ALTER TABLE player REPLICA IDENTITY FULL;
ALTER TABLE player ENABLE ROW LEVEL SECURITY;
ALTER PUBLICATION supabase_realtime add table player;

-- Re-applying to an existing table: DROP first, CREATE POLICY is not idempotent.
DROP POLICY IF EXISTS player_allow_anonymous_insert ON player;
CREATE POLICY player_allow_anonymous_insert
    ON player
    AS PERMISSIVE FOR INSERT
    TO anon, authenticated
    WITH CHECK (current_game_status() != 'POST_GAME');

CREATE POLICY player_view_all
    ON player
    AS PERMISSIVE FOR SELECT
    TO authenticated
    USING (true);

CREATE POLICY player_manage_own
    ON player
    AS PERMISSIVE FOR ALL
    TO authenticated
    USING (auth.uid() = id);
