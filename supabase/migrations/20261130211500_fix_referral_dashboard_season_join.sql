begin;

do $patch_referral_dashboard$
declare
  v_definition text;
  v_old text := E'    from public.caleris_referrals r\n    where r.referrer_member_id = v_member_id';
  v_new text := E'    from public.caleris_referrals r\n    left join public.license_seasons qs on qs.id = r.qualification_season_id\n    where r.referrer_member_id = v_member_id';
begin
  select pg_get_functiondef(
    'public.caleris_referral_my_dashboard()'::regprocedure
  ) into v_definition;

  if position(v_old in v_definition) = 0 then
    raise exception 'Referral dashboard season join patch anchor did not match the reviewed function.';
  end if;

  if position(v_new in v_definition) > 0 then
    raise exception 'Referral dashboard season join is already present; refusing duplicate patch.';
  end if;

  v_definition := replace(v_definition, v_old, v_new);
  execute v_definition;
end;
$patch_referral_dashboard$;

commit;
