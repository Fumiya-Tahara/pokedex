module PokemonsHelper
  def pokemon_number(pokemon)
    format("No.%03d", pokemon.national_number)
  end

  # Pokemon#types は並び順を保証しないため、slot で並べ直す。
  def types_in_slot_order(pokemon)
    pokemon.pokemon_types.sort_by(&:slot).map(&:type)
  end

  def filtering?
    @keyword.present? || @type_id.present?
  end
end
