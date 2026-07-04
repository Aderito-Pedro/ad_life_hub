# Infra Empresarial — Auditoria, Swagger/OpenAPI, Limpeza de dependências

## 1. Auditoria

### Requisitos funcionais
- RF01 Registar eventos de autenticação: registo, login (sucesso/falha), logout, refresh de token.
- RF02 Registar mudanças de estado de pagamentos: iniciado, aprovado, falhado, reembolsado.
- RF03 Registar tentativas de acesso negadas (`Pundit::NotAuthorizedError`).
- RF04 Endpoint só para staff listar auditoria (paginado, filtrável por acção/utilizador) — preparação para o Painel Administrativo.

### Regras de negócio
- RN01 Nunca guardar credenciais/tokens em `metadata`.
- RN02 Auditoria é apenas leitura via API — sem update/destroy expostos (registo imutável, append-only, sem `updated_at`).
- RN03 Falha ao gravar um evento de auditoria nunca pode impedir a operação principal do utilizador — é sempre "best effort" com `rescue` e log local.
- RN04 Acesso à listagem de auditoria restrito a `staff?`.

### Modelo ER
```
audit_logs
  id, user_id (FK users, nullable — acções anónimas/sistema),
  action (string, indexado),
  auditable_type/auditable_id (polimórfico, nullable),
  metadata (jsonb, default {}),
  ip_address, user_agent,
  created_at (sem updated_at — log imutável)
```

### Arquitetura
`Audit::RecordEvent.call(action:, user:, auditable:, metadata:, request:)` — chamado a partir dos controladores (têm acesso natural ao `request`/`current_user`), nunca a partir dos service objects de negócio, para não acoplar lógica de domínio a infraestrutura de log.

## 2. Swagger / OpenAPI

`rswag-api` + `rswag-ui` (sem `rswag-specs`, que exigiria RSpec — o projecto usa Minitest; evita duas frameworks de teste em paralelo). Documento OpenAPI 3.0 escrito à mão em `swagger/v1/openapi.yaml`, servido em `/api-docs`.

## 3. Sidekiq / Redis — decisão arquitetural

**Decisão: remover do Gemfile por agora.** Justificação: nenhum código os usa (ActiveJob já usa `solid_queue`, cache usa `solid_cache`, ambos adequados à escala actual e sem infraestrutura extra a operar). Manter dependências não usadas contraria as próprias regras de qualidade do projecto (DRY/KISS, "não código obsoleto") e aumenta superfície de ataque/CVE sem benefício.

**Critério de reintrodução**: quando existir um caso de uso concreto que `solid_queue` não resolva bem — ex: Notificações a enviar push/email em massa com necessidade de filas dedicadas e prioridades, ou processamento assíncrono de liquidação da Carteira Digital com alto débito. Nessa altura, Sidekiq+Redis voltam a fazer sentido e devem ser reintroduzidos junto com esse módulo, não antes.
