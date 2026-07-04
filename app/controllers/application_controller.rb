class ApplicationController < ActionController::Base
  protect_from_forgery with: :null_session
  skip_before_action :verify_authenticity_token, if: :json_request?

  allow_browser versions: :modern
  stale_when_importmap_changes

  private

  def json_request?
    request.format.json? || request.content_type.to_s.include?("application/json")
  end
end
