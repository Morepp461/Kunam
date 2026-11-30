begin;
do $block$
declare
 v_definition text;
 v_old text:='v_wallet_kind:=case when v_member.role=''Driver'' then ''driver'' when v_member.role in (''Owner'',''Principal'') then ''team_owner'' else ''public_member'' end;';
 v_new text:='v_wallet_kind:=case when v_member.role=''Driver'' then ''driver'' when v_member.role=''Owner'' then ''team_owner'' else ''public_member'' end;';
begin
 select pg_get_functiondef('public.caleris_shop_finalize_order(text,text,numeric,text,text,text,text,jsonb)'::regprocedure) into v_definition;
 if position(v_old in v_definition)=0 then raise exception 'Personal wallet role mapping did not match the reviewed implementation.'; end if;
 v_definition:=replace(v_definition,v_old,v_new);
 execute v_definition;
end;
$block$;
commit;