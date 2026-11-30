-- EduMoon Team Portal: upgrade 7 (content calendar, and team can give tasks to Aparna)
-- Run ONCE in Supabase SQL Editor. Safe to run again. No quote marks, so copy and paste is safe.

-- ---------- who can use the content calendar: admins and the paid team ----------
create or replace function public.am_content() returns boolean
language sql stable security definer set search_path = public as $f$
  select exists (select 1 from public.profiles m
    where m.user_id = auth.uid() and m.active and (m.is_admin or m.is_team))
$f$;

-- ---------- tasks: the paid team can also give tasks to Aparna ----------
create or replace function public.can_assign(p uuid) returns boolean
language sql stable security definer set search_path = public as $f$
  select public.can_see(p) or exists (
    select 1 from public.profiles t, public.profiles m
    where t.id = p and m.user_id = auth.uid() and m.active
      and m.is_team and t.is_admin and not t.is_private and t.active)
$f$;

drop policy if exists tasks_insert on public.tasks;
create policy tasks_insert on public.tasks for insert to authenticated
  with check (public.can_assign(assignee));
drop policy if exists tasks_update on public.tasks;
create policy tasks_update on public.tasks for update to authenticated
  using (assignee = public.me() or created_by = public.me() or public.can_verify(assignee))
  with check (public.can_assign(assignee) or created_by = public.me());

-- ---------- content posts ----------
create table if not exists public.content_posts (
  id uuid primary key default gen_random_uuid(),
  day date not null,
  format text not null default $q$reel$q$
    check (format in ($q$reel$q$, $q$post$q$, $q$carousel$q$, $q$story$q$, $q$short$q$, $q$long$q$)),
  title text not null check (char_length(title) between 1 and 200),
  script text check (script is null or char_length(script) <= 20000),
  files_link text check (files_link is null or char_length(files_link) <= 500),
  people uuid[] not null default array[]::uuid[],
  status text not null default $q$scripting$q$
    check (status in ($q$scripting$q$, $q$shooting$q$, $q$editing$q$, $q$waiting$q$, $q$sent_back$q$, $q$approved$q$)),
  feedback text check (feedback is null or char_length(feedback) <= 500),
  ig text not null default $q$pending$q$ check (ig in ($q$pending$q$, $q$posted$q$, $q$na$q$)),
  ig_by uuid references public.profiles(id), ig_at timestamptz,
  ig_link text check (ig_link is null or char_length(ig_link) <= 500),
  li text not null default $q$pending$q$ check (li in ($q$pending$q$, $q$posted$q$, $q$na$q$)),
  li_by uuid references public.profiles(id), li_at timestamptz,
  li_link text check (li_link is null or char_length(li_link) <= 500),
  yt text not null default $q$pending$q$ check (yt in ($q$pending$q$, $q$posted$q$, $q$na$q$)),
  yt_by uuid references public.profiles(id), yt_at timestamptz,
  yt_link text check (yt_link is null or char_length(yt_link) <= 500),
  submitted_at timestamptz,
  approved_by uuid references public.profiles(id), approved_at timestamptz,
  created_by uuid references public.profiles(id), created_at timestamptz not null default now(),
  updated_by uuid references public.profiles(id), updated_at timestamptz not null default now()
);
create index if not exists content_posts_day on public.content_posts (day);

create table if not exists public.content_history (
  id bigint generated always as identity primary key,
  post_id uuid not null references public.content_posts(id) on delete cascade,
  person uuid references public.profiles(id),
  kind text not null,
  detail text,
  at timestamptz not null default now()
);
create index if not exists content_history_post on public.content_history (post_id, at);

create table if not exists public.content_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.content_posts(id) on delete cascade,
  author uuid not null references public.profiles(id),
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists content_comments_post on public.content_comments (post_id, created_at);

create table if not exists public.content_targets (
  month text not null check (char_length(month) = 7 and month ~ $q$^[0-9]{4}-[0-9]{2}$q$),
  format text not null,
  target int not null check (target between 0 and 999),
  primary key (month, format)
);

-- ---------- rules for content posts ----------
create or replace function public.content_guard() returns trigger
language plpgsql security definer set search_path = public as $f$
declare
  adm boolean := public.am_admin();
begin
  if not public.am_content() then raise exception $q$Only the EduMoon team can change the content calendar.$q$; end if;

  if tg_op = $q$INSERT$q$ then
    new.created_by := public.me(); new.created_at := now();
    new.updated_by := public.me(); new.updated_at := now();
    new.approved_by := null; new.approved_at := null; new.submitted_at := null; new.feedback := null;
    if new.status in ($q$approved$q$, $q$sent_back$q$, $q$waiting$q$) then new.status := $q$scripting$q$; end if;
    new.ig := $q$pending$q$; new.li := $q$pending$q$; new.yt := $q$pending$q$;
    new.ig_by := null; new.ig_at := null; new.li_by := null; new.li_at := null; new.yt_by := null; new.yt_at := null;
    return new;
  end if;

  new.created_by := old.created_by; new.created_at := old.created_at;
  new.updated_by := public.me(); new.updated_at := now();
  new.submitted_at := old.submitted_at; new.approved_by := old.approved_by; new.approved_at := old.approved_at;
  if not adm then new.feedback := old.feedback; end if;

  if new.status <> old.status then
    if new.status in ($q$approved$q$, $q$sent_back$q$) and not adm then
      raise exception $q$Only Vikas or Aparna can approve or send back a post.$q$;
    end if;
    if old.status = $q$approved$q$ and not adm then
      raise exception $q$This post is approved. Ask Vikas or Aparna to change it.$q$;
    end if;
    if new.status = $q$waiting$q$ then new.submitted_at := now(); end if;
    if new.status = $q$approved$q$ then
      new.approved_by := public.me(); new.approved_at := now(); new.feedback := null;
      if new.submitted_at is null then new.submitted_at := now(); end if;
    end if;
  end if;
  if new.status <> $q$approved$q$ then new.approved_by := null; new.approved_at := null; end if;

  if new.status <> $q$approved$q$ and (
     (new.ig = $q$posted$q$ and old.ig <> $q$posted$q$) or
     (new.li = $q$posted$q$ and old.li <> $q$posted$q$) or
     (new.yt = $q$posted$q$ and old.yt <> $q$posted$q$)) then
    raise exception $q$Get the post approved before marking it posted.$q$;
  end if;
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

drop trigger if exists content_guard on public.content_posts;
create trigger content_guard before insert or update on public.content_posts
  for each row execute function public.content_guard();

-- history: who changed what
create or replace function public.content_log() returns trigger
language plpgsql security definer set search_path = public as $f$
declare
  who uuid := public.me();
begin
  if tg_op = $q$INSERT$q$ then
    insert into public.content_history (post_id, person, kind, detail) values (new.id, who, $q$created$q$, new.title);
    return null;
  end if;
  if new.status <> old.status then
    insert into public.content_history (post_id, person, kind, detail) values (new.id, who, $q$status$q$, new.status);
  end if;
  if new.ig <> old.ig then insert into public.content_history (post_id, person, kind, detail) values (new.id, who, $q$ig$q$, new.ig); end if;
  if new.li <> old.li then insert into public.content_history (post_id, person, kind, detail) values (new.id, who, $q$li$q$, new.li); end if;
  if new.yt <> old.yt then insert into public.content_history (post_id, person, kind, detail) values (new.id, who, $q$yt$q$, new.yt); end if;
  if coalesce(new.script, $q$$q$) <> coalesce(old.script, $q$$q$) then
    insert into public.content_history (post_id, person, kind, detail) values (new.id, who, $q$script$q$, null);
  end if;
  if new.title <> old.title or new.day <> old.day or new.format <> old.format
     or coalesce(new.files_link, $q$$q$) <> coalesce(old.files_link, $q$$q$) or new.people <> old.people
     or coalesce(new.ig_link, $q$$q$) <> coalesce(old.ig_link, $q$$q$)
     or coalesce(new.li_link, $q$$q$) <> coalesce(old.li_link, $q$$q$)
     or coalesce(new.yt_link, $q$$q$) <> coalesce(old.yt_link, $q$$q$) then
    insert into public.content_history (post_id, person, kind, detail) values (new.id, who, $q$details$q$, null);
  end if;
  return null;
end $f$;

drop trigger if exists content_log on public.content_posts;
create trigger content_log after insert or update on public.content_posts
  for each row execute function public.content_log();

-- comments: author is always the person signed in
create or replace function public.content_comment_guard() returns trigger
language plpgsql security definer set search_path = public as $f$
begin
  new.author := public.me(); new.created_at := now();
  return new;
end $f$;
drop trigger if exists content_comment_guard on public.content_comments;
create trigger content_comment_guard before insert on public.content_comments
  for each row execute function public.content_comment_guard();

-- ---------- row level security ----------
alter table public.content_posts enable row level security;
alter table public.content_history enable row level security;
alter table public.content_comments enable row level security;
alter table public.content_targets enable row level security;

drop policy if exists content_read on public.content_posts;
create policy content_read on public.content_posts for select to authenticated using (public.am_content());
drop policy if exists content_insert on public.content_posts;
create policy content_insert on public.content_posts for insert to authenticated with check (public.am_content());
drop policy if exists content_update on public.content_posts;
create policy content_update on public.content_posts for update to authenticated
  using (public.am_content()) with check (public.am_content());
drop policy if exists content_delete on public.content_posts;
create policy content_delete on public.content_posts for delete to authenticated
  using (public.am_admin() or (public.am_content() and created_by = public.me()));

drop policy if exists content_history_read on public.content_history;
create policy content_history_read on public.content_history for select to authenticated using (public.am_content());

drop policy if exists content_comments_read on public.content_comments;
create policy content_comments_read on public.content_comments for select to authenticated using (public.am_content());
drop policy if exists content_comments_insert on public.content_comments;
create policy content_comments_insert on public.content_comments for insert to authenticated with check (public.am_content());
drop policy if exists content_comments_delete on public.content_comments;
create policy content_comments_delete on public.content_comments for delete to authenticated
  using (author = public.me() or public.am_admin());

drop policy if exists content_targets_read on public.content_targets;
create policy content_targets_read on public.content_targets for select to authenticated using (public.am_content());
drop policy if exists content_targets_write on public.content_targets;
create policy content_targets_write on public.content_targets for all to authenticated
  using (public.am_admin()) with check (public.am_admin());

grant select, insert, update, delete on public.content_posts, public.content_comments, public.content_targets to authenticated;
grant select on public.content_history to authenticated;
grant execute on function public.am_content(), public.can_assign(uuid) to authenticated;

select $q$Upgrade 7 done$q$ as result;
