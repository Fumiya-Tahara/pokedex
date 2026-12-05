# PokeAPI から 1 匹分のデータを取得し、national_number をキーに upsert する。
class PokemonImporter
  JAPANESE_LANGUAGES = %w[ja ja-hrkt].freeze

  def initialize(client = PokeApi::Client.new)
    @client = client
    @type_names = {}
  end

  def import(number)
    pokemon_data = @client.pokemon(number)
    species_data = @client.species(number)
    types = pokemon_data["types"].sort_by { |t| t["slot"] }.map { |t| [ t["slot"], japanese_type_name(t.dig("type", "name")) ] }

    Pokemon.transaction do
      pokemon = Pokemon.find_or_initialize_by(national_number: number)
      pokemon.update!(attributes_from(pokemon_data, species_data))
      replace_types(pokemon, types)
      pokemon
    end
  end

  private

  def attributes_from(pokemon_data, species_data)
    {
      name: japanese(species_data["names"], "name"),
      name_en: localized(species_data["names"], "en", "name"),
      genus: japanese(species_data["genera"], "genus"),
      flavor_text: japanese(species_data["flavor_text_entries"], "flavor_text")&.delete("\n\f"),
      image_url: pokemon_data.dig("sprites", "other", "official-artwork", "front_default"),
      height: pokemon_data["height"] / 10r,
      weight: pokemon_data["weight"] / 10r
    }
  end

  def replace_types(pokemon, types)
    pokemon.pokemon_types.destroy_all
    types.each do |slot, name|
      pokemon.pokemon_types.create!(slot: slot, type: Type.find_or_create_by!(name: name))
    end
  end

  def japanese_type_name(api_name)
    @type_names[api_name] ||= japanese(@client.type(api_name)["names"], "name")
  end

  def japanese(entries, key)
    JAPANESE_LANGUAGES.each do |language|
      value = localized(entries, language, key)
      return value if value
    end
    nil
  end

  # 同一言語の複数エントリ(バージョン違いの説明文など)は最後のものを採用する。
  def localized(entries, language, key)
    entries.reverse_each { |e| return e[key] if e.dig("language", "name") == language }
    nil
  end
end
