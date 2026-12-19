require_relative "code_link_validator"

module Materials
  class StepTraceValidator

    SUPPORTED_KEYS = %w[
      type title code variables steps display
    ].freeze

    SUPPORTED_VARIABLE_KEYS = %w[
      id label
    ].freeze

    SUPPORTED_STEP_KEYS = %w[
      label targets values writes arrows explanation
    ].freeze

    SUPPORTED_ARROW_KEYS = %w[
      from to
    ].freeze

    SUPPORTED_DISPLAY_KEYS = %w[
      variables arrows trace_table
    ].freeze

    ID_PATTERN = /\A[A-Za-z][A-Za-z0-9_]*\z/.freeze

    MAX_VARIABLES = 30
    MAX_STEPS = 200
    MAX_ARROWS = 30
    MAX_ID_LENGTH = 64
    MAX_TITLE_LENGTH = 200
    MAX_VARIABLE_LABEL_LENGTH = 100
    MAX_STEP_LABEL_LENGTH = 500
    MAX_VALUE_LENGTH = 1000
    MAX_EXPLANATION_LENGTH = 5000

    attr_reader :errors

    def initialize(block, path)
      @block = block
      @path = path
      @errors = []
    end

    def valid?
      @errors.clear
      @variable_ids = []

      unless @block.is_a?(Hash)
        add_error(@path, "Hash形式で指定してください。")
        return false
      end

      validate_keys(
        @block,
        SUPPORTED_KEYS,
        @path
      )

      unless @block["type"] == "step_trace"
        add_error(
          "#{@path}.type",
          "step_traceを指定してください。"
        )
      end

      validate_string(
        @block["title"],
        "#{@path}.title",
        MAX_TITLE_LENGTH,
        single_line: true
      )

      validate_code
      validate_variables
      validate_display
      validate_steps

      @errors.empty?
    end

    private

    # コードの基本構造を検証する
    def validate_code
      @code = @block["code"]

      @code_valid =
        @code.is_a?(Hash) &&
        @code["type"] == "code" &&
        @code["lines"].is_a?(Array) &&
        @code["lines"].length.between?(1, 500) &&
        @code["lines"].all? do |line|
          line.is_a?(String) && line.length <= 2000
        end

      if @code_valid
        start_line = @code.fetch("start_line", 1)

        @code_valid =
          start_line.is_a?(Integer) &&
          start_line.between?(1, 9999)
      end

      unless @code_valid
        add_error(
          "#{@path}.code",
          "有効なcodeブロックを指定してください。"
        )
      end
    end

    # 変数の定義を検証する
    def validate_variables
      variables = @block["variables"]

      unless variables.is_a?(Array) &&
             variables.length.between?(1, MAX_VARIABLES)

        add_error(
          "#{@path}.variables",
          "1～#{MAX_VARIABLES}個の変数を指定してください。"
        )
        return
      end

      variables.each_with_index do |variable, index|
        path = "#{@path}.variables[#{index}]"

        unless variable.is_a?(Hash)
          add_error(path, "Hash形式で指定してください。")
          next
        end

        validate_keys(
          variable,
          SUPPORTED_VARIABLE_KEYS,
          path
        )

        id = variable["id"]

        if !valid_id?(id)
          add_error(
            "#{path}.id",
            "有効な変数IDを指定してください。"
          )
        elsif @variable_ids.include?(id)
          add_error(
            "#{path}.id",
            "変数IDが重複しています。"
          )
        else
          @variable_ids << id
        end

        validate_string(
          variable["label"],
          "#{path}.label",
          MAX_VARIABLE_LABEL_LENGTH,
          single_line: true
        )
      end
    end

    # 表示設定を検証する
    def validate_display
      return unless @block.key?("display")

      display = @block["display"]
      path = "#{@path}.display"

      unless display.is_a?(Hash)
        add_error(path, "Hash形式で指定してください。")
        return
      end

      validate_keys(
        display,
        SUPPORTED_DISPLAY_KEYS,
        path
      )

      display.each do |key, value|
        unless value == true || value == false
          add_error(
            "#{path}.#{key}",
            "trueまたはfalseを指定してください。"
          )
        end
      end

      if display["variables"] == false &&
         display["arrows"] == true

        add_error(
          "#{path}.arrows",
          "矢印の表示には変数ボックスが必要です。"
        )
      end
    end

    # ステップ全体を検証する
    def validate_steps
      steps = @block["steps"]

      unless steps.is_a?(Array) &&
             steps.length.between?(2, MAX_STEPS)

        add_error(
          "#{@path}.steps",
          "実行前を含め、2～#{MAX_STEPS}個のステップを指定してください。"
        )
        return
      end

      steps.each_with_index do |step, index|
        path = "#{@path}.steps[#{index}]"

        unless step.is_a?(Hash)
          add_error(path, "Hash形式で指定してください。")
          next
        end

        validate_keys(
          step,
          SUPPORTED_STEP_KEYS,
          path
        )

        validate_string(
          step["label"],
          "#{path}.label",
          MAX_STEP_LABEL_LENGTH,
          single_line: true
        )

        validate_string(
          step["explanation"],
          "#{path}.explanation",
          MAX_EXPLANATION_LENGTH
        )

        validate_values(
          step["values"],
          "#{path}.values"
        )

        validate_writes(
          step.fetch("writes", []),
          "#{path}.writes"
        )

        validate_arrows(
          step.fetch("arrows", []),
          "#{path}.arrows"
        )

        validate_targets(
          step["targets"],
          "#{path}.targets"
        )

        if index.zero?
          validate_initial_step(step, path)
        end
      end
    end

    # 実行前には処理対象を指定しない
    def validate_initial_step(step, path)
      %w[targets writes arrows].each do |key|
        value = step.fetch(key, [])

        unless value == []
          add_error(
            "#{path}.#{key}",
            "実行前のステップには指定できません。"
          )
        end
      end
    end

    # 全変数の状態が保存されているか検証する
    def validate_values(values, path)
      unless values.is_a?(Hash)
        add_error(path, "Hash形式で指定してください。")
        return
      end

      @variable_ids.each do |id|
        unless values.key?(id)
          add_error(
            "#{path}.#{id}",
            "変数の値が指定されていません。"
          )
        end
      end

      values.each do |id, value|
        unless @variable_ids.include?(id)
          add_error(
            "#{path}.#{id}",
            "未定義の変数です。"
          )
        end

        unless valid_value?(value)
          add_error(
            "#{path}.#{id}",
            "対応していない値です。"
          )
        end
      end
    end

    # 変数の値として使用できる型
    def valid_value?(value)
      case value
      when NilClass, TrueClass, FalseClass
        true
      when Integer
        true
      when Float
        value.finite?
      when String
        value.length <= MAX_VALUE_LENGTH
      else
        false
      end
    end

    # 代入先となる変数を検証する
    def validate_writes(writes, path)
      unless writes.is_a?(Array) &&
             writes.length <= MAX_VARIABLES

        add_error(
          path,
          "代入先を配列で指定してください。"
        )
        return
      end

      seen = []

      writes.each_with_index do |id, index|
        item_path = "#{path}[#{index}]"

        unless @variable_ids.include?(id)
          add_error(
            item_path,
            "未定義の変数です。"
          )
        end

        if seen.include?(id)
          add_error(
            item_path,
            "代入先が重複しています。"
          )
        end

        seen << id
      end
    end

    # 矢印の接続元・接続先を検証する
    def validate_arrows(arrows, path)
      unless arrows.is_a?(Array) &&
             arrows.length <= MAX_ARROWS

        add_error(
          path,
          "矢印を配列で指定してください。"
        )
        return
      end

      seen = []

      arrows.each_with_index do |arrow, index|
        item_path = "#{path}[#{index}]"

        unless arrow.is_a?(Hash)
          add_error(
            item_path,
            "Hash形式で指定してください。"
          )
          next
        end

        validate_keys(
          arrow,
          SUPPORTED_ARROW_KEYS,
          item_path
        )

        from = arrow["from"]
        to = arrow["to"]

        unless @variable_ids.include?(from)
          add_error(
            "#{item_path}.from",
            "未定義の変数です。"
          )
        end

        unless @variable_ids.include?(to)
          add_error(
            "#{item_path}.to",
            "未定義の変数です。"
          )
        end

        if from == to
          add_error(
            item_path,
            "同じ変数への矢印は指定できません。"
          )
        end

        pair = [from, to]

        if seen.include?(pair)
          add_error(
            item_path,
            "矢印が重複しています。"
          )
        end

        seen << pair
      end
    end

    # SP-07のハイライト検証機能を再利用する
    def validate_targets(targets, path)
      unless targets.is_a?(Array)
        add_error(
          path,
          "強調対象を配列で指定してください。"
        )
        return
      end

      return if targets.empty?
      return unless @code_valid

      document = {
        "type" => "code_link",
        "code" => @code,
        "items" => [
          {
            "id" => "step",
            "label" => "ステップ",
            "targets" => targets,
            "explanation" => "ステップ実行"
          }
        ]
      }

      validator = Materials::CodeLinkValidator.new(
        document,
        @path
      )

      return if validator.valid?

      validator.errors.each do |error|
        original_path = error[:path]

        mapped_path = original_path.sub(
          "#{@path}.items[0].targets",
          path
        )

        add_error(
          mapped_path,
          error[:message]
        )
      end
    end

    def valid_id?(id)
      id.is_a?(String) &&
        id.length <= MAX_ID_LENGTH &&
        id.match?(ID_PATTERN)
    end

    def validate_string(
      value,
      path,
      max_length,
      single_line: false
    )
      unless value.is_a?(String) &&
             !value.strip.empty? &&
             value.length <= max_length

        add_error(
          path,
          "#{max_length}文字以内の空でない文字列を指定してください。"
        )
        return
      end

      if single_line && value.match?(/[\r\n\t]/)
        add_error(
          path,
          "改行やタブを含めることはできません。"
        )
      end
    end

    def validate_keys(data, supported_keys, path)
      data.keys.each do |key|
        unless supported_keys.include?(key)
          add_error(
            "#{path}.#{key}",
            "未対応の項目です。"
          )
        end
      end
    end

    def add_error(path, message)
      @errors << {
        path: path,
        message: message
      }
    end

  end
end