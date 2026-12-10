-- Recursos FHIR de cada paciente. Rode no SQL Editor do Supabase.
begin;

create table public.recursos_fhir (
  paciente uuid not null references auth.users on delete cascade,
  recurso jsonb not null,
  tipo text not null generated always as (recurso ->> 'resourceType') stored,
  id text not null generated always as (recurso ->> 'id') stored,
  primary key (paciente, tipo, id)
);

-- O banco só entrega ao paciente as linhas dele, mesmo que a API erre.
alter table public.recursos_fhir enable row level security;

revoke all on public.recursos_fhir from anon, authenticated;
grant select on public.recursos_fhir to authenticated;

create policy "paciente lê os próprios exames" on public.recursos_fhir
  for select to authenticated
  using ((select auth.uid()) = paciente);

commit;
