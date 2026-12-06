require "rails_helper"

RSpec.describe PokeApi::Client do
  subject(:client) { described_class.new }

  let(:base_url) { "https://pokeapi.co/api/v2" }

  describe "#pokemon" do
    context "APIが200を返す場合" do
      it "パース済みのJSONを返す" do
        stub_request(:get, "#{base_url}/pokemon/1").to_return(status: 200, body: { id: 1, height: 7 }.to_json)
        expect(client.pokemon(1)).to eq("id" => 1, "height" => 7)
      end
    end

    context "APIが404を返す場合" do
      it "PokeApi::Errorを送出する" do
        stub_request(:get, "#{base_url}/pokemon/999").to_return(status: 404, body: "Not Found")
        expect { client.pokemon(999) }.to raise_error(PokeApi::Error, /404/)
      end
    end

    context "APIが500を返す場合" do
      it "PokeApi::Errorを送出する" do
        stub_request(:get, "#{base_url}/pokemon/1").to_return(status: 500, body: "")
        expect { client.pokemon(1) }.to raise_error(PokeApi::Error, /500/)
      end
    end

    context "通信がタイムアウトする場合" do
      it "PokeApi::Errorを送出する" do
        stub_request(:get, "#{base_url}/pokemon/1").to_timeout
        expect { client.pokemon(1) }.to raise_error(PokeApi::Error)
      end
    end
  end

  describe "#species" do
    context "APIが200を返す場合" do
      it "pokemon-speciesのJSONを返す" do
        stub_request(:get, "#{base_url}/pokemon-species/1").to_return(status: 200, body: { id: 1 }.to_json)
        expect(client.species(1)).to eq("id" => 1)
      end
    end
  end

  describe "#type" do
    context "タイプ名を指定した場合" do
      it "typeのJSONを返す" do
        stub_request(:get, "#{base_url}/type/grass").to_return(status: 200, body: { name: "grass" }.to_json)
        expect(client.type("grass")).to eq("name" => "grass")
      end
    end
  end
end
