module Materials
  class CodeLinkValidator

    SUPPORTED_KEYS = %w[
      type title code items initial_item
    ].freeze

    SUPPORTED_ITEM_KEYS = %w[
      id label targets explanation
    ].freeze

    SUPPORTED_TARGET_KEYS = %w[
      line text occurrence
    ].freeze

    ID_PATTERN = /\A[A-Za-z][A-Za-z0-9_-]*\z/.freeze

    MAX_ID_LENGTH = 64
    MAX_TITLE_LENGTH = 200
    MAX_LABEL_LENGTH = 500
    MAX_EXPLANATION_LENGTH = 5000
    MAX_ITEMS = 50
    MAX_TARGETS = 100
    MAX_TARGET_TEXT_LENGTH = 2000

    attr_reader :errors

    def initialize(block, path)
      @block = block
      @path = path
      @errors = []
    end

    def valid?
      @errors.clear

      unless @block.is_a?(Hash)
        add_error(@path, "Hash形式で指定してください。")
        return false
      end

      validate_keys(
        @block,
        SUPPORTED_KEYS,
        @path
      )

      unless @block["type"] == "code_link"
        add_error(
          "#{@path}.type",
          "code_linkを指定してください。"
        )
      end

      validate_title

      code = @block["code"]

      unless valid_code_structure?(code)
        add_error(
          "#{@path}.code",
          "有効なcodeブロックを指定してください。"
        )
        return false
      end

      @lines = code["lines"]
      @start_line = code.fetch("start_line", 1)

      validate_items

      @errors.empty?
    end

    private

    def validate_title
      return unless @block.key?("title")

      validate_string(
        @block["title"],
        "#{@path}.title",
        MAX_TITLE_LENGTH,
        single_line: true
      )
    end

    def valid_code_structure?(code)
      return false unless code.is_a?(Hash)
      return false unless code["type"] == "code"

      lines = code["lines"]
      start_line = code.fetch("start_line", 1)

      lines.is_a?(Array) &&
        !lines.empty? &&
        lines.all? { |line| line.is_a?(String) } &&
        start_line.is_a?(Integer) &&
        start_line.between?(1, 9999)
    end

    def validate_items
      items = @block["items"]

      unless items.is_a?(Array) &&
             items.length.between?(1, MAX_ITEMS)

        add_error(
          "#{@path}.items",
          "1～#{MAX_ITEMS}個の処理を指定してください。"
        )
        return
      end

      ids = []

      items.each_with_index do |item, index|
        path = "#{@path}.items[#{index}]"

        unless item.is_a?(Hash)
          add_error(path, "Hash形式で指定してください。")
          next
        end

        validate_keys(
          item,
          SUPPORTED_ITEM_KEYS,
          path
        )

        id = item["id"]

        if !valid_id?(id)
          add_error(
            "#{path}.id",
            "有効な処理IDを指定してください。"
          )
        elsif ids.include?(id)
          add_error(
            "#{path}.id",
            "処理IDが重複しています。"
          )
        else
          ids << id
        end

        validate_string(
          item["label"],
          "#{path}.label",
          MAX_LABEL_LENGTH,
          single_line: true
        )

        validate_string(
          item["explanation"],
          "#{path}.explanation",
          MAX_EXPLANATION_LENGTH
        )

        validate_targets(
          item["targets"],
          "#{path}.targets"
        )
      end

      validate_initial_item(ids)
    end

    def validate_initial_item(ids)
      return unless @block.key?("initial_item")

      unless ids.include?(@block["initial_item"])
        add_error(
          "#{@path}.initial_item",
          "存在する処理IDを指定してください。"
        )
      end
    end

    def validate_targets(targets, path)
      unless targets.is_a?(Array) &&
             targets.length.between?(1, MAX_TARGETS)

        add_error(
          path,
          "1～#{MAX_TARGETS}個の強調対象を指定してください。"
        )
        return
      end

      ranges_by_line = {}

      targets.each_with_index do |target, index|
        target_path = "#{path}[#{index}]"

        range = validate_target(target, target_path)

        next unless range

        line = target["line"]
        ranges_by_line[line] ||= []

        overlap = ranges_by_line[line].any? do |existing|
          range[0] < existing[1] &&
            existing[0] < range[1]
        end

        if overlap
          add_error(
            target_path,
            "同じ処理内で強調対象が重複しています。"
          )
        end

        ranges_by_line[line] << range
      end
    end

    def validate_target(target, path)
      unless target.is_a?(Hash)
        add_error(path, "Hash形式で指定してください。")
        return nil
      end

      validate_keys(
        target,
        SUPPORTED_TARGET_KEYS,
        path
      )

      line_number = target["line"]
      last_line = @start_line + @lines.length - 1

      unless line_number.is_a?(Integer) &&
             line_number.between?(@start_line, last_line)

        add_error(
          "#{path}.line",
          "存在するコード行番号を指定してください。"
        )
        return nil
      end

      source = @lines[line_number - @start_line]

      if source.strip.empty?
        add_error(
          "#{path}.line",
          "空行は強調対象に指定できません。"
        )
        return nil
      end

      unless target.key?("text")
        if target.key?("occurrence")
          add_error(
            "#{path}.occurrence",
            "textを指定した場合のみ使用できます。"
          )
          return nil
        end

        return [0, source.length]
      end

      text = target["text"]

      unless validate_string(
        text,
        "#{path}.text",
        MAX_TARGET_TEXT_LENGTH,
        single_line: true
      )
        return nil
      end

      if text != text.strip
        add_error(
          "#{path}.text",
          "前後に空白を含めないでください。"
        )
        return nil
      end

      positions = find_positions(source, text)

      if positions.empty?
        add_error(
          "#{path}.text",
          "指定された文字列がコード行に存在しません。"
        )
        return nil
      end

      occurrence = target.fetch("occurrence", 1)

      if positions.length > 1 &&
         !target.key?("occurrence")

        add_error(
          "#{path}.occurrence",
          "文字列が複数存在するため、出現順を指定してください。"
        )
        return nil
      end

      unless occurrence.is_a?(Integer) &&
             occurrence.between?(1, positions.length)

        add_error(
          "#{path}.occurrence",
          "有効な出現順を指定してください。"
        )
        return nil
      end

      start_position = positions[occurrence - 1]
      end_position = start_position + text.length

      if overlaps_blank?(
        source,
        start_position,
        end_position
      )
        add_error(
          "#{path}.text",
          "空欄記号を部分強調することはできません。"
        )
        return nil
      end

      [start_position, end_position]
    end

    def find_positions(source, text)
      positions = []
      offset = 0

      while (position = source.index(text, offset))
        positions << position
        offset = position + 1
      end

      positions
    end

    def overlaps_blank?(source, start_position, end_position)
      source.to_enum(
        :scan,
        /\{\{blank:[A-Za-z][A-Za-z0-9]*\}\}/
      ).any? do

        match = Regexp.last_match

        start_position < match.end(0) &&
          match.begin(0) < end_position
      end
    end

    def valid_id?(id)
      id.is_a?(String) &&
        id.length <= MAX_ID_LENGTH &&
        ID_PATTERN.match?(id)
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
          "#{max_length}文字以内の文字列を指定してください。"
        )
        return false
      end

      if single_line && value.match?(/[\r\n\t]/)
        add_error(
          path,
          "改行やタブは使用できません。"
        )
        return false
      end

      true
    end

    def validate_keys(data, allowed_keys, path)
      unknown_keys = data.keys - allowed_keys

      unknown_keys.each do |key|
        add_error(
          "#{path}.#{key}",
          "対応していない項目です。"
        )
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