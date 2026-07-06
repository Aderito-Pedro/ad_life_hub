# Painel Administrativo — Análise (Fase 1)

## Decisões de arquitetura (confirmadas)
- **App independente**: `lifehub_admin`, novo projecto Rails (Hotwire/Turbo/Stimulus + Tailwind), sem qualquer acesso directo à base de dados do `ad_life_hub`. Comunica **só via HTTP** com a API existente, autenticando-se como qualquer outro cliente (JWT + refresh token), tal como a app Flutter. Isto mantém as três aplicações genuinamente independentes — o admin podia, em teoria, correr contra a API sem saber que é Rails do outro lado.
- **Âmbito desta fase**: só as secções com dados reais no backend — Dashboard, Gestão de Utilizadores (RBAC), Gestão de Catálogo (Categorias/Produtos), Gestão de Pedidos/Pagamentos (com reembolso), Auditoria/Logs. Serviços, Parceiros, Empresas, CMS, Notificações, Relatórios e Configurações ficam para quando os respectivos módulos de negócio existirem na API — construir UI de admin para dados inexistentes seria assumir informação, o que foi explicitamente proibido.

## Parte A — o que falta na API para o admin funcionar
A API já tem `orders`/`payments`/`audit_logs` prontos para staff. Faltam:
- **RF01** Listar/consultar/actualizar utilizadores (mudar `role`/`status`) — só staff.
- **RF02** CRUD de categorias e produtos — só staff.
- **RF03** Endpoint agregado de estatísticas para o dashboard (contagens/somas) — evita que o admin tenha de agregar do lado do cliente.

### Regras de negócio
- RN01 Só `admin` pode alterar o `role` de outro utilizador (evita que um `operator` se promova a `admin` através de outro operador).
- RN02 `supervisor`/`operator`/`admin` podem suspender/reactivar contas (`status`).
- RN03 Um utilizador nunca pode alterar o seu próprio `role` via este endpoint (evita auto-promoção).
- RN04 Toda a mutação administrativa (mudança de role/status, CRUD de catálogo) gera um registo de auditoria com o autor.

### Endpoints novos
```
GET    /api/v1/admin/dashboard
GET    /api/v1/admin/users            (paginado, filtro por role/status/email)
GET    /api/v1/admin/users/:id
PATCH  /api/v1/admin/users/:id
GET    /api/v1/admin/categories
POST   /api/v1/admin/categories
PATCH  /api/v1/admin/categories/:id
GET    /api/v1/admin/products
POST   /api/v1/admin/products
PATCH  /api/v1/admin/products/:id
```

## Parte B — app `lifehub_admin`

### Casos de uso
UC01 Staff autentica-se (só `staff?`; clientes/parceiros/prestadores são rejeitados nesta app).
UC02 Staff vê o dashboard com KPIs.
UC03 Staff gere utilizadores (muda estado/role conforme RN01-03).
UC04 Staff gere catálogo (categorias/produtos).
UC05 Staff consulta pedidos/pagamentos e processa reembolsos.
UC06 Staff consulta o registo de auditoria.

### Arquitetura
```
lifehub_admin (Rails, Hotwire+Tailwind)
  Sessão do browser guarda { access_token, refresh_token } cifrados (Rails encrypted session)
  Admin::ApiClient — wrapper Faraday sobre a API, injeta Bearer token,
    faz refresh automático em 401 (mesma semântica que o interceptor Dio do Flutter)
  Controladores renderizam Turbo Frames/Streams; nenhum modelo ActiveRecord
    de negócio — só chamadas à API.
```

### Sequência (login)
```
Staff → Admin: POST /login (email, password)
Admin → API: POST /api/v1/login
API → Admin: { user, token, refresh_token }
Admin: rejeita se !user.staff? ; caso contrário guarda tokens na sessão
Admin → Staff: redirect /dashboard
```
