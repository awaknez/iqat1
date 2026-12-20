class Answer < ApplicationRecord
  belongs_to :question, optional: true

  self.primary_key = 'id'
end