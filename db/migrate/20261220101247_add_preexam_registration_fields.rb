class AddPreexamRegistrationFields < ActiveRecord::Migration[6.1]
  def change
    # ========================================
    # Question：教材管理・出題情報
    # ========================================

    add_column :questions, :material_code, :string
    add_column :questions, :material_series, :string
    add_column :questions, :material_title, :string
    add_column :questions, :material_difficulty, :integer
    add_column :questions, :published_at, :datetime
    add_column :questions, :response_spec, :jsonb

    # 同じシリーズ内で教材IDが重複しないようにする
    add_index :questions,
              [:material_series, :material_code],
              unique: true,
              where: "material_series IS NOT NULL AND material_code IS NOT NULL",
              name: "idx_questions_material_series_code"

    # ========================================
    # Choice：解答群・選択肢の識別情報
    # ========================================

    add_column :choices, :answer_group_key, :string
    add_column :choices, :option_key, :string

    # 同じ問題・解答群内で選択肢IDが重複しないようにする
    add_index :choices,
              [:question_id, :answer_group_key, :option_key],
              unique: true,
              where: "answer_group_key IS NOT NULL AND option_key IS NOT NULL",
              name: "idx_choices_question_group_option"

    # ========================================
    # Answer：複数空欄の正解情報
    # ========================================

    add_column :answers, :correct_responses, :jsonb
  end
end