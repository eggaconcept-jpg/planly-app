-- Planly shared workspace schema for Supabase
-- Run this file in Supabase Dashboard > SQL Editor.
-- Uses Supabase Auth user IDs and row-level security.

create extension if not exists pgcrypto;

create table if not exists public.workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 1 and 80),
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.workspace_members (
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'member')),
  created_at timestamptz not null default now(),
  primary key (workspace_id, user_id)
);

create table if not exists public.shared_tasks (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 240),
  is_done boolean not null default false,
  due_at timestamptz,
  reminder_at timestamptz,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists workspace_members_user_id_idx
  on public.workspace_members(user_id);
create index if not exists shared_tasks_workspace_id_idx
  on public.shared_tasks(workspace_id);
create index if not exists shared_tasks_updated_at_idx
  on public.shared_tasks(updated_at);

-- Security-definer helper avoids recursive membership RLS policies.
create or replace function public.is_workspace_member(target_workspace_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.workspace_members wm
    where wm.workspace_id = target_workspace_id
      and wm.user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_workspace_member(uuid) from public;
grant execute on function public.is_workspace_member(uuid) to authenticated;

-- Create a workspace and its owner membership atomically.
create or replace function public.create_workspace(workspace_name text)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  new_workspace_id uuid;
  clean_name text := trim(workspace_name);
  current_user_id uuid := auth.uid();
begin
  if current_user_id is null then
    raise exception 'You must be signed in to create a workspace';
  end if;

  if clean_name is null or char_length(clean_name) < 1 or char_length(clean_name) > 80 then
    raise exception 'Workspace name must contain 1 to 80 characters';
  end if;

  insert into public.workspaces (name, created_by)
  values (clean_name, current_user_id)
  returning id into new_workspace_id;

  insert into public.workspace_members (workspace_id, user_id, role)
  values (new_workspace_id, current_user_id, 'owner');

  return new_workspace_id;
end;
$$;

revoke all on function public.create_workspace(text) from public;
grant execute on function public.create_workspace(text) to authenticated;

create or replace function public.set_shared_task_updated_at()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists shared_tasks_set_updated_at on public.shared_tasks;
create trigger shared_tasks_set_updated_at
before update on public.shared_tasks
for each row execute function public.set_shared_task_updated_at();

alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.shared_tasks enable row level security;

-- Explicit table privileges; row-level security still controls which rows are visible.
grant select on public.workspaces to authenticated;
grant select on public.workspace_members to authenticated;
grant select, insert, update, delete on public.shared_tasks to authenticated;

drop policy if exists "Members can view their workspaces" on public.workspaces;
create policy "Members can view their workspaces"
on public.workspaces for select to authenticated
using (public.is_workspace_member(id));

drop policy if exists "Members can view workspace membership" on public.workspace_members;
create policy "Members can view workspace membership"
on public.workspace_members for select to authenticated
using (public.is_workspace_member(workspace_id) or user_id = (select auth.uid()));

drop policy if exists "Members can view shared tasks" on public.shared_tasks;
create policy "Members can view shared tasks"
on public.shared_tasks for select to authenticated
using (public.is_workspace_member(workspace_id));

drop policy if exists "Members can create shared tasks" on public.shared_tasks;
create policy "Members can create shared tasks"
on public.shared_tasks for insert to authenticated
with check (
  public.is_workspace_member(workspace_id)
  and created_by = (select auth.uid())
);

drop policy if exists "Members can update shared tasks" on public.shared_tasks;
create policy "Members can update shared tasks"
on public.shared_tasks for update to authenticated
using (public.is_workspace_member(workspace_id))
with check (public.is_workspace_member(workspace_id));

drop policy if exists "Members can delete shared tasks" on public.shared_tasks;
create policy "Members can delete shared tasks"
on public.shared_tasks for delete to authenticated
using (public.is_workspace_member(workspace_id));

-- Add shared task changes to Supabase Realtime, if the default publication exists.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'shared_tasks'
     ) then
    alter publication supabase_realtime add table public.shared_tasks;
  end if;
end;
$$;
