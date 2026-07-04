require "rack/auth/basic"

# O rswag-api serve o ficheiro OpenAPI cru em /api-docs/v1/swagger.yaml sem
# qualquer autenticação própria — o Basic Auth do rswag-ui (rswag_ui.rb)
# só protege a página HTML, não o ficheiro. Em produção, protegemos aqui
# todo o prefixo /api-docs ao nível do middleware.
class SwaggerBasicAuth
  def initialize(app)
    @app = app
    @username = Rails.application.credentials.dig(:swagger, :username) || ENV.fetch("SWAGGER_USERNAME", "lifehub")
    @password = Rails.application.credentials.dig(:swagger, :password) || ENV.fetch("SWAGGER_PASSWORD") { SecureRandom.hex(16) }
  end

  def call(env)
    return @app.call(env) unless env["PATH_INFO"].start_with?("/api-docs")

    request = Rack::Auth::Basic::Request.new(env)
    if request.provided? && request.basic? && authorized?(*request.credentials)
      @app.call(env)
    else
      [ 401, { "WWW-Authenticate" => 'Basic realm="LifeHub API Docs"', "Content-Type" => "text/plain" }, [ "Autenticação necessária" ] ]
    end
  end

  private

  def authorized?(username, password)
    ActiveSupport::SecurityUtils.secure_compare(username, @username) &
      ActiveSupport::SecurityUtils.secure_compare(password, @password)
  end
end

Rails.application.config.middleware.insert_before Rack::Runtime, SwaggerBasicAuth if Rails.env.production?
