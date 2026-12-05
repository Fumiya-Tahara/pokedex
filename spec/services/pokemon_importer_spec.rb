require "rails_helper"

RSpec.describe PokemonImporter do
  subject(:importer) { described_class.new(client) }

  let(:client) { instance_double(PokeApi::Client) }
  let(:artwork_url) { "https://example.com/official-artwork/1.png" }
  let(:type_slots) { [ [ 1, "grass" ], [ 2, "poison" ] ] }
  let(:species_names) { [ { "language" => { "name" => "ja" }, "name" => "フシギダネ" }, { "language" => { "name" => "en" }, "name" => "Bulbasaur" } ] }
  let(:genera) { [ { "language" => { "name" => "ja" }, "genus" => "たねポケモン" }, { "language" => { "name" => "en" }, "genus" => "Seed Pokémon" } ] }
  let(:flavor_text_entries) { [ { "language" => { "name" => "ja" }, "flavor_text" => "せなかに タネが ある。" } ] }
  let(:pokemon_json) do
    {
      "height" => 7,
      "weight" => 69,
      "types" => type_slots.map { |slot, name| { "slot" => slot, "type" => { "name" => name } } },
      "sprites" => { "other" => { "official-artwork" => { "front_default" => artwork_url } } }
    }
  end
  let(:species_json) { { "names" => species_names, "genera" => genera, "flavor_text_entries" => flavor_text_entries } }
  let(:type_names) { { "grass" => "くさ", "poison" => "どく", "fire" => "ほのお" } }

  before do
    allow(client).to receive(:pokemon).with(1).and_return(pokemon_json)
    allow(client).to receive(:species).with(1).and_return(species_json)
    allow(client).to receive(:type) do |name|
      { "names" => [ { "language" => { "name" => "ja" }, "name" => type_names.fetch(name) } ] }
    end
  end

  describe "#import" do
    context "未登録の番号の場合" do
      it "名前・分類・説明文・画像URL・身長体重を保存する" do
        importer.import(1)
        expect(Pokemon.find_by!(national_number: 1)).to have_attributes(
          name: "フシギダネ", name_en: "Bulbasaur", genus: "たねポケモン",
          flavor_text: "せなかに タネが ある。", image_url: artwork_url
        )
      end
    end

    context "身長・体重がdm/hgで返る場合" do
      it "m/kgに換算して保存する" do
        importer.import(1)
        expect(Pokemon.find_by!(national_number: 1)).to have_attributes(height: BigDecimal("0.7"), weight: BigDecimal("6.9"))
      end
    end

    context "日本語(ja)のデータがある場合" do
      let(:species_names) do
        [ { "language" => { "name" => "ja-hrkt" }, "name" => "ふしぎだね" }, { "language" => { "name" => "ja" }, "name" => "フシギダネ" }, { "language" => { "name" => "en" }, "name" => "Bulbasaur" } ]
      end

      it "ja-hrktよりjaを優先する" do
        importer.import(1)
        expect(Pokemon.find_by!(national_number: 1).name).to eq("フシギダネ")
      end
    end

    context "jaがなくja-hrktのみの場合" do
      let(:species_names) { [ { "language" => { "name" => "ja-hrkt" }, "name" => "フシギダネ" }, { "language" => { "name" => "en" }, "name" => "Bulbasaur" } ] }
      let(:flavor_text_entries) { [ { "language" => { "name" => "ja-hrkt" }, "flavor_text" => "ひらがなの せつめい" } ] }

      it "ja-hrktにフォールバックする" do
        importer.import(1)
        expect(Pokemon.find_by!(national_number: 1)).to have_attributes(name: "フシギダネ", flavor_text: "ひらがなの せつめい")
      end
    end

    context "説明文に改行・改ページを含む場合" do
      let(:flavor_text_entries) { [ { "language" => { "name" => "ja" }, "flavor_text" => "せなかに\nタネが\fある。" } ] }

      it "改行・改ページを除去して保存する" do
        importer.import(1)
        expect(Pokemon.find_by!(national_number: 1).flavor_text).to eq("せなかにタネがある。")
      end
    end

    context "official-artworkがない場合" do
      let(:pokemon_json) { super().merge("sprites" => { "other" => {} }) }

      it "image_urlをnilで保存する" do
        importer.import(1)
        expect(Pokemon.find_by!(national_number: 1).image_url).to be_nil
      end
    end

    context "タイプが2つある場合" do
      it "日本語名のTypeをslot付きで紐付ける" do
        importer.import(1)
        pokemon = Pokemon.find_by!(national_number: 1)
        expect(pokemon.pokemon_types.order(:slot).map { |pt| [ pt.slot, pt.type.name ] }).to eq([ [ 1, "くさ" ], [ 2, "どく" ] ])
      end
    end

    context "同じタイプのポケモンを続けて取り込む場合" do
      before do
        allow(client).to receive(:pokemon).with(2).and_return(pokemon_json)
        allow(client).to receive(:species).with(2).and_return(species_json)
      end

      it "Typeを重複作成しない" do
        importer.import(1)
        expect { importer.import(2) }.not_to change(Type, :count)
      end
    end

    context "登録済みの番号を再取り込みする場合" do
      it "レコードを増やさず内容を更新する" do
        create(:pokemon, national_number: 1, name: "古い名前")
        expect { importer.import(1) }.not_to change(Pokemon, :count)
        expect(Pokemon.find_by!(national_number: 1).name).to eq("フシギダネ")
      end
    end

    context "再取り込みでタイプ構成が変わっている場合" do
      it "紐付けを新しい構成に置き換える" do
        importer.import(1)
        allow(client).to receive(:pokemon).with(1).and_return(pokemon_json.merge("types" => [ { "slot" => 1, "type" => { "name" => "fire" } } ]))
        importer.import(1)
        expect(Pokemon.find_by!(national_number: 1).types.pluck(:name)).to eq([ "ほのお" ])
      end
    end

    context "APIがエラーを返す場合" do
      it "例外を送出しPokemonを作成しない" do
        allow(client).to receive(:species).with(1).and_raise(PokeApi::Error, "boom")
        expect { importer.import(1) }.to raise_error(PokeApi::Error)
        expect(Pokemon.count).to eq(0)
      end
    end
  end
end
