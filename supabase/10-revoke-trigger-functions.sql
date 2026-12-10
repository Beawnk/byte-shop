-- Fecha a rota RPC das funções de trigger e fixa o search_path da healthcheck.
-- QUANDO RODAR: a qualquer momento (não muda nada que o front usa).
--
-- O linter do Supabase avisava que handle_new_user e handle_user_email_change
-- (security definer) podiam ser chamadas por anon/authenticated em /rest/v1/rpc/.
-- Elas só servem aos triggers de auth.users, e o Postgres não confere EXECUTE de
-- quem dispara um trigger: revogar não afeta o cadastro nem a troca de email.
--
-- healthcheck() sobrou do keep-alive antigo (o atual chama keep_alive(), ver 09).
-- Fica, porque algo de fora pode chamá-la, mas com search_path fixo.

begin;

revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.handle_user_email_change() from public, anon, authenticated;

alter function public.healthcheck() set search_path = '';

commit;

-- Conferir:
-- select has_function_privilege('anon', 'public.handle_new_user()', 'execute');  -- false
