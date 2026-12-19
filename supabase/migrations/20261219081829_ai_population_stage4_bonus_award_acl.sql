begin;
revoke all on function private.award_development_reset_bonus(text,uuid,uuid,numeric,uuid,text,text,uuid) from public,anon,authenticated;
grant execute on function private.award_development_reset_bonus(text,uuid,uuid,numeric,uuid,text,text,uuid) to service_role;
commit;
