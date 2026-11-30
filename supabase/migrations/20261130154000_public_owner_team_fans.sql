begin;
do $patch_public_owner_fans$
declare d text; old text; replacement text;
begin
 d:=pg_get_functiondef('public.caleris_get_public_digital_id(text)'::regprocedure);
 old:=$old$'total_fans',coalesce((select sum(f.population) from public.caleris_fan_populations f
    where f.entity_kind='driver' and f.member_id=m.id),0)$old$;
 replacement:=$new$'total_fans',case when m.role='Owner' then
    coalesce((select sum(f.population) from public.caleris_fan_populations f
     where f.entity_kind='team' and f.team_id=m.team_id),0)
   else coalesce((select sum(f.population) from public.caleris_fan_populations f
     where f.entity_kind='driver' and f.member_id=m.id),0) end$new$;
 if position(old in d)=0 then
  if position(replacement in d)>0 then return; end if;
  raise exception 'Digital ID fan payload changed; refusing to patch.';
 end if;
 d:=replace(d,old,replacement);
 execute d;
end
$patch_public_owner_fans$;
commit;