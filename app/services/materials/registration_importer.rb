module Materials
  # 新規作成専用。既存教材の更新・削除・公開は行わない。
  class RegistrationImporter
    class InvalidBatch < StandardError; end

    def initialize(documents, genre_id:, level_id:)
      @documents = documents
      @genre_id = genre_id
      @level_id = level_id
    end

    def call(dry_run: true)
      unless [true, false].include?(dry_run)
        raise ArgumentError, "dry_run must be true or false"
      end

      if dry_run
        validate_batch!
        return summary(dry_run: true, ids: [])
      end

      result = Question.transaction(requires_new: true) do
        validate_batch!
        ids = @documents.map { |data| register!(data) }
        summary(dry_run: false, ids: ids)
      end

      raise InvalidBatch, "登録がロールバックされました" unless result
      result
    end

    private

    def validate_batch!
      errors = []

      unless @documents.is_a?(Array) && @documents.any?
        raise InvalidBatch, "登録対象のJSONがありません"
      end

      unless @genre_id.is_a?(Integer) && @genre_id.positive? && Genre.exists?(@genre_id)
        errors << "既存のgenre_idを指定してください"
      end
      unless @level_id.is_a?(Integer) && @level_id.positive? && Level.exists?(@level_id)
        errors << "既存のlevel_idを指定してください"
      end

      seen = {}
      @documents.each_with_index do |data, index|
        validator = RegistrationValidator.new(data)
        unless validator.valid?
          validator.errors.each do |item|
            errors << "教材#{index + 1}: #{item[:path]}: #{item[:message]}"
          end
          next
        end

        key = [data["material_series"], data["material_code"]]
        if seen.key?(key)
          errors << "#{key.join('/')}: 今回の登録対象内で重複しています"
        end
        seen[key] = true

        if Question.exists?(material_series: key[0], material_code: key[1])
          errors << "#{key.join('/')}: 既に登録されています（更新は行いません）"
        end
      end

      raise InvalidBatch, errors.join("\n") unless errors.empty?
      true
    end

    def register!(data)
      question_data = data.fetch("question")
      question = Question.create!(
        genre_id: @genre_id,
        level_id: @level_id,
        material_series: data.fetch("material_series"),
        material_code: data.fetch("material_code"),
        material_title: data.fetch("material_title"),
        material_difficulty: data.fetch("material_difficulty"),
        published_at: nil,
        text: question_data["text"] || data.fetch("material_title"),
        hint: question_data["hint"],
        content_blocks: question_data.fetch("content_blocks"),
        response_spec: data.fetch("response_spec")
      )

      data.fetch("choices").each do |choice|
        question.choices.create!(
          answer_group_key: choice.fetch("answer_group_key"),
          option_key: choice.fetch("option_key"),
          choice: choice["choice"],
          content_blocks: choice["content_blocks"],
          commentary: choice["commentary"],
          commentary_blocks: choice["commentary_blocks"],
          is_answer: false
        )
      end

      answer = data.fetch("answer")
      Answer.create!(
        question: question,
        answer: answer["answer"],
        content_blocks: answer.fetch("content_blocks"),
        correct_responses: answer.fetch("correct_responses")
      )

      # 保存済みのJSONB・関連レコードを実際の採点サービスで再検証。
      Preexam::Grader.new(question.reload).validate_material!
      question.id
    end

    def summary(dry_run:, ids:)
      {
        dry_run: dry_run,
        material_count: @documents.length,
        choice_count: @documents.sum { |data| data.fetch("choices").length },
        answer_count: @documents.length,
        material_codes: @documents.map { |data| data.fetch("material_code") },
        question_ids: ids
      }
    end
  end
end
