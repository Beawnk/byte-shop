-- Heartbeat do keep-alive (.github/workflows/keep-supabase-alive.yml).
-- QUANDO RODAR: ANTES do push do workflow novo (ele chama keep_alive() e falha
-- se a função não existir).
--
-- O plano Free pausa o projeto depois de 7 dias sem "atividade suficiente".
-- Ler products uma vez por dia com a anon (voltando linha) não bastou: o projeto
-- recebeu o aviso em 2026-12-04 e foi pausado em 2026-12-05. Uma escrita é uma
-- transação de verdade, que é o que a equipe do Supabase diz que o detector conta.
-- A função só mexe numa linha da própria tabela, então a anon não ganha acesso a
-- nenhum dado do app.

begin;

-- Tabela de uma linha só, sem acesso direto pela Data API
create table if not exists public.heartbeat (
  id smallint primary key default 1 check (id = 1),   -- no máximo uma linha
  beat_at timestamptz not null default now(),
  beats bigint not null default 0
);

-- RLS ligada e sem policy: anon/authenticated não leem nem escrevem direto.
-- Sem grants também (tabela nova em "public" não ganha nenhum desde 2026-10-30).
alter table public.heartbeat enable row level security;
revoke all on public.heartbeat from anon, authenticated;

insert into public.heartbeat (id) values (1)
on conflict (id) do nothing;

-- Função: a única coisa que o workflow pode chamar
create or replace function public.keep_alive()
returns timestamptz
language sql
security definer          -- roda como o dono, então a RLS da heartbeat não bloqueia
set search_path = ''      -- recomendado pra security definer
as $$
  update public.heartbeat
     set beat_at = now(),
         beats = beats + 1
   where id = 1
  returning beat_at;
$$;

-- Grant explícito em vez de depender do padrão: só a anon (a chave do secret).
revoke execute on function public.keep_alive() from public, authenticated;
grant execute on function public.keep_alive() to anon;

commit;

-- Conferir depois da primeira run do workflow:
-- select beat_at, beats from public.heartbeat;
-- beats sobe um a cada run.
