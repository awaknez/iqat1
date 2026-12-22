module Preexam
  class Grader

    class InvalidMaterial < StandardError; end
    class InvalidResponse < StandardError; end

    def initialize(question)
      @question = question
    end

    # 教材登録時の整合性確認にも利用する
    def validate_material!
      material_data
      true
    end

    # 採点処理
    def grade(responses)

      blanks, correct_responses, options = material_data

      blank_ids = blanks.map { |blank| blank["id"] }

      unless same_keys?(responses, blank_ids)
        raise InvalidResponse, "すべての空欄に回答してください。"
      end

      blank_results = blanks.map do |blank|

        id = blank["id"]
        group = blank["answer_group_key"]
        selected = responses[id]
        correct = correct_responses[id]

        unless option_key?(selected) &&
               options[group].include?(selected)

          raise InvalidResponse, "無効な選択肢が含まれています。"
        end

        {
          blank_id: id,
          label: blank["label"],
          answer_group_key: group,
          selected_option_key: selected,
          correct_option_key: correct,
          correct: selected == correct
        }

      end

      total_count = blank_results.length

      correct_count = blank_results.count do |result|
        result[:correct]
      end

      {
        fully_correct: correct_count == total_count,
        total_count: total_count,
        correct_count: correct_count,
        incorrect_count: total_count - correct_count,
        correct_rate: (
          correct_count.to_f / total_count * 100
        ).round(1),
        blank_results: blank_results
      }

    end

    private

    # DB内の教材データを検証する
    def material_data

      unless @question.persisted? &&
             Question::PREEXAM_SERIES.include?(
               @question.material_series
             )

        raise InvalidMaterial, "直前対策教材ではありません。"
      end

      spec = @question.response_spec

      unless spec.is_a?(Hash) && spec["version"] == 1
        raise InvalidMaterial, "回答仕様が不正です。"
      end

      blanks = spec["blanks"]

      unless blanks.is_a?(Array) && blanks.any?
        raise InvalidMaterial, "空欄が定義されていません。"
      end

      blanks.each do |blank|

        unless blank.is_a?(Hash) &&
               blank["id"].is_a?(String) &&
               blank["id"].match?(/\A[A-Za-z][A-Za-z0-9]*\z/) &&
               nonempty_string?(blank["label"]) &&
               nonempty_string?(blank["answer_group_key"])

          raise InvalidMaterial, "空欄の定義が不正です。"
        end

      end

      blank_ids = blanks.map { |blank| blank["id"] }

      if blank_ids.uniq.length != blank_ids.length
        raise InvalidMaterial, "空欄IDが重複しています。"
      end

      # 正解データは必ず1件
      answers = Answer.where(
        question_id: @question.id
      ).limit(2).to_a

      unless answers.length == 1
        raise InvalidMaterial, "正解データの件数が不正です。"
      end

      correct_responses = answers.first.correct_responses

      unless same_keys?(correct_responses, blank_ids)
        raise InvalidMaterial, "正解と空欄の対応が不正です。"
      end

      # 解答群ごとの選択肢番号を取得する
      options = {}

      @question.choices.pluck(
        :answer_group_key,
        :option_key
      ).each do |group, option|

        unless nonempty_string?(group) && option_key?(option)
          raise InvalidMaterial, "選択肢の定義が不正です。"
        end

        options[group] ||= []

        if options[group].include?(option)
          raise InvalidMaterial, "選択肢番号が重複しています。"
        end

        options[group] << option
      end

      expected_groups = blanks.map do |blank|
        blank["answer_group_key"]
      end.uniq

      unless options.keys.sort == expected_groups.sort
        raise InvalidMaterial, "解答群の定義が一致しません。"
      end

      # 正解番号が解答群に存在するか確認
      blanks.each do |blank|

        id = blank["id"]
        group = blank["answer_group_key"]
        correct = correct_responses[id]

        unless option_key?(correct) &&
               options[group].include?(correct)

          raise InvalidMaterial, "正解番号が不正です。"
        end

      end

      [blanks, correct_responses, options]

    end

    def nonempty_string?(value)
      value.is_a?(String) && !value.strip.empty?
    end

    def option_key?(value)
      value.is_a?(String) &&
        value.match?(/\A(?:0|[1-9][0-9]*)\z/)
    end

    def same_keys?(hash, expected_keys)
      hash.is_a?(Hash) &&
        hash.keys.all? { |key| key.is_a?(String) } &&
        hash.keys.sort == expected_keys.sort
    end

  end
end