-- Keep the progression chart's current Driver roster synchronized with member/team changes.
do $migration$
begin
  if to_regclass('public.members') is not null
    and not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'members'
    ) then
    alter publication supabase_realtime add table public.members;
  end if;
end
$migration$;
