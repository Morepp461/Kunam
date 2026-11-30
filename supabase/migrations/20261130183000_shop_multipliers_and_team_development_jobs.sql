begin;
create table if not exists public.caleris_team_development_jobs (
 id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete restrict,
 part_key text not null, requested_by uuid not null, previous_value numeric(5,2) not null, new_value numeric(5,2) not null,
 point_delta numeric(5,2) not null check(point_delta>0), payment_method text not null check(payment_method in ('cash','token')),
 cash_eur_spent numeric(20,2) not null default 0, token_spent numeric(20,2) not null default 0,
 started_at timestamptz not null default now(), completes_at timestamptz not null, completed_at timestamptz,
 status text not null default 'running' check(status in ('running','completed','cancelled')), created_at timestamptz not null default now(),
 check(new_value>previous_value and new_value<=100), check(completes_at>started_at)
);
create unique index if not exists caleris_team_development_one_running_part_idx on public.caleris_team_development_jobs(team_id,part_key) where status='running';
create index if not exists caleris_team_development_jobs_team_idx on public.caleris_team_development_jobs(team_id,started_at desc);
alter table public.caleris_team_development_jobs enable row level security;
revoke all on public.caleris_team_development_jobs from public,anon,authenticated;
grant select on public.caleris_team_development_jobs to authenticated;
grant all on public.caleris_team_development_jobs to service_role;
alter table public.caleris_shop_inventory_units add column if not exists consumed_by uuid;

alter function public.member_upgrade_development_attribute(uuid,text,text,numeric,text) rename to member_upgrade_development_attribute_legacy;

create or replace function public.member_start_team_development_job(p_actor_id uuid,p_attribute_key text,p_new_value numeric,p_payment_method text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare
 v_member public.members%rowtype; v_result jsonb; v_history_id uuid; v_job_id uuid;
 v_previous numeric(5,2); v_new numeric(5,2); v_delta numeric(5,2); v_cash numeric(20,2); v_token numeric(20,2);
 v_now timestamptz:=clock_timestamp(); v_due timestamptz;
begin
 if p_actor_id is null then raise exception 'Aktor upgrade tidak valid.'; end if;
 select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id
 where p.user_id=p_actor_id and m.role in ('Owner','Principal') and m.team_id is not null for update of m;
 if not found then raise exception 'Hanya Owner atau Principal tim yang dapat memulai Team Development.'; end if;
 if exists(select 1 from public.caleris_team_development_jobs where team_id=v_member.team_id and part_key=p_attribute_key and status='running') then
  raise exception 'Atribut ini masih memiliki pekerjaan Development yang berjalan.';
 end if;
 v_result:=public.member_upgrade_development_attribute_legacy(p_actor_id,'team',p_attribute_key,p_new_value,p_payment_method);
 v_history_id:=nullif(v_result->>'history_id','')::uuid;
 v_previous:=(v_result->>'previous_value')::numeric; v_new:=(v_result->>'new_value')::numeric;
 v_delta:=(v_result->>'point_delta')::numeric; v_cash:=coalesce((v_result->>'cash_spent')::numeric,0);
 v_token:=coalesce((v_result->>'token_spent')::numeric,0);
 if v_history_id is null or v_delta is null or v_delta<=0 then raise exception 'Riwayat upgrade tidak valid.'; end if;
 update public.caleris_team_development_parts set current_value=v_previous,updated_at=v_now,updated_by=p_actor_id
 where team_id=v_member.team_id and part_key=p_attribute_key and current_value=v_new;
 if not found then raise exception 'Atribut berubah saat pekerjaan sedang dibuat.'; end if;
 delete from public.caleris_team_development_part_history where id=v_history_id;
 v_due:=v_now+make_interval(secs=>ceil(v_delta*3*3600)::integer);
 insert into public.caleris_team_development_jobs(team_id,part_key,requested_by,previous_value,new_value,point_delta,
  payment_method,cash_eur_spent,token_spent,started_at,completes_at)
 values(v_member.team_id,p_attribute_key,p_actor_id,v_previous,v_new,v_delta,p_payment_method,v_cash,v_token,v_now,v_due)
 returning id into v_job_id;
 return v_result||jsonb_build_object('status','running','job_id',v_job_id,'duration_hours',v_delta*3,'completes_at',v_due);
end;
$function$;

create or replace function public.member_upgrade_development_attribute(p_actor_id uuid,p_scope text,p_attribute_key text,p_new_value numeric,p_payment_method text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
begin
 if p_scope='team' then return public.member_start_team_development_job(p_actor_id,p_attribute_key,p_new_value,p_payment_method); end if;
 return public.member_upgrade_development_attribute_legacy(p_actor_id,p_scope,p_attribute_key,p_new_value,p_payment_method);
end;
$function$;

create or replace function public.member_complete_team_development_job(p_job_id uuid)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_member public.members%rowtype; v_job public.caleris_team_development_jobs%rowtype;
 v_now timestamptz:=clock_timestamp(); v_history_id uuid;
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id
 where p.user_id=auth.uid() and m.role in ('Owner','Principal') and m.team_id is not null for update of m;
 if not found then raise exception 'Hanya Owner atau Principal tim yang dapat menyelesaikan pekerjaan.'; end if;
 select * into v_job from public.caleris_team_development_jobs where id=p_job_id and team_id=v_member.team_id for update;
 if not found then raise exception 'Pekerjaan Development tidak ditemukan.'; end if;
 if v_job.status='completed' then return jsonb_build_object('status','completed','job_id',v_job.id,'already_completed',true); end if;
 if v_job.status<>'running' then raise exception 'Pekerjaan Development tidak aktif.'; end if;
 if v_now<v_job.completes_at then raise exception 'Timer Development belum selesai.'; end if;
 update public.caleris_team_development_parts set current_value=v_job.new_value,updated_at=v_now,updated_by=auth.uid()
 where team_id=v_job.team_id and part_key=v_job.part_key and current_value=v_job.previous_value;
 if not found then raise exception 'Nilai atribut berubah di luar pekerjaan ini. Hubungi Admin untuk rekonsiliasi.'; end if;
 insert into public.caleris_team_development_part_history(team_id,part_key,previous_value,new_value,tdp_spent,created_by,cash_eur_spent,payment_method,note)
 values(v_job.team_id,v_job.part_key,v_job.previous_value,v_job.new_value,v_job.token_spent,auth.uid(),v_job.cash_eur_spent,v_job.payment_method,
  'Completed Team Development job '||v_job.id::text) returning id into v_history_id;
 update public.caleris_team_development_jobs set status='completed',completed_at=v_now where id=v_job.id;
 return jsonb_build_object('status','completed','job_id',v_job.id,'history_id',v_history_id,'attribute_key',v_job.part_key,
  'previous_value',v_job.previous_value,'new_value',v_job.new_value);
end;
$function$;

create or replace function public.member_apply_shop_multiplier(p_inventory_unit_id uuid,p_target_type text,p_target_id uuid)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_member public.members%rowtype; v_unit public.caleris_shop_inventory_units%rowtype;
 v_count integer; v_due timestamptz; v_now timestamptz:=clock_timestamp();
begin
 if auth.uid() is null then raise exception 'Login diperlukan.'; end if;
 select m.* into v_member from public.profiles p join public.members m on m.id=p.member_id where p.user_id=auth.uid() for update of m;
 if not found then raise exception 'Member tidak ditemukan.'; end if;
 select * into v_unit from public.caleris_shop_inventory_units where id=p_inventory_unit_id and member_id=v_member.id for update;
 if not found or v_unit.status<>'unused' then raise exception 'Item multiplier tidak tersedia atau sudah digunakan.'; end if;
 if v_unit.product_key='hq_building_multiplier' and p_target_type='hq_project' then
  if v_member.role not in ('Owner','Principal') or v_member.team_id is null then raise exception 'Hanya Owner atau Principal tim yang dapat menggunakan multiplier HQ.'; end if;
  perform 1 from public.caleris_team_hq_projects where id=p_target_id and team_id=v_member.team_id and status='in_progress' for update;
  if not found then raise exception 'Proyek HQ tidak aktif atau bukan milik tim ini.'; end if;
  select count(*) into v_count from public.caleris_shop_inventory_units where target_type='hq_project' and target_id=p_target_id and status='consumed';
  if v_count>=1 then raise exception 'Proyek HQ hanya dapat menerima satu Multiplier HQ Building.'; end if;
  update public.caleris_team_hq_projects set completes_at=v_now+greatest(interval '0 seconds',(completes_at-v_now)*0.5)
   where id=p_target_id and completes_at>v_now returning completes_at into v_due;
  if not found then raise exception 'Proyek HQ sudah selesai atau timer tidak tersedia.'; end if;
 elsif v_unit.product_key='team_development_multiplier' and p_target_type='team_development_job' then
  if v_member.role not in ('Owner','Principal') or v_member.team_id is null then raise exception 'Hanya Owner atau Principal tim yang dapat menggunakan multiplier Development.'; end if;
  select completes_at into v_due from public.caleris_team_development_jobs where id=p_target_id and team_id=v_member.team_id and status='running' and completes_at>v_now for update;
  if not found then raise exception 'Pekerjaan Team Development tidak aktif.'; end if;
  select count(*) into v_count from public.caleris_shop_inventory_units where target_type='team_development_job' and target_id=p_target_id and status='consumed';
  if v_count>=5 then raise exception 'Maksimal lima multiplier per pekerjaan Team Development.'; end if;
  update public.caleris_team_development_jobs set completes_at=greatest(v_now,completes_at-interval '1 hour')
   where id=p_target_id returning completes_at into v_due;
 elsif v_unit.product_key='training_progress_multiplier' and p_target_type='driver_training' then
  if v_member.role<>'Driver' then raise exception 'Training Progress hanya dapat digunakan oleh Driver.'; end if;
  perform 1 from public.caleris_driver_training_attempts where id=p_target_id and member_id=v_member.id and status='started' for update;
  if not found then raise exception 'Sesi Driver Training tidak aktif.'; end if;
  select count(*) into v_count from public.caleris_shop_inventory_units where target_type='driver_training' and target_id=p_target_id and status='consumed';
  if v_count>=5 then raise exception 'Maksimal lima multiplier per sesi Driver Training.'; end if;
  update public.caleris_driver_training_attempts set completes_at=greatest(v_now,completes_at-interval '1 hour'),
   expires_at=greatest(v_now,completes_at-interval '1 hour')+interval '15 minutes'
   where id=p_target_id returning completes_at into v_due;
 else raise exception 'Item multiplier tidak cocok dengan target yang dipilih.';
 end if;
 update public.caleris_shop_inventory_units set status='consumed',target_type=p_target_type,target_id=p_target_id,
  consumed_at=v_now,consumed_by=auth.uid() where id=v_unit.id;
 return jsonb_build_object('status','consumed','inventory_unit_id',v_unit.id,'target_type',p_target_type,
  'target_id',p_target_id,'remaining_due_at',v_due,'applied_count',v_count+1);
end;
$function$;

revoke all on function public.member_upgrade_development_attribute_legacy(uuid,text,text,numeric,text) from public,anon,authenticated;
revoke all on function public.member_upgrade_development_attribute(uuid,text,text,numeric,text) from public,anon,authenticated;
revoke all on function public.member_start_team_development_job(uuid,text,numeric,text) from public,anon,authenticated;
revoke all on function public.member_complete_team_development_job(uuid) from public,anon;
revoke all on function public.member_apply_shop_multiplier(uuid,text,uuid) from public,anon;
grant execute on function public.member_upgrade_development_attribute(uuid,text,text,numeric,text) to service_role;
grant execute on function public.member_start_team_development_job(uuid,text,numeric,text) to service_role;
grant execute on function public.member_complete_team_development_job(uuid) to authenticated;
grant execute on function public.member_apply_shop_multiplier(uuid,text,uuid) to authenticated;
commit;