FactoryBot.define do
  factory :pokemon do
    sequence(:national_number) { |n| n }
    sequence(:name) { |n| "ポケモン#{n}" }
    sequence(:name_en) { |n| "Pokemon#{n}" }
    genus { "たねポケモン" }
    flavor_text { "うまれたときから せなかに しょくぶつの タネが あって すこしづつ おおきく そだつ。" }
    sequence(:image_url) { |n| "https://example.com/artwork/#{n}.png" }
    height { 0.7 }
    weight { 6.9 }
  end
end
