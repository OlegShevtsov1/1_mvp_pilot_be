class Task < ApplicationRecord
  STATUSES = %w[not_started in_progress completed].freeze
  CREATION_ORDER = %i[created_at id].freeze

  belongs_to :project, counter_cache: true, touch: true

  enum :status, STATUSES.index_by(&:itself),
       default: :not_started, validate: { message: "must be one of: #{STATUSES.join(', ')}" }

  validates :name, presence: true
  validates :description, presence: true
  validates :status, presence: true

  scope :in_creation_order, -> { order(*CREATION_ORDER) }

  def self.sort_in_creation_order(tasks)
    tasks.sort_by { |task| CREATION_ORDER.map { |attribute| task.public_send(attribute) } }
  end
end
