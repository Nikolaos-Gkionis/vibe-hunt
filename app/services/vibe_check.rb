require "ipaddr"
require "net/http"
require "uri"
require "socket"

class VibeCheck
  CONNECT_TIMEOUT = 10
  READ_TIMEOUT = 25

  Result = Data.define(:ok, :status, :final_url, :content_type, :error, :checked_at) do
    def to_json(*args)
      {
        ok: ok,
        status: status,
        final_url: final_url,
        content_type: content_type,
        error: error,
        checked_at: checked_at
      }.to_json(*args)
    end
  end

  def self.run(url)
    checked_at = Time.current.iso8601
    uri = URI.parse(url)
    raise ArgumentError, "Only HTTP(S) URLs are allowed." unless uri.is_a?(URI::HTTP) && uri.host.present?

    ip = resolve_first_ip(uri.host)
    raise ArgumentError, "Could not resolve host." if ip.blank?
    raise ArgumentError, "URL points to a non-public address." if blocked_ip?(ip)

    response = fetch(uri)
    Result.new(
      ok: response.code.to_i.between?(200, 299),
      status: response.code.to_i,
      final_url: uri.to_s,
      content_type: response["content-type"].to_s.split(";").first,
      error: nil,
      checked_at: checked_at
    )
  rescue StandardError => e
    Result.new(ok: false, status: nil, final_url: nil, content_type: nil, error: e.message, checked_at: checked_at)
  end

  def self.resolve_first_ip(host)
    Addrinfo.getaddrinfo(host, nil, Socket::AF_INET, Socket::SOCK_STREAM).first&.ip_address
  rescue SocketError
    Addrinfo.getaddrinfo(host, nil, Socket::AF_INET6, Socket::SOCK_STREAM).first&.ip_address
  end

  def self.blocked_ip?(ip)
    addr = IPAddr.new(ip)
    addr.loopback? || addr.private? || addr.link_local? || ipv4_mapped_local?(addr)
  rescue IPAddr::InvalidAddressError
    true
  end

  def self.ipv4_mapped_local?(addr)
    addr.ipv4_mapped? && IPAddr.new(addr.ipv4_mapped.to_s).private?
  rescue IPAddr::InvalidAddressError
    false
  end

  def self.fetch(uri)
    Net::HTTP.start(
      uri.host,
      uri.port,
      use_ssl: uri.scheme == "https",
      open_timeout: CONNECT_TIMEOUT,
      read_timeout: READ_TIMEOUT
    ) do |http|
      head = Net::HTTP::Head.new(uri)
      head["user-agent"] = "VibeHuntBot/1.0"
      head["accept"] = "*/*"
      response = http.request(head)
      return response if response.code.to_i != 405 && response.code.to_i != 501

      get = Net::HTTP::Get.new(uri)
      get["user-agent"] = "VibeHuntBot/1.0"
      get["accept"] = "*/*"
      get["range"] = "bytes=0-32767"
      http.request(get)
    end
  end
end
