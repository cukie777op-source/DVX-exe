# DVX.exe

Centro de descoberta e distribuição de aplicativos, jogos e sites.

## Tecnologias

- React 19 + Vite
- Supabase Auth, Postgres, Row Level Security e Storage
- Lucide React

## Rodar localmente

1. Instale Node.js LTS.
2. Clone ou baixe este repositório.
3. Execute `npm install`.
4. Copie `.env.example` para `.env.local`.
5. No arquivo `.env.local`, informe a URL do projeto Supabase e a chave **publishable** do projeto.
6. Execute `npm run dev` e abra o endereço local mostrado pelo Vite.

O arquivo `.env.local` está no `.gitignore` e não deve ser enviado ao GitHub. Nunca coloque a chave `service_role` no navegador ou em arquivos públicos.

## Configurar o Supabase

1. Abra o SQL Editor do projeto correto.
2. Execute o conteúdo de `supabase/schema.sql`.
3. Crie sua conta pelo fluxo de autenticação do Supabase.
4. Promova somente a conta proprietária para administradora, usando o UUID dela:

```sql
UPDATE public.profiles
SET role = 'admin'
WHERE id = 'UUID_DA_CONTA_PROPRIETARIA';
```

A tabela `profiles` usa RLS. Cada usuário autenticado pode consultar o próprio perfil; operações administrativas dependem da função `public.is_dvx_admin()`.

## Recursos implementados

- Catálogo público de apps, jogos e sites.
- Busca, filtros e ordenação por recentes, popularidade e nome.
- Página de detalhes e histórico de versões cadastradas.
- Fluxo de download com registro de downloads no Supabase.
- Favoritos locais no navegador.
- Seis temas visuais e tutorial de primeiro acesso.
- Login e console administrativo.
- Cadastro, edição, publicação e exclusão de itens.
- Biblioteca de imagens com upload para o Storage.
- Indicadores básicos de publicações, downloads e imagens.

## Observações

- O console administrativo exige uma conta com `profiles.role = 'admin'`.
- Os links de download são cadastrados pelo administrador. O site não hospeda instaladores de terceiros.
- Favoritos são atualmente salvos no navegador do usuário, não sincronizados entre dispositivos.
- O gerenciamento de versões, banners e perfis de usuários ainda não possui telas administrativas completas.
