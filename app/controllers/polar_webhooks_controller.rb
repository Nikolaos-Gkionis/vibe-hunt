class PolarWebhooksController < ApplicationController
  allow_unauthenticated_access
  skip_before_action :verify_authenticity_token, only: :create

  def create
    raw_body = request.body.read
    request.body.rewind
    headers = request.headers

    unless Polar::StandardWebhooks.verified?(raw_body, headers)
      head :unauthorized
      return
    end

    outcome = Polar::WebhookProcessor.call(raw_body)
    head(outcome == :ignored ? :ok : :ok)
  rescue JSON::ParserError
    head :bad_request
  end
end
