require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module AdLifeHub
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.api_only = false
    config.time_zone = "Africa/Luanda"
    config.i18n.available_locales = %i[en pt]
    config.i18n.default_locale = :en
    config.autoload_paths << Rails.root.join("app/services")
    config.eager_load_paths << Rails.root.join("app/services")

    # A app móvel usa um cliente HTTP nativo (não está sujeita a CORS). Este
    # bloco só é relevante para clientes browser (painel admin, Swagger UI,
    # ferramentas de desenvolvimento). As origens permitidas vêm de ENV para
    # nunca aceitarmos "*" com um header sensível (Authorization) exposto.
    allowed_origins = ENV.fetch("CORS_ALLOWED_ORIGINS", "http://localhost:3000,http://localhost:5173")
      .split(",").map(&:strip).reject(&:blank?)

    config.middleware.insert_before 0, Rack::Cors do
      allow do
        origins allowed_origins
        resource "/api/*", headers: :any, methods: %i[get post put patch delete options head], expose: [ "Authorization" ]
      end
    end
  end
end
