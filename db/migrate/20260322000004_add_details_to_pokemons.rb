class AddDetailsToPokemons < ActiveRecord::Migration[8.1]
  def change
    add_column :pokemons, :name_en, :string
    add_column :pokemons, :genus, :string
    add_column :pokemons, :flavor_text, :text
    add_column :pokemons, :image_url, :string
  end
end
