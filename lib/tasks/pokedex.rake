namespace :pokedex do
  desc "PokeAPI からカントー151匹を取得して upsert する(冪等)"
  task import: :environment do
    importer = PokemonImporter.new

    (1..151).each do |number|
      pokemon = importer.import(number)
      puts "[#{number}/151] #{pokemon.name} (#{pokemon.name_en})"
    end
  end
end
