-- Public, minimal projection of the already-calculated Driver Rating.
-- This does not calculate or alter ratings; private components/evidence remain inaccessible.
begin;

create or replace function public.caleris_get_public_driver_ratings(p_member_ids uuid[])
returns table(member_id uuid, overall_rating numeric)
language sql
stable
security definer
set search_path=''
as $function$
  select rating.member_id, rating.overall_rating
  from public.caleris_driver_ratings as rating
  join public.members as member
    on member.id = rating.member_id
   and member.role = 'Driver'
  where p_member_ids is not null
    and rating.member_id = any(p_member_ids)
    and rating.algorithm_version = 'driver-rating-source-normalization-v3'
    and rating.overall_rating between 0 and 100
  order by rating.overall_rating desc, rating.member_id;
$function$;

revoke all on function public.caleris_get_public_driver_ratings(uuid[]) from public, anon, authenticated;
grant execute on function public.caleris_get_public_driver_ratings(uuid[]) to anon, authenticated;

comment on function public.caleris_get_public_driver_ratings(uuid[])
  is 'Returns only published Overall Driver Rating values for explicitly requested Driver member IDs. Never exposes private component scores or evidence.';

commit;
