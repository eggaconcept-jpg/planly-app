-- Planly: record mandatory terms/privacy notice acceptance at signup.
-- Run after reviewing the schema in Supabase SQL Editor.
create table if not exists public.legal_acceptances (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  terms_version text not null,
  privacy_version text not null,
  accepted_at timestamptz not null,
  created_at timestamptz not null default now()
);
create index if not exists legal_acceptances_user_id_idx
  on public.legal_acceptances(user_id);
alter table public.legal_acceptances enable row level security;
revoke all on public.legal_acceptances from anon, authenticated;
grant select on public.legal_acceptances to authenticated;
drop policy if exists "Users can view their own legal acceptances" on public.legal_acceptances;
create policy "Users can view their own legal acceptances"
on public.legal_acceptances for select to authenticated
using (user_id = (select auth.uid()));

create or replace function public.record_planly_legal_acceptance()
returns trigger language plpgsql security definer
set search_path = public, auth, pg_temp
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  if meta ? 'terms_version' and meta ? 'privacy_version'
     and meta ? 'legal_accepted_at' then
    insert into public.legal_acceptances
      (user_id, terms_version, privacy_version, accepted_at)
    values
      (new.id, meta->>'terms_version', meta->>'privacy_version',
       (meta->>'legal_accepted_at')::timestamptz);
  end if;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created_record_legal_acceptance on auth.users;
create trigger on_auth_user_created_record_legal_acceptance
after insert on auth.users
for each row execute function public.record_planly_legal_acceptance();
