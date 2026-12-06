require "rails_helper"
require "rake"

RSpec.describe "pokedex:import" do
  let(:base_url) { "https://pokeapi.co/api/v2" }
  let(:task) { Rake::Task["pokedex:import"] }

  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("pokedex:import")
  end

  before do
    task.reenable
    allow($stdout).to receive(:puts)

    (1..151).each do |n|
      stub_request(:get, "#{base_url}/pokemon/#{n}").to_return(status: 200, body: {
        height: 7, weight: 69,
        types: [ { slot: 1, type: { name: "normal" } } ],
        sprites: { other: { "official-artwork": { front_default: "https://example.com/#{n}.png" } } }
      }.to_json)
      stub_request(:get, "#{base_url}/pokemon-species/#{n}").to_return(status: 200, body: {
        names: [ { language: { name: "ja" }, name: "ポケモン#{n}" }, { language: { name: "en" }, name: "Pokemon#{n}" } ],
        genera: [ { language: { name: "ja" }, genus: "ぶんるい" } ],
        flavor_text_entries: [ { language: { name: "ja" }, flavor_text: "せつめい" } ]
      }.to_json)
    end
    stub_request(:get, "#{base_url}/type/normal").to_return(status: 200, body: {
      names: [ { language: { name: "ja" }, name: "ノーマル" } ]
    }.to_json)
  end

  context "全151匹のAPIレスポンスが正常な場合" do
    it "151件のPokemonが登録される" do
      task.invoke
      expect(Pokemon.count).to eq(151)
    end
  end

  context "続けて2回実行した場合" do
    it "件数が151件のまま変わらない(冪等)" do
      task.invoke
      task.reenable
      expect { task.invoke }.not_to change(Pokemon, :count)
    end
  end

  context "途中の1匹でAPIがエラーになる場合" do
    it "例外で中断する" do
      stub_request(:get, "#{base_url}/pokemon/10").to_return(status: 500, body: "")
      expect { task.invoke }.to raise_error(PokeApi::Error)
    end
  end
end
