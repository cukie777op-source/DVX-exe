# DVX.exe

**Digital Discovery** — uma central para descobrir aplicativos, jogos e ferramentas, com catálogo público e console administrativo.

## Stack

- React 19 + Vite 6
- Supabase Auth, PostgreSQL, Row Level Security e Storage
- Lucide React
- GitHub Actions para validar o build de produção

## Rodar localmente

1. Instale Node.js 22 ou superior.
2. Baixe/clonar este repositório.
3. Na pasta do projeto, execute \`npm install\`.
4. Copie \`.env.example\` para \`.env.local\`.
5. Preencha \`VITE_SUPABASE_URL\` e \`VITE_SUPABASE_ANON_KEY\` com a URL do seu projeto e a chave **publishable**.
6. Execute \`npm run dev\` e abra o endereço local exibido pelo Vite.

O arquivo \`.env.local\` fica ignorado pelo Git. Nunca coloque a chave \`service_role\` no frontend, em variáveis \`VITE_*\` ou no GitHub.

## Configurar o Supabase

1. Abra o SQL Editor do projeto correto.
2. Execute o arquivo completo \`supabase/schema.sql\`. Ele foi preparado para criar as tabelas e atualizar a estrutura existente.
3. Em **Authentication → Providers**, mantenha habilitado o provedor Email.
4. Crie sua conta pelo botão **Entrar / criar conta** do site.
5. Para tornar a conta proprietária administradora, copie o UUID dessa conta em **Authentication → Users** e execute:

\`\`\`sql
UPDATE public.profiles
SET role = 'admin'
WHERE id = 'UUID_DA_CONTA_PROPRIETARIA';
\`\`\`

Contas novas sempre recebem \`role = 'user'\`. O cadastro público não concede acesso administrativo.

### Segurança aplicada

- Row Level Security habilitada nas tabelas do produto.
- O usuário pode consultar e editar somente os campos públicos do próprio perfil.
- A coluna \`role\` não pode ser alterada pelo cliente web.
- Favoritos e histórico pertencem ao usuário autenticado.
- Apenas administradores gerenciam catálogo, versões, banners, avisos e imagens.
- O bucket \`dvx-images\` é público para leitura; uploads e exclusões exigem permissão administrativa.

## Recursos

### Catálogo público
- Busca por nome, descrição, desenvolvedor e tags.
- Filtros de apps, jogos, sites e favoritos.
- Ordenação por mais recentes, mais baixados e nome.
- Página de detalhes com compatibilidade e histórico de versões.
- Página inicial com banner e comunicado ativos.
- Temas Abismo, Oceânico, Crimson, Gold, Flame e Aurora.
- Tutorial de primeiro acesso e layout responsivo.

### Contas
- Cadastro e login por e-mail.
- Perfil com nome de exibição.
- Favoritos sincronizados no Supabase quando conectado; favoritos locais para visitantes.
- Histórico dos últimos downloads da conta.

### Console administrativo
- Visão geral com indicadores.
- Criar, editar, publicar e remover apps, jogos e sites.
- Gerenciar versões, changelog, tamanho, links e versão mais recente.
- Criar, ativar, desativar e excluir banners.
- Publicar avisos informativos, novidades e alertas.
- Enviar e remover imagens no Storage.

## Build de produção

\`\`\`bash
npm run build
npm run preview
\`\`\`

O workflow **DVX.exe CI** também executa a instalação e o build a cada push em \`main\`.

## Limites importantes

- O site organiza e distribui links cadastrados pelo administrador. Ele não hospeda nem verifica automaticamente instaladores de terceiros.
- A contagem de downloads é uma métrica de cliques registrados pelo site, não uma confirmação de instalação concluída.
- Confirmação de e-mail depende da configuração do Supabase Auth.
- Favoritos e histórico só sincronizam quando o usuário está conectado.
- A publicação online ainda depende de configurar um serviço de hospedagem (por exemplo, Vercel ou Netlify) e as variáveis de ambiente desse serviço.
