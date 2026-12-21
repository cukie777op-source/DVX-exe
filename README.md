# DVX.exe

**Digital Discovery**: uma central de descoberta e distribuição de aplicativos, jogos e sites, com catálogo público, contas e console administrativo.

## Stack

- React 19 + Vite 6
- Supabase Auth, PostgreSQL, Row Level Security e Storage
- Lucide React
- GitHub Actions para build de produção

## Rodar localmente

1. Instale Node.js 22 ou superior.
2. Baixe ou clone este repositório.
3. Na pasta do projeto, execute \`npm install\`.
4. Copie \`.env.example\` para \`.env.local\`.
5. Preencha \`VITE_SUPABASE_URL\` e \`VITE_SUPABASE_ANON_KEY\` usando a URL do projeto e sua chave **publishable**.
6. Execute \`npm run dev\` e abra o endereço local mostrado pelo Vite.

O arquivo \`.env.local\` está no \`.gitignore\`. Nunca coloque a chave \`service_role\` no frontend, em variáveis \`VITE_*\` ou no GitHub.

## Configurar o Supabase

1. Abra o SQL Editor do projeto correto.
2. Execute o arquivo completo \`supabase/schema.sql\`. Ele cria as tabelas novas e aplica as alterações de estrutura necessárias.
3. Em **Authentication → Providers**, mantenha habilitado o provedor Email.
4. Crie a conta proprietária no próprio site, usando **Entrar / criar conta**.
5. Em **Authentication → Users**, copie o UUID dessa conta e promova apenas o proprietário:

\`\`\`sql
UPDATE public.profiles
SET role = 'admin'
WHERE id = 'UUID_DA_CONTA_PROPRIETARIA';
\`\`\`

Contas novas começam sempre como \`role = 'user'\`. O cadastro público nunca concede acesso administrativo.

### Segurança

- Row Level Security habilitada nas tabelas.
- Usuários só podem consultar e editar os campos permitidos do próprio perfil.
- O cliente web não tem permissão para alterar a coluna \`role\`.
- Favoritos, notificações e histórico de downloads são isolados por usuário.
- Só administradores gerenciam catálogo, versões, banners, comunicados, imagens e arquivos.
- Buckets públicos permitem leitura dos arquivos publicados; upload e remoção exigem perfil administrativo.
- Arquivos de instalação enviados ao bucket dvx-files têm limite configurado de até 50 MB no plano gratuito do Supabase; imagens continuam limitadas a 5 MB.

## Funcionalidades

### Descoberta e catálogo
- Apps, jogos e sites.
- Busca por nome, descrição, desenvolvedor e tags.
- Filtros por categoria e favoritos.
- Ordenação por recentes, populares e nome.
- Prateleiras de destaque, mais baixados, novidades, atualizados e itens vistos recentemente.
- Cards com imagem, versão, tamanho e contagem de downloads.
- Página de detalhes com compatibilidade e histórico de versões.
- Temas Abismo, Oceânico, Crimson, Gold, Flame e Aurora.
- Cursor auxiliar deslizante em computadores, sem ocultar o cursor original.
- Tutorial de primeiro acesso, layout responsivo e página 404 própria.

### Contas
- Cadastro e login por e-mail.
- Perfil com nome de exibição e avatar por URL.
- Distintivos de perfil por participação, favoritos e downloads registrados.
- Métricas pessoais de favoritos e downloads.
- Favoritos sincronizados no Supabase quando conectado; favoritos locais para visitantes.
- Histórico dos últimos downloads da conta.
- Notificações quando uma versão mais recente é publicada para um item favoritado.

### Console administrativo
- Indicadores de apps, jogos, sites, versões, imagens e downloads.
- Console de comunidade com lista de contas recentes, funções e inventário de arquivos dos buckets dvx-files e dvx-images.
- Gráfico de popularidade e lista dos últimos downloads.
- Criar, editar, publicar e excluir publicações.
- Gerenciar versões, changelog, data, tamanho, link e versão mais recente.
- Registrar contagens de downloads no app e em cada versão.
- Criar, ativar e excluir banners.
- Publicar comunicados informativos, novidades e alertas.
- Biblioteca de PNGs com pesquisa, pastas, dimensões, tamanho, cópia de URL, seleção, upload direto, substituição e exclusão.
- Painel de identidade visual para definir logo, ícone do navegador e imagem de fundo usando itens da biblioteca.
- Upload de pacotes de até 50 MB diretamente no Storage e links externos para pacotes maiores.

## Build de produção

\`\`\`bash
npm run build
npm run preview
\`\`\`

O workflow **DVX.exe CI** valida a instalação e o build a cada atualização na branch principal.

## Limites e observações

- O DVX.exe organiza links cadastrados pelo administrador. Não hospeda, inspeciona ou verifica automaticamente instaladores de terceiros.
- A contagem representa downloads iniciados pelo site, não instalações concluídas.
- A confirmação de e-mail depende da configuração do Supabase Auth.
- Favoritos e histórico sincronizam quando o usuário está conectado.
- A publicação online usa a configuração pronta de Vercel ou Netlify presente no repositório. Na plataforma de hospedagem, configure o comando `npm run build`, a pasta `dist` e as variáveis `VITE_SUPABASE_URL` e `VITE_SUPABASE_ANON_KEY`. No Supabase, em **Authentication → URL Configuration**, atualize o Site URL e adicione o domínio publicado às Redirect URLs para confirmação de e-mail funcionar corretamente.
