# Módulo Pagamentos — Análise Funcional (Fase 2)

## 0. Estado actual (baseline)

- `Payment` é 1:1 com `Order` (unicidade em `order_id`), criado sincronamente em `PaymentsController#create`.
- `Payments::GatewayClient` é um mock fixo — devolve sempre `status: "pending"` e um `redirect_url` fictício.
- **Não existe confirmação**: o pagamento nunca transita para `approved`/`failed` depois de criado — não há webhook, nem endpoint de consulta.
- **Bug estrutural**: a unicidade `order_id` em `payments` impede qualquer nova tentativa depois de uma falha — uma encomenda com pagamento falhado fica permanentemente impagável.
- `Order.payment_status`/`Order.status` nunca são actualizados a partir do pagamento.
- Sem reembolsos, sem histórico de tentativas, sem idempotência, sem validação de assinatura de callback.

## 1. Requisitos funcionais

| ID | Requisito |
|---|---|
| RF01 | Cliente inicia pagamento de uma encomenda `pending`/`unpaid` |
| RF02 | Gateway é plugável (interface comum) — hoje mock, amanhã Multicaixa Express/EMIS, referência Multicaixa, transferência |
| RF03 | Sistema confirma pagamento via webhook assinado do gateway |
| RF04 | Cliente pode reiniciar pagamento após falha, sem limite artificial da BD |
| RF05 | Estado da encomenda sincroniza automaticamente com o estado do pagamento (`paid`/`failed`) |
| RF06 | Histórico completo de tentativas de pagamento por encomenda (auditoria) |
| RF07 | Staff pode reembolsar (total) um pagamento aprovado |
| RF08 | Iniciar pagamento é idempotente — pedidos repetidos não duplicam cobrança enquanto uma tentativa estiver `pending` |
| RF09 | Endpoint de consulta de estado do pagamento |
| RF10 | Endpoint de reembolso restrito a staff, com registo de quem o processou |

## 2. Regras de negócio

- **RN01** Só é possível iniciar pagamento se a encomenda pertencer ao utilizador (ou staff), não estiver cancelada e não tiver pagamento aprovado.
- **RN02** Uma encomenda tem **um** `Payment` (agregado do estado actual) e **N** `PaymentTransaction` (log imutável de cada tentativa).
- **RN03** Ao aprovar uma transação → `payment.approved!`, `order.payment_status = paid`, `order.status = paid` (se ainda `pending`).
- **RN04** Ao falhar uma transação → `payment` volta a `pending`/`failed` consoante o caso, permitindo nova tentativa (nova `PaymentTransaction`) enquanto a encomenda não estiver paga/cancelada.
- **RN05** Reembolso só é permitido sobre pagamento `approved`, uma única vez, dentro de 30 dias da aprovação, apenas por `staff?`.
- **RN06** O valor cobrado tem de ser exactamente igual a `order.total_amount` no momento da iniciação (evita adulteração de preço).
- **RN07** Webhooks não autenticados (assinatura inválida) são rejeitados com `401` e registados em log — nunca alteram estado.
- **RN08** Enquanto existir uma `PaymentTransaction` `pending` para a encomenda, não é permitido iniciar outra (idempotência).

## 3. Casos de uso

- UC01 — Iniciar pagamento (cliente)
- UC02 — Confirmar pagamento via webhook (gateway → sistema)
- UC03 — Consultar estado do pagamento (cliente)
- UC04 — Repetir pagamento após falha (cliente)
- UC05 — Reembolsar pagamento (staff)
- UC06 — Consultar histórico de transações de uma encomenda (staff)

## 4. Histórias de utilizador

1. Como **cliente**, quero iniciar o pagamento da minha encomenda para concluir a compra.
2. Como **cliente**, quero saber se o meu pagamento foi aprovado ou falhou, para decidir o próximo passo.
3. Como **cliente**, quero poder tentar pagar novamente se a tentativa anterior falhou, sem ficar bloqueado.
4. Como **operador/admin**, quero reembolsar um pagamento aprovado quando uma encomenda é cancelada validamente.
5. Como **sistema**, quero confirmar pagamentos automaticamente via webhook, sem intervenção manual.

## 5. Arquitetura

```
Order 1───1 Payment 1───N PaymentTransaction
                │
                └── (approved, once) 1───1 Refund

Payments::Gateways::Base            (interface: #initiate, #verify_webhook!)
  └── Payments::Gateways::MockGateway   (implementação actual, determinística)

Payments::InitiatePayment   — cria/reutiliza Payment, valida RN01/RN06/RN08, chama gateway, grava PaymentTransaction
Payments::ConfirmPayment    — valida assinatura (RN07), aplica RN03/RN04 numa transacção BD
Payments::RefundPayment     — valida RN05, chama gateway.refund, grava Refund
```

### Sequência — iniciar + confirmar

```
Cliente → API: POST /orders/:id/payments
API → InitiatePayment: valida encomenda, cria PaymentTransaction(pending)
API → Gateway: initiate(amount, reference)
Gateway → API: {reference, redirect_url}
API → Cliente: 201 {payment, redirect_url}

Gateway → API: POST /webhooks/payments/:provider (assinado)
API → ConfirmPayment: verifica assinatura
ConfirmPayment → DB: transacção { payment.approved!, order.paid! }
API → Gateway: 200 OK
```

## 6. Modelo ER (alterações)

- `payments`: remover unicidade rígida de `order_id` (mantém-se 1:1 lógico, mas passa a poder ser recriado/actualizado por transação); adicionar `precision: 12, scale: 2, null: false` a `amount` (corrige gap de severidade alta já identificado na revisão).
- **Nova tabela** `payment_transactions`: `payment_id FK`, `provider`, `reference`, `status`, `amount (12,2)`, `raw_response jsonb`, `failure_reason`, timestamps. Índice único em `(provider, reference)`.
- **Nova tabela** `refunds`: `payment_id FK (unique)`, `amount (12,2)`, `reason`, `status`, `processed_by_id FK → users`, timestamps.
- `payments.status` ganha o valor `refunded` (já existe no enum).

## 7. Protótipo de contrato API

```
POST   /api/v1/orders/:id/payments        → inicia/repete pagamento
GET    /api/v1/orders/:id/payments        → estado actual + histórico resumido
POST   /api/v1/webhooks/payments/:provider → callback do gateway (público, assinado, rate-limited)
POST   /api/v1/payments/:id/refund        → staff-only
```

## 8. Fora de âmbito nesta fase

- Integração real com Multicaixa Express/EMIS (requer credenciais de comerciante) — a interface `Gateways::Base` fica pronta para isso; hoje só `MockGateway`.
- Notificações push ao cliente sobre mudança de estado (módulo Notificações ainda não existe) — fica como TODO explícito, não implementação silenciosa.
- Pagamento parcial/faseado — fora de âmbito, reembolso é sempre total.
