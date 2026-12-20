# DVX.exe

Plataforma de descoberta e distribuição de aplicativos, jogos e sites.

## Stack
- React + Vite
- Supabase Auth, Postgres e Storage
- Lucide React

## Desenvolvimento
1. Instale Node.js LTS.
2. Execute `npm install`.
3. Copie `.env.example` para `.env` e preencha as variáveis do Supabase.
4. Execute `npm run dev`.

Sem as variáveis do Supabase, a interface abre em modo de configuração e não inventa catálogo ou downloads.

## Backend
Execute `supabase/schema.sql` no SQL Editor do seu projeto Supabase. O primeiro administrador deve ser promovido manualmente pelo proprietário no banco, alterando `profiles.role` para `admin` após criar a conta.

Nunca coloque a chave service_role no frontend. Use apenas a chave anon/public.
