require "rails_helper"

RSpec.describe Pokemon, type: :model do
  describe "バリデーション" do
    context "nameが空の場合" do
      it "無効である" do
        pokemon = build(:pokemon, name: nil)
        expect(pokemon).not_to be_valid
        expect(pokemon.errors[:name]).to include("can't be blank")
      end
    end

    context "national_numberが空の場合" do
      it "無効である" do
        pokemon = build(:pokemon, national_number: nil)
        expect(pokemon).not_to be_valid
        expect(pokemon.errors[:national_number]).to include("can't be blank")
      end
    end

    context "national_numberが重複している場合" do
      it "無効である" do
        create(:pokemon, national_number: 1)
        pokemon = build(:pokemon, national_number: 1)
        expect(pokemon).not_to be_valid
        expect(pokemon.errors[:national_number]).to include("has already been taken")
      end
    end

    context "national_numberが0以下の場合" do
      it "無効である" do
        pokemon = build(:pokemon, national_number: 0)
        expect(pokemon).not_to be_valid
      end
    end

    context "heightが空の場合" do
      it "無効である" do
        pokemon = build(:pokemon, height: nil)
        expect(pokemon).not_to be_valid
        expect(pokemon.errors[:height]).to include("can't be blank")
      end
    end

    context "heightが0以下の場合" do
      it "無効である" do
        pokemon = build(:pokemon, height: 0)
        expect(pokemon).not_to be_valid
      end
    end

    context "weightが空の場合" do
      it "無効である" do
        pokemon = build(:pokemon, weight: nil)
        expect(pokemon).not_to be_valid
        expect(pokemon.errors[:weight]).to include("can't be blank")
      end
    end

    context "weightが0以下の場合" do
      it "無効である" do
        pokemon = build(:pokemon, weight: 0)
        expect(pokemon).not_to be_valid
      end
    end

    context "全カラムが正しい場合" do
      it "有効である" do
        pokemon = build(:pokemon)
        expect(pokemon).to be_valid
      end
    end
  end

  describe "national_numberの範囲" do
    context "national_numberが151の場合" do
      it "有効である" do
        expect(build(:pokemon, national_number: 151)).to be_valid
      end
    end

    context "national_numberが152の場合" do
      it "無効である" do
        expect(build(:pokemon, national_number: 152)).not_to be_valid
      end
    end
  end

  describe ".ordered" do
    context "national_numberが順不同で保存されている場合" do
      it "national_numberの昇順で返す" do
        create(:pokemon, national_number: 25)
        create(:pokemon, national_number: 1)
        create(:pokemon, national_number: 7)
        expect(described_class.ordered.pluck(:national_number)).to eq([ 1, 7, 25 ])
      end
    end
  end

  describe ".search_name" do
    let!(:bulbasaur) { create(:pokemon, name: "フシギダネ", name_en: "Bulbasaur") }
    let!(:pikachu) { create(:pokemon, name: "ピカチュウ", name_en: "Pikachu") }

    context "日本語名の一部に一致する場合" do
      it "該当のポケモンを返す" do
        expect(described_class.search_name("ギダ")).to contain_exactly(bulbasaur)
      end
    end

    context "英語名の一部に一致する場合(大文字小文字を区別しない)" do
      it "該当のポケモンを返す" do
        expect(described_class.search_name("KACH")).to contain_exactly(pikachu)
      end
    end

    context "どの名前にも一致しない場合" do
      it "空を返す" do
        expect(described_class.search_name("mewtwo")).to be_empty
      end
    end

    context "キーワードが空文字またはnilの場合" do
      it "全件を返す" do
        expect(described_class.search_name("")).to contain_exactly(bulbasaur, pikachu)
        expect(described_class.search_name(nil)).to contain_exactly(bulbasaur, pikachu)
      end
    end

    context "キーワードにLIKEのワイルドカード(%)を含む場合" do
      it "ワイルドカードとして解釈しない" do
        expect(described_class.search_name("%")).to be_empty
      end
    end
  end

  describe "アソシエーション" do
    it "pokemon_typesを複数持てる" do
      association = described_class.reflect_on_association(:pokemon_types)
      expect(association.macro).to eq(:has_many)
    end

    it "typesをpokemon_typesを経由して持てる" do
      association = described_class.reflect_on_association(:types)
      expect(association.macro).to eq(:has_many)
      expect(association.options[:through]).to eq(:pokemon_types)
    end
  end
end
