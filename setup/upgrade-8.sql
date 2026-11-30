-- EduMoon Team Portal: upgrade 8 (content calendar without approval)
-- Run ONCE in Supabase SQL Editor. Safe to run again. No quote marks, so copy and paste is safe.
-- Anyone in the content team can now add, edit and mark posts as posted. Who did what is still recorded.

create or replace function public.content_guard() returns trigger
language plpgsql security definer set search_path = public as $f$
begin
  if not public.am_content() then raise exception $q$Only the EduMoon team can change the content calendar.$q$; end if;

  if tg_op = $q$INSERT$q$ then
    new.created_by := public.me(); new.created_at := now();
    new.updated_by := public.me(); new.updated_at := now();
    new.ig := coalesce(new.ig, $q$pending$q$); new.li := coalesce(new.li, $q$pending$q$); new.yt := coalesce(new.yt, $q$pending$q$);
    new.ig_by := case when new.ig = $q$posted$q$ then public.me() end; new.ig_at := case when new.ig = $q$posted$q$ then now() end;
    new.li_by := case when new.li = $q$posted$q$ then public.me() end; new.li_at := case when new.li = $q$posted$q$ then now() end;
    new.yt_by := case when new.yt = $q$posted$q$ then public.me() end; new.yt_at := case when new.yt = $q$posted$q$ then now() end;
    return new;
  end if;

  new.created_by := old.created_by; new.created_at := old.created_at;
  new.updated_by := public.me(); new.updated_at := now();

  if new.ig <> old.ig then
    if new.ig = $q$posted$q$ then new.ig_by := public.me(); new.ig_at := now(); else new.ig_by := null; new.ig_at := null; end if;
  else new.ig_by := old.ig_by; new.ig_at := old.ig_at; end if;
  if new.li <> old.li then
    if new.li = $q$posted$q$ then new.li_by := public.me(); new.li_at := now(); else new.li_by := null; new.li_at := null; end if;
  else new.li_by := old.li_by; new.li_at := old.li_at; end if;
  if new.yt <> old.yt then
    if new.yt = $q$posted$q$ then new.yt_by := public.me(); new.yt_at := now(); else new.yt_by := null; new.yt_at := null; end if;
  else new.yt_by := old.yt_by; new.yt_at := old.yt_at; end if;
  return new;
end $f$;

-- anyone in the content team can delete a post
drop policy if exists content_delete on public.content_posts;
create policy content_delete on public.content_posts for delete to authenticated using (public.am_content());

select $q$Upgrade 8 done$q$ as result;
