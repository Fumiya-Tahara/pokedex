class PokemonsController < ApplicationController
  def index
    @keyword = string_param(:q)
    @type_id = string_param(:type)
    @types = Type.order(:id)
    @pokemons = Pokemon.ordered.search_name(@keyword).preload(pokemon_types: :type)
    @pokemons = of_type(@pokemons, @type_id) if @type_id.present?
  end

  def show
    @pokemon = Pokemon.preload(pokemon_types: :type).find_by!(national_number: params[:national_number])
    @previous_pokemon = Pokemon.where("national_number < ?", @pokemon.national_number).ordered.last
    @next_pokemon = Pokemon.where("national_number > ?", @pokemon.national_number).ordered.first
  end

  private

  # joins ではなくサブクエリで絞り込み、カードには全タイプを表示できるようにする。
  def of_type(pokemons, type_id)
    pokemons.where(id: PokemonType.where(type_id: type_id).select(:pokemon_id))
  end

  # 配列やハッシュで渡されたパラメータは無視する。
  def string_param(key)
    params[key] if params[key].is_a?(String)
  end
end
