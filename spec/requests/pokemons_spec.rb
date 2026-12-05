require "rails_helper"

RSpec.describe "Pokemons", type: :request do
  describe "GET /" do
    subject { get root_path, params: params }

    let(:params) { {} }
    let(:cards) { response.parsed_body.css(".pokemon-card") }
    let(:card_names) { cards.css(".pokemon-card__name").map { |node| node.text.strip } }
    let(:search_field) { response.parsed_body.at_css("input[name=q]") }

    context "when pokemons exist" do
      let!(:ivysaur) { create(:pokemon, national_number: 2, name: "フシギソウ") }
      let!(:bulbasaur) { create(:pokemon, national_number: 1, name: "フシギダネ") }

      before { create(:pokemon_type, pokemon: bulbasaur, type: create(:type, name: "くさ")) }

      it "lists them in national number order with image, number, name, types and a link to the detail page" do
        subject
        expect(response).to have_http_status(:ok)
        expect(card_names).to eq [ "フシギダネ", "フシギソウ" ]
        card = cards.first
        expect(card.at_css("img")["src"]).to eq bulbasaur.image_url
        expect(card.text).to include("No.001", "くさ")
        expect(card.at_css("a")["href"]).to eq pokemon_path(bulbasaur.national_number)
      end
    end

    context "when a pokemon has two types" do
      before do
        pokemon = create(:pokemon)
        create(:pokemon_type, pokemon: pokemon, type: create(:type, name: "どく"), slot: 2)
        create(:pokemon_type, pokemon: pokemon, type: create(:type, name: "くさ"), slot: 1)
      end

      it "shows the types in slot order" do
        subject
        expect(cards.css(".type").map(&:text)).to eq [ "くさ", "どく" ]
      end
    end

    context "when a pokemon has no image_url" do
      before { create(:pokemon, image_url: nil) }

      it "shows a placeholder instead of an image" do
        subject
        expect(response).to have_http_status(:ok)
        expect(cards.css("img")).to be_empty
        expect(cards.first.at_css(".pokemon-image--missing").text.strip).to eq "No Image"
      end
    end

    context "when no pokemon is registered" do
      it "shows an empty message" do
        subject
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body.text).to include("ポケモンが登録されていません")
      end
    end

    context "with many pokemons" do
      def create_pokemon_with_type
        create(:pokemon_type)
      end

      def count_queries
        count = 0
        counter = ->(*, payload) { count += 1 unless %w[SCHEMA TRANSACTION].include?(payload[:name]) }
        ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
        count
      end

      it "does not increase the number of queries with the number of pokemons" do
        create_pokemon_with_type
        baseline = count_queries { get root_path }
        3.times { create_pokemon_with_type }

        expect(count_queries { subject }).to eq baseline
      end
    end

    context "with a Japanese name keyword" do
      let(:params) { { q: "フシギ" } }

      before do
        create(:pokemon, name: "フシギダネ")
        create(:pokemon, name: "ヒトカゲ")
      end

      it "shows only matching pokemons and keeps the keyword in the form" do
        subject
        expect(card_names).to eq [ "フシギダネ" ]
        expect(search_field["value"]).to eq "フシギ"
      end
    end

    context "with an English name keyword" do
      let(:params) { { q: "bulba" } }

      before do
        create(:pokemon, name: "フシギダネ", name_en: "Bulbasaur")
        create(:pokemon, name: "ヒトカゲ", name_en: "Charmander")
      end

      it "shows only matching pokemons" do
        subject
        expect(card_names).to eq [ "フシギダネ" ]
      end
    end

    context "with a keyword that matches nothing" do
      let(:params) { { q: "そんざいしない" } }

      before { create(:pokemon) }

      it "shows zero results and a link to clear the search" do
        subject
        expect(response).to have_http_status(:ok)
        expect(cards).to be_empty
        expect(response.parsed_body.text).to include("条件に一致するポケモンはいません")
        expect(response.parsed_body.at_css("a.search-form__clear")["href"]).to eq root_path
      end
    end

    context "with a LIKE wildcard keyword" do
      let(:params) { { q: "%" } }

      before { create(:pokemon) }

      it "treats it literally" do
        subject
        expect(response).to have_http_status(:ok)
        expect(cards).to be_empty
      end
    end

    context "with a keyword that is not a string" do
      let(:params) { { q: [ "a" ] } }

      before { create(:pokemon) }

      it "ignores it and shows all pokemons" do
        subject
        expect(response).to have_http_status(:ok)
        expect(cards.size).to eq 1
      end
    end

    context "with a type filter" do
      let(:grass) { create(:type, name: "くさ") }
      let(:params) { { type: grass.id } }

      before do
        bulbasaur = create(:pokemon, name: "フシギダネ")
        create(:pokemon_type, pokemon: bulbasaur, type: grass, slot: 1)
        create(:pokemon_type, pokemon: bulbasaur, type: create(:type, name: "どく"), slot: 2)
        create(:pokemon_type, pokemon: create(:pokemon, name: "ヒトカゲ"), type: create(:type, name: "ほのお"))
      end

      it "shows only pokemons of that type with all of their types, and keeps the type selected" do
        subject
        expect(card_names).to eq [ "フシギダネ" ]
        expect(cards.css(".type").map(&:text)).to eq [ "くさ", "どく" ]
        expect(response.parsed_body.css("select[name=type] option[selected]").map(&:text)).to eq [ "くさ" ]
      end
    end

    context "with both a keyword and a type filter" do
      let(:grass) { create(:type, name: "くさ") }
      let(:params) { { q: "フシギ", type: grass.id } }

      before do
        create(:pokemon_type, pokemon: create(:pokemon, name: "フシギダネ"), type: grass)
        create(:pokemon_type, pokemon: create(:pokemon, name: "ナゾノクサ"), type: grass)
        create(:pokemon, name: "フシギソウ")
      end

      it "shows only pokemons matching both" do
        subject
        expect(card_names).to eq [ "フシギダネ" ]
      end
    end

    context "with a blank keyword and a blank type" do
      let(:params) { { q: "", type: "" } }

      before { create_list(:pokemon, 2) }

      it "shows all pokemons" do
        subject
        expect(cards.size).to eq 2
      end
    end

    context "with a type id that does not exist" do
      let(:params) { { type: "999999" } }

      before { create(:pokemon_type) }

      it "shows zero results" do
        subject
        expect(response).to have_http_status(:ok)
        expect(cards).to be_empty
      end
    end
  end

  describe "GET /pokemons/:national_number" do
    subject { get "/pokemons/#{national_number}" }

    let(:page) { response.parsed_body }
    let(:prev_link) { page.at_css("a[rel=prev]") }
    let(:next_link) { page.at_css("a[rel=next]") }

    context "when the pokemon exists" do
      let(:pokemon) { create(:pokemon, national_number: 25, name: "ピカチュウ", name_en: "Pikachu", genus: "ねずみポケモン", flavor_text: "でんきを ためこむ。", height: 0.4, weight: 6.0) }
      let(:national_number) { pokemon.national_number }

      before { create(:pokemon_type, pokemon: pokemon, type: create(:type, name: "でんき")) }

      it "shows image, number, name, genus, types, height, weight and flavor text" do
        subject
        expect(response).to have_http_status(:ok)
        expect(page.at_css(".pokemon-detail img")["src"]).to eq pokemon.image_url
        expect(page.at_css(".pokemon-detail").text).to include("No.025", "ピカチュウ", "Pikachu", "ねずみポケモン", "でんき", "0.4 m", "6.0 kg", "でんきを ためこむ。")
      end
    end

    context "when the pokemon has previous and next pokemons" do
      let(:national_number) { 2 }

      before { [ 1, 2, 3, 4 ].each { |n| create(:pokemon, national_number: n) } }

      it "links to both neighbors" do
        subject
        expect(prev_link["href"]).to eq pokemon_path(1)
        expect(next_link["href"]).to eq pokemon_path(3)
      end
    end

    context "when the pokemon is the first one" do
      let(:national_number) { 1 }

      before { [ 1, 2 ].each { |n| create(:pokemon, national_number: n) } }

      it "links only to the next pokemon" do
        subject
        expect(response).to have_http_status(:ok)
        expect(prev_link).to be_nil
        expect(next_link["href"]).to eq pokemon_path(2)
      end
    end

    context "when the pokemon is the last one" do
      let(:national_number) { 151 }

      before { [ 150, 151 ].each { |n| create(:pokemon, national_number: n) } }

      it "links only to the previous pokemon" do
        subject
        expect(response).to have_http_status(:ok)
        expect(prev_link["href"]).to eq pokemon_path(150)
        expect(next_link).to be_nil
      end
    end

    context "when optional attributes are nil" do
      let(:national_number) { create(:pokemon, name_en: nil, genus: nil, flavor_text: nil, image_url: nil).national_number }

      it "responds successfully with a placeholder image" do
        subject
        expect(response).to have_http_status(:ok)
        expect(page.css(".pokemon-detail img")).to be_empty
        expect(page.at_css(".pokemon-detail .pokemon-image--missing")).to be_present
      end
    end

    context "when the national number does not exist" do
      let(:national_number) { 999 }

      it "responds with 404" do
        subject
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when the national number is not numeric" do
      let(:national_number) { "1abc" }

      before { create(:pokemon, national_number: 1) }

      it "responds with 404" do
        subject
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
