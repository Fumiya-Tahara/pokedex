require "net/http"

module PokeApi
  class Client
    BASE_URL = "https://pokeapi.co/api/v2".freeze
    TIMEOUT_SECONDS = 10

    def pokemon(number)
      get("pokemon/#{number}")
    end

    def species(number)
      get("pokemon-species/#{number}")
    end

    def type(name)
      get("type/#{name}")
    end

    private

    def get(path)
      uri = URI("#{BASE_URL}/#{path}")
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true,
                                 open_timeout: TIMEOUT_SECONDS, read_timeout: TIMEOUT_SECONDS) do |http|
        http.get(uri.request_uri)
      end
      raise Error, "GET #{uri} failed with #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    rescue SocketError, SystemCallError, Timeout::Error, IOError, OpenSSL::SSL::SSLError, JSON::ParserError => e
      raise Error, "GET #{uri} failed: #{e.class}: #{e.message}"
    end
  end
end
