class Pokemon < ApplicationRecord
  has_many :pokemon_types, dependent: :destroy
  has_many :types, through: :pokemon_types

  validates :name, presence: true
  validates :national_number, presence: true, uniqueness: true, numericality: { only_integer: true, in: 1..151 }
  validates :height, presence: true, numericality: { greater_than: 0 }
  validates :weight, presence: true, numericality: { greater_than: 0 }

  scope :ordered, -> { order(:national_number) }
  scope :search_name, ->(keyword) {
    next all if keyword.blank?

    pattern = "%#{sanitize_sql_like(keyword)}%"
    where("name LIKE :pattern OR name_en LIKE :pattern", pattern: pattern)
  }
end
