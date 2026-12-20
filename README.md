# DVX.exe

Centro de descoberta e distribuição de aplicativos, jogos e sites.

## Stack
- React + Vite
- Supabase Auth, Postgres e Storage
- Lucide React

## Desenvolvimento
1. Instale Node.js LTS.
2. Execute npm install.
3. Copie .env.example para .env e preencha as variáveis do Supabase.
4. Execute npm run dev.

Sem variáveis do Supabase, o site abre em modo de configuração e não inventa catálogo ou links.

## Banco e permissões
Execute supabase/schema.sql no SQL Editor do Supabase. Depois de criar sua conta, promova o proprietário manualmente com a instrução comentada no final do SQL. Não exponha a chave service_role no frontend.

## Estado atual
A fundação do catálogo, navegação, temas, favoritos locais, tutorial, detalhes, contagem de download e login administrativo está implementada. O CRUD administrativo completo, gerenciador de PNGs e notificações precisam da conexão e configuração do backend.
