# LifeHub Angola

LifeHub Angola é uma SuperApp empresarial preparada para Angola, com foco em autenticidade, escalabilidade, segurança e evolução modular.

## Stack inicial
- Ruby on Rails 8.1
- PostgreSQL
- JWT
- Pundit
- Sidekiq/Redis
- Docker

## Fase 1 implementada
- Modelo de utilizador com autenticação segura
- Roles e estados de conta
- API de registo e login
- JWT
- Testes de modelo e API

## Como testar
```bash
bundle install
bundle exec rails db:create db:migrate
bundle exec rails test
```
