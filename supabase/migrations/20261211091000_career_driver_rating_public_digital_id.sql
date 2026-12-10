-- Public Digital ID rating projection, gated by explicit public-card visibility.
begin;

create or replace function public.caleris_get_public_driver_rating_by_code(p_member_code text)
returns numeric
language sql
stable
security definer
set search_path=''
as $function$
  select rating.overall_rating
  from public.members as member
  join public.caleris_digital_id_cards as card
    on card.member_id = member.id
   and card.public_visible = true
  join public.caleris_driver_ratings as rating
    on rating.member_id = member.id
  where p_member_code is not null
    and member.role = 'Driver'
    and upper(member.member_code) = upper(trim(p_member_code))
    and rating.algorithm_version = 'driver-rating-source-normalization-v3'
    and rating.overall_rating between 0 and 100
  limit 1;
$function$;

revoke all on function public.caleris_get_public_driver_rating_by_code(text) from public, anon, authenticated;
grant execute on function public.caleris_get_public_driver_rating_by_code(text) to anon, authenticated;

comment on function public.caleris_get_public_driver_rating_by_code(text)
  is 'Returns only the Overall Driver Rating for a Driver with an explicitly public Digital ID card.';

commit;
