# Be sure to restart your server when you modify this file.

# Define an application-wide content security policy.
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

# O endpoint /api/* é consumido pela app móvel (JSON puro, sem HTML/JS), mas
# config.api_only = false porque este processo também servirá o futuro painel
# administrativo (Hotwire/Turbo/Stimulus). Definimos uma CSP restritiva desde
# já para mitigar XSS nessas views HTML.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.font_src    :self, :https, :data
    policy.img_src     :self, :https, :data
    policy.object_src  :none
    policy.script_src  :self, :https
    policy.style_src   :self, :https
    policy.connect_src :self, :https
    policy.base_uri    :none
    policy.frame_ancestors :none
  end

  # Gera nonces de sessão para importmap/scripts/estilos inline permitidos.
  config.content_security_policy_nonce_generator = ->(request) { request.session.id.to_s }
  config.content_security_policy_nonce_directives = %w[script-src style-src]
end
