Rswag::Ui.configure do |c|
  # List the Swagger endpoints that you want to be documented through the
  # swagger-ui. The first parameter is the path (absolute or relative to the UI
  # host) to the corresponding endpoint and the second is a title that will be
  # displayed in the document selector.
  # NOTE: If you're using rspec-api to expose Swagger files
  # (under openapi_root) as JSON or YAML endpoints, then the list below should
  # correspond to the relative paths for those endpoints.

  c.openapi_endpoint "/api-docs/v1/swagger.yaml", "API V1 Docs"

  # Em produção a documentação fica protegida por Basic Auth — não deve ser
  # totalmente pública. Em desenvolvimento/teste fica aberta para facilitar
  # o trabalho das equipas Flutter/Admin.
  if Rails.env.production?
    c.basic_auth_enabled = true
    c.basic_auth_credentials(
      Rails.application.credentials.dig(:swagger, :username) || ENV.fetch("SWAGGER_USERNAME", "lifehub"),
      Rails.application.credentials.dig(:swagger, :password) || ENV.fetch("SWAGGER_PASSWORD") { SecureRandom.hex(16) }
    )
  end
end
