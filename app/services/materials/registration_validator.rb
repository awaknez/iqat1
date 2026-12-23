module Materials
  # 登録用JSON v1の検証。DBアクセス・書き込みは行わない。
  class RegistrationValidator
    SERIES_CODES = {
      "preexam_2027_basic" => /\APB(?:0[1-9]|[12][0-9]|30)\z/,
      "preexam_2027_practice" => /\APP0[1-5]\z/
    }.freeze
    ROOT_KEYS = %w[version material_series material_code material_title material_difficulty question response_spec choices answer].freeze
    OPTION_PATTERN = /\A(?:0|[1-9][0-9]*)\z/

    attr_reader :errors

    def initialize(data)
      @data = data
      @errors = []
    end

    def valid?
      @errors.clear
      return false unless object?(@data, "document", ROOT_KEYS, ROOT_KEYS)

      error("version", "登録形式のバージョンは1です") unless @data["version"] == 1 && @data["version"].is_a?(Integer)
      pattern = SERIES_CODES[@data["material_series"]]
      code = @data["material_code"]
      error("material_code", "シリーズに対応するPB01～PB30またはPP01～PP05を指定してください") unless pattern && code.is_a?(String) && pattern.match?(code)
      text?(@data["material_title"], "material_title", max: 200)
      difficulty = @data["material_difficulty"]
      error("material_difficulty", "1～5の整数を指定してください") unless difficulty.is_a?(Integer) && (1..5).cover?(difficulty)

      definitions = validate_question(@data["question"])
      blanks = validate_spec(@data["response_spec"])
      options = validate_choices(@data["choices"])
      correct = validate_answer(@data["answer"])

      if definitions && blanks
        expected = blanks.transform_values { |b| b["label"] }
        error("response_spec.blanks", "問題文の空欄ID・ラベルと回答仕様が一致しません") unless definitions == expected
      end

      if blanks && options
        groups = blanks.values.map { |b| b["answer_group_key"] }.uniq.sort
        error("choices", "解答群が回答仕様と一致しません") unless options.keys.sort == groups
      end

      if blanks && correct
        error("answer.correct_responses", "すべての空欄IDに1個ずつ正解番号が必要です") unless correct.keys.all? { |key| key.is_a?(String) } && correct.keys.sort == blanks.keys.sort
        correct.each do |id, option|
          unless option_key?(option)
            error("answer.correct_responses.#{id}", "選択肢番号は数字の文字列で指定してください")
            next
          end
          blank = blanks[id]
          if blank && options && !options.fetch(blank["answer_group_key"], []).include?(option)
            error("answer.correct_responses.#{id}", "指定された解答群に正解番号が存在しません")
          end
        end
      end

      @errors.empty?
    end

    private

    def validate_question(question)
      return unless object?(question, "question", %w[text content_blocks hint], %w[content_blocks])
      optional_text(question, "text", "question")
      optional_text(question, "hint", "question")
      document = question["content_blocks"]
      return unless renderer_valid?(document, "question.content_blocks")

      definitions = {}
      collect_blanks(document["blocks"], definitions)
      error("question.content_blocks", "問題文に採点対象となる空欄がありません") if definitions.empty?
      definitions
    end

    # Rendererの空欄定義から収集。繰り返し出現する同一IDは1空欄。
    def collect_blanks(blocks, definitions)
      blocks.each do |block|
        case block["type"]
        when "section"
          collect_blanks(block["blocks"], definitions)
        when "code_link", "step_trace"
          collect_blanks([block["code"]], definitions)
        when "text", "code", "table"
          block.fetch("blanks", []).each do |blank|
            id = blank["id"]
            label = blank["label"]
            if definitions.key?(id) && definitions[id] != label
              error("question.content_blocks", "空欄#{id}の表示ラベルが統一されていません")
            end
            definitions[id] = label
          end
        end
      end
    end

    def validate_spec(spec)
      return unless object?(spec, "response_spec", %w[version blanks], %w[version blanks])
      error("response_spec.version", "バージョンは1です") unless spec["version"].is_a?(Integer) && spec["version"] == 1
      return unless nonempty_array?(spec["blanks"], "response_spec.blanks")

      blanks = {}
      labels = []
      spec["blanks"].each_with_index do |blank, i|
        path = "response_spec.blanks[#{i}]"
        next unless object?(blank, path, %w[id label answer_group_key], %w[id label answer_group_key])
        id = blank["id"]
        valid_id = id.is_a?(String) && id.length <= 32 && /\A[A-Za-z][A-Za-z0-9]*\z/.match?(id)
        error("#{path}.id", "英字で始まる32文字以内の英数字が必要です") unless valid_id
        label_ok = text?(blank["label"], "#{path}.label", max: 20)
        label_ok = false if label_ok && blank["label"].match?(/[\r\n\t]/)
        error("#{path}.label", "空欄ラベルに改行・タブは使用できません") if blank["label"].is_a?(String) && blank["label"].match?(/[\r\n\t]/)
        group_ok = text?(blank["answer_group_key"], "#{path}.answer_group_key", max: 64)
        next unless valid_id && label_ok && group_ok
        error("#{path}.id", "空欄IDが重複しています") if blanks.key?(id)
        error("#{path}.label", "別の空欄と表示ラベルが重複しています") if labels.include?(blank["label"])
        blanks[id] = blank
        labels << blank["label"]
      end
      blanks
    end

    def validate_choices(choices)
      return unless nonempty_array?(choices, "choices")

      options = {}
      choices.each_with_index do |choice, i|
        path = "choices[#{i}]"
        next unless object?(choice, path, %w[answer_group_key option_key choice content_blocks commentary commentary_blocks], %w[answer_group_key option_key])
        group = choice["answer_group_key"]
        option = choice["option_key"]
        group_ok = text?(group, "#{path}.answer_group_key", max: 64)
        option_ok = option_key?(option)
        error("#{path}.option_key", "0以上の整数を数字の文字列で指定してください") unless option_ok
        optional_text(choice, "choice", path)
        optional_text(choice, "commentary", path)
        validate_content_or_text(choice, "content_blocks", "choice", path)
        validate_content_or_text(choice, "commentary_blocks", "commentary", path)
        next unless group_ok && option_ok
        options[group] ||= []
        error("#{path}.option_key", "同じ解答群の選択肢番号が重複しています") if options[group].include?(option)
        options[group] << option
      end
      options.each do |group, keys|
        error("choices.#{group}", "各解答群には2件以上の選択肢が必要です") if keys.uniq.length < 2
      end
      options
    end

    def validate_answer(answer)
      return unless object?(answer, "answer", %w[answer content_blocks correct_responses], %w[content_blocks correct_responses])
      optional_text(answer, "answer", "answer")
      document = ExplanationDocument.new(answer["content_blocks"])
      if !document.structured?
        error("answer.content_blocks", "4原則形式の解説が必要です")
      elsif !document.valid?
        copy_errors(document.errors, "answer.content_blocks")
      end
      correct = answer["correct_responses"]
      unless correct.is_a?(Hash)
        error("answer.correct_responses", "空欄IDと正解番号のオブジェクトを指定してください")
        return
      end
      correct
    end

    def validate_content_or_text(record, document_key, text_key, path)
      if record[document_key].nil?
        text?(record[text_key], "#{path}.#{text_key}")
      else
        renderer_valid?(record[document_key], "#{path}.#{document_key}")
      end
    end

    def renderer_valid?(data, path)
      validator = Validator.new(data)
      return true if validator.valid?
      copy_errors(validator.errors, path)
      false
    end

    def copy_errors(errors, prefix)
      errors.each { |item| error("#{prefix}.#{item[:path]}", item[:message]) }
    end

    def object?(data, path, allowed, required)
      unless data.is_a?(Hash)
        error(path, "オブジェクトを指定してください")
        return false
      end
      (data.keys - allowed).each { |key| error("#{path}.#{key}", "未対応の項目です") }
      (required - data.keys).each { |key| error("#{path}.#{key}", "必須項目です") }
      true
    end

    def nonempty_array?(data, path)
      return true if data.is_a?(Array) && !data.empty?
      error(path, "1件以上の配列を指定してください")
      false
    end

    def text?(value, path, max: nil)
      return true if value.is_a?(String) && !value.strip.empty? && !value.include?("\0") && (!max || value.length <= max)
      error(path, "空でない文字列#{max ? "（#{max}文字以内）" : ""}を指定してください")
      false
    end

    def optional_text(record, key, path)
      return if record[key].nil?
      text?(record[key], "#{path}.#{key}")
    end

    def option_key?(value)
      value.is_a?(String) && value.length <= 9 && OPTION_PATTERN.match?(value)
    end

    def error(path, message)
      @errors << { path: path, message: message }
    end
  end
end
