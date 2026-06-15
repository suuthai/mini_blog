require "net/http"
require "json"

class BrevoDelivery
  def initialize(settings = {})
    @api_key = settings[:api_key] || ENV["BREVO_API_KEY"]
  end

  def deliver!(mail)
    uri = URI("https://api.brevo.com/v3/smtp/email")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(uri)
    request["api-key"] = @api_key
    request["Content-Type"] = "application/json"
    request["Accept"] = "application/json"

    body = {
      sender: { email: mail.from.first },
      to: mail.to.map { |addr| { email: addr } },
      subject: mail.subject,
      textContent: mail.text_part&.body&.decoded || mail.body&.decoded
    }
    body[:htmlContent] = mail.html_part.body.decoded if mail.html_part

    request.body = body.to_json

    response = http.request(request)
    raise "Brevo API error: #{response.code} #{response.body}" unless response.is_a?(Net::HTTPSuccess)
  end
end

ActionMailer::Base.delivery_methods =
  ActionMailer::Base.delivery_methods.merge(brevo: BrevoDelivery).freeze

ActionMailer::Base.instance_eval do
  def brevo_settings
    {}
  end
end
