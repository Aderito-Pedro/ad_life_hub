# LifeHub Angola - Arquitetura Inicial

## Visão
LifeHub Angola é uma SuperApp para Angola, estruturada em três aplicações independentes:
- Mobile Flutter para cidadãos
- Admin Rails para operadores e administradores
- API Rails para lógica de negócio centralizada

## Fase 1 entregue
- Modelo de utilizador com autenticação segura
- Roles: customer, operator, supervisor, admin, partner, service_provider
- Registo e login via API JSON
- JWT para acesso autenticado
- Proteção básica de API e validações de segurança

## Próximas fases
1. Gestão de perfis e dispositivos
2. Marketplace e catálogo
3. Serviços domésticos e agenda
4. Pagamentos e carteira digital
5. Painel administrativo avançado

## Decisões técnicas
- Rails API-first com autenticação JWT
- PostgreSQL como base de dados principal
- Service objects para regras de negócio
- Pundit como base para políticas de autorização
- Arquitetura preparada para evolução modular
