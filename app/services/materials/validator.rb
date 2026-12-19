require_relative "table_validator"
require_relative "section_validator"
require_relative "code_link_validator"
require_relative "step_trace_validator"



module Materials
  class Validator

    SUPPORTED_VERSION = 1

    MAX_SECTION_DEPTH = 3
    MAX_TOTAL_BLOCKS = 1000

    SUPPORTED_BLOCK_TYPES = %w[
      text
      heading
      code
      table
      section
      code_link
      step_trace
    ].freeze

    SUPPORTED_TEXT_FORMATS = %w[
      plain
      markdown
    ].freeze

    SUPPORTED_CODE_LANGUAGES = %w[
      pseudocode
      python
      javascript
      sql
      html
      plain
    ].freeze

    SUPPORTED_INDENT_STYLES = %w[
      scope
      guide
      none
    ].freeze

    MAX_CODE_LINES = 500
    MAX_CODE_LINE_LENGTH = 2000
    MAX_INDENT_DEPTH = 20

    # 空欄表示に関する設定
    SUPPORTED_BLANK_SIZES = %w[
      small
      medium
      large
    ].freeze

    SUPPORTED_BLANK_KEYS = %w[
      id
      label
      size
    ].freeze

    BLANK_ID_PATTERN = /\A[A-Za-z][A-Za-z0-9]*\z/.freeze

    BLANK_TOKEN_PATTERN = /\{\{blank:([A-Za-z][A-Za-z0-9]*)\}\}/.freeze

    MAX_BLANKS = 100
    MAX_BLANK_ID_LENGTH = 32
    MAX_BLANK_LABEL_LENGTH = 20

    # 空欄を内包してはいけない文章装飾
    BLANK_DECORATION_PATTERN = %r!
      `[^`\r\n]+` |
      \*\*[^*\r\n]+\*\* |
      \*[^*\r\n]+\* |
      \{\{
        (?:underline|sup|sub):
        (?:
          \{\{blank:[A-Za-z][A-Za-z0-9]*\}\}
          |
          [^{}\r\n]
        )+
      \}\}
    !x.freeze

    attr_reader :errors

    def initialize(data)
      @data = data
      @errors = []
    end

    # 教材データ全体の検証
    def valid?
      @errors.clear
      @total_blocks = 0

      validate_document

      @errors.empty?
    end

    private

    # 教材データの基本構造を検証
    def validate_document

      unless @data.is_a?(Hash)
        add_error("document", "Hash形式で指定してください。")
        return
      end

      validate_version

      blocks = @data["blocks"]

      unless blocks.is_a?(Array)
        add_error("blocks", "配列で指定してください。")
        return
      end

      if blocks.empty?
        add_error("blocks", "教材ブロックが空です。")
        return
      end

      blocks.each_with_index do |block, index|
        validate_block(block, index)
      end

    end

    # バージョンの検証
    def validate_version

      version = @data["version"]

      unless version.is_a?(Integer) &&
             version == SUPPORTED_VERSION

        add_error(
          "version",
          "対応していないバージョンです。"
        )

      end

    end

    # 各教材ブロックの検証
    def validate_block(block, index, parent_path: "blocks", section_depth: 0)

      path = "#{parent_path}[#{index}]"
      @total_blocks += 1

      if @total_blocks > MAX_TOTAL_BLOCKS
        if @total_blocks == MAX_TOTAL_BLOCKS + 1
          add_error(
            path,
            "教材全体のブロック数が上限を超えています。"
          )
        end
        return
      end

      unless block.is_a?(Hash)
        add_error(path, "Hash形式で指定してください。")
        return
      end

      type = block["type"]

      unless SUPPORTED_BLOCK_TYPES.include?(type)
        add_error(
          "#{path}.type",
          "未対応のブロック形式です。"
        )
        return
      end

      case type
      when "text"
        validate_text_block(block, path)

      when "heading"
        validate_heading_block(block, path)

      when "code"
        validate_code_block(block, path)

      when "table"
        table_validator = Materials::TableValidator.new(
          block,
          path
        )

        unless table_validator.valid?
          @errors.concat(table_validator.errors)
          return
        end

      when "code_link"
        validate_code_link_block(block, path)
        return

      when "step_trace"
        validate_step_trace_block(block, path)
        return

      when "section"
        validate_section_block(
          block,
          path,
          section_depth
        )
        return
      end

      validate_block_blanks(block, path)
    end

    # SECTIONブロックの検証
    def validate_section_block(block, path, section_depth)

      if section_depth >= MAX_SECTION_DEPTH
        add_error(
          path,
          "SECTIONの階層が上限を超えています。"
        )

        return
      end

      section_validator = Materials::SectionValidator.new(
        block,
        path
      )

      unless section_validator.valid?
        @errors.concat(section_validator.errors)

        return
      end

      block["blocks"].each_with_index do |child, index|

        break if @total_blocks > MAX_TOTAL_BLOCKS

        validate_block(
          child,
          index,
          parent_path: "#{path}.blocks",
          section_depth: section_depth + 1
        )

      end

    end

    # 文章ブロックの検証
    def validate_text_block(block, path)

      content = block["content"]

      unless content.is_a?(String) &&
             !content.strip.empty?

        add_error(
          "#{path}.content",
          "空でない文字列を指定してください。"
        )

      end

      format = block.fetch("format", "plain")

      unless SUPPORTED_TEXT_FORMATS.include?(format)

        add_error(
          "#{path}.format",
          "未対応の文章形式です。"
        )

      end

    end

    # 見出しブロックの検証
    def validate_heading_block(block, path)

      level = block["level"]

      unless level.is_a?(Integer) &&
            (1..3).include?(level)

        add_error(
          "#{path}.level",
          "見出しレベルは1から3までの整数で指定してください。"
        )

      end

      # contentとformatは文章ブロックと同じルール
      validate_text_block(block, path)

      content = block["content"]

      if content.is_a?(String) &&
        content.match?(/[\r\n]/)

        add_error(
          "#{path}.content",
          "見出しに改行を含めることはできません。"
        )

      end

    end

    def validate_code_link_block(block, path)
      code = block["code"]

      unless code.is_a?(Hash) && code["type"] == "code"
        add_error(
          "#{path}.code",
          "codeブロックを指定してください。"
        )
        return
      end

      error_count = @errors.length

      validate_code_block(code, "#{path}.code")
      validate_block_blanks(code, "#{path}.code")

      return if @errors.length > error_count

      validator = Materials::CodeLinkValidator.new(
        block,
        path
      )

      unless validator.valid?
        @errors.concat(validator.errors)
      end
    end

    def validate_step_trace_block(block, path)
      code = block["code"]

      unless code.is_a?(Hash) && code["type"] == "code"
        add_error(
          "#{path}.code",
          "codeブロックを指定してください。"
        )
        return
      end

      error_count = @errors.length

      validate_code_block(code, "#{path}.code")
      validate_block_blanks(code, "#{path}.code")

      return if @errors.length > error_count

      validator = Materials::StepTraceValidator.new(
        block,
        path
      )

      unless validator.valid?
        @errors.concat(validator.errors)
      end
    end

    def validate_code_block(block, path)
      language = block.fetch("language", "plain")

      unless SUPPORTED_CODE_LANGUAGES.include?(language)
        add_error(
          "#{path}.language",
          "未対応のプログラミング言語です。"
        )
      end

      default_indent_style =
        language == "pseudocode" ? "scope" : "none"

      indent_style = block.fetch(
        "indent_style",
        default_indent_style
      )

      unless SUPPORTED_INDENT_STYLES.include?(indent_style)
        add_error(
          "#{path}.indent_style",
          "未対応のインデント表示方式です。"
        )
      end

      indent_size = block.fetch("indent_size", 4)

      unless indent_size.is_a?(Integer) &&
            (1..8).include?(indent_size)
        add_error(
          "#{path}.indent_size",
          "インデント幅は1から8までの整数で指定してください。"
        )
      end

      line_numbers = block.fetch("line_numbers", true)

      unless line_numbers == true || line_numbers == false
        add_error(
          "#{path}.line_numbers",
          "trueまたはfalseを指定してください。"
        )
      end

      start_line = block.fetch("start_line", 1)

      unless start_line.is_a?(Integer) &&
            (1..9999).include?(start_line)
        add_error(
          "#{path}.start_line",
          "開始行番号は1から9999までの整数で指定してください。"
        )
      end

      if block.key?("caption")
        caption = block["caption"]

        unless caption.is_a?(String) &&
              !caption.strip.empty? &&
              !caption.match?(/[\r\n]/)
          add_error(
            "#{path}.caption",
            "改行を含まない空でない文字列を指定してください。"
          )
        end
      end

      validate_code_lines(
        block["lines"],
        path,
        indent_style,
        indent_size
      )
    end

  def validate_code_lines(lines, path, indent_style, indent_size)
    unless lines.is_a?(Array)
      add_error(
        "#{path}.lines",
        "配列で指定してください。"
      )
      return
    end

    if lines.empty?
      add_error(
        "#{path}.lines",
        "プログラムが空です。"
      )
      return
    end

    if lines.length > MAX_CODE_LINES
      add_error(
        "#{path}.lines",
        "プログラムの行数が上限を超えています。"
      )
      return
    end

    unless lines.any? { |line| line.is_a?(String) && !line.strip.empty? }
      add_error(
        "#{path}.lines",
        "空行以外のプログラムを1行以上指定してください。"
      )
    end

    lines.each_with_index do |line, index|
      line_path = "#{path}.lines[#{index}]"

      unless line.is_a?(String)
        add_error(
          line_path,
          "文字列で指定してください。"
        )
        next
      end

      if line.match?(/[\r\n]/)
        add_error(
          line_path,
          "1つの要素に複数行を含めることはできません。"
        )
      end

      if line.length > MAX_CODE_LINE_LENGTH
        add_error(
          line_path,
          "1行の文字数が上限を超えています。"
        )
      end

      if line.include?("\t")
        add_error(
          line_path,
          "タブではなく半角スペースを使用してください。"
        )
      end

      next if line.strip.empty?
      next unless %w[scope guide].include?(indent_style)
      next unless indent_size.is_a?(Integer)
      next unless (1..8).include?(indent_size)

      leading_spaces = line[/\A */].length

      if leading_spaces % indent_size != 0
        add_error(
          line_path,
          "インデント幅が設定値と一致していません。"
        )
      end

      if leading_spaces / indent_size > MAX_INDENT_DEPTH
        add_error(
          line_path,
          "インデントの階層数が上限を超えています。"
        )
      end
    end
  end

  # ========================================
  # 空欄データの検証
  # ========================================

  def validate_block_blanks(block, path)

    # 空欄定義が存在しない場合も検証する
    unless block.key?("blanks")

      # 表の空欄オブジェクトには定義が必要
      if block["type"] == "table"

        has_blank_cell = extract_table_cells(block).any? do |cell|

          cell.is_a?(Hash) &&
            cell.key?("blank")

        end

        if has_blank_cell

          add_error(
            "#{path}.blanks",
            "表の空欄オブジェクトには空欄定義が必要です。"
          )

        end

      end

      # 文章・コード・表から空欄IDを抽出する
      used_ids = extract_blank_ids(block, path)

      # 定義されていない空欄を検出する
      used_ids.each do |id|

        add_error(
          "#{path}.blanks",
          "空欄ID「#{id}」が定義されていません。"
        )

      end

      return

    end

    unless %w[text code table].include?(block["type"])
      add_error(
        "#{path}.blanks",
        "このブロックでは空欄を使用できません。"
      )
      return
    end

    blanks = block["blanks"]

    unless blanks.is_a?(Array)
      add_error(
        "#{path}.blanks",
        "配列で指定してください。"
      )
      return
    end

    if blanks.length > MAX_BLANKS
      add_error(
        "#{path}.blanks",
        "空欄の定義数が上限を超えています。"
      )
      return
    end

    defined_ids = []

    blanks.each_with_index do |blank, index|

      blank_path = "#{path}.blanks[#{index}]"

      id = validate_blank_definition(
        blank,
        blank_path
      )

      next if id.nil?

      if defined_ids.include?(id)
        add_error(
          "#{blank_path}.id",
          "空欄IDが重複しています。"
        )
      else
        defined_ids << id
      end

    end

    used_ids = extract_blank_ids(block, path)

    validate_blank_decorations(block, path)

    # 未定義の空欄を検出
    (used_ids - defined_ids).each do |id|
      add_error(
        "#{path}.blanks",
        "空欄ID「#{id}」が定義されていません。"
      )
    end

    # 使用されていない空欄を検出
    (defined_ids - used_ids).each do |id|
      add_error(
        "#{path}.blanks",
        "空欄ID「#{id}」が使用されていません。"
      )
    end

  end


  # 個別の空欄定義を検証
  def validate_blank_definition(blank, path)

    unless blank.is_a?(Hash)
      add_error(
        path,
        "Hash形式で指定してください。"
      )
      return nil
    end

    # 許可されていない項目の検出
    (blank.keys - SUPPORTED_BLANK_KEYS).each do |key|
      add_error(
        "#{path}.#{key}",
        "空欄定義では使用できない項目です。"
      )
    end

    id = blank["id"]

    valid_id =
      id.is_a?(String) &&
      id.length <= MAX_BLANK_ID_LENGTH &&
      id.match?(BLANK_ID_PATTERN)

    unless valid_id
      add_error(
        "#{path}.id",
        "空欄IDは英字で始まる32文字以内の英数字で指定してください。"
      )
    end

    label = blank["label"]

    unless label.is_a?(String) &&
          !label.strip.empty? &&
          label.length <= MAX_BLANK_LABEL_LENGTH &&
          !label.match?(/[\r\n\t]/)

      add_error(
        "#{path}.label",
        "空欄ラベルは改行やタブを含まない20文字以内の文字列で指定してください。"
      )

    end

    size = blank.fetch("size", "medium")

    unless SUPPORTED_BLANK_SIZES.include?(size)
      add_error(
        "#{path}.size",
        "未対応の空欄サイズです。"
      )
    end

    valid_id ? id : nil

  end


  # 表の見出しとデータ行からセルを取得
  def extract_table_cells(block)

    cells = []

    headers = block["headers"]

    if headers.is_a?(Array)
      cells.concat(headers)
    end

    rows = block["rows"]

    if rows.is_a?(Array)

      rows.each do |row|

        next unless row.is_a?(Array)

        cells.concat(row)
      end

    end

    cells

  end

  # ブロック内で使用されている空欄IDを抽出
  def extract_blank_ids(block, path)

    values = case block["type"]

            when "text"

              [block["content"]]

            when "code"

              block["lines"].is_a?(Array) ? block["lines"] : []

            when "table"

              extract_table_cells(block)

            else

              []

            end

    used_ids = []

    values.each do |value|

      case value

      when String

        ids = value.scan(BLANK_TOKEN_PATTERN).flatten

        used_ids.concat(ids)

        # 正常な空欄記号を取り除いた後、
        # 不正な空欄記号が残っていないか確認する
        remaining_text = value.gsub(
          BLANK_TOKEN_PATTERN,
          ""
        )

        if remaining_text.include?("{{blank:")

          add_error(
            "#{path}.blanks",
            "空欄の記述形式が正しくありません。"
          )

        end

      when Hash

        next unless block["type"] == "table"
        next unless value.keys == ["blank"]

        id = value["blank"]

        if id.is_a?(String) &&
          id.length <= MAX_BLANK_ID_LENGTH &&
          id.match?(BLANK_ID_PATTERN)

          used_ids << id

        end

      end

    end

    used_ids.uniq

  end

  # 文章装飾の内側に空欄がないか検証する
  def validate_blank_decorations(block, path)

    return unless block["format"] == "markdown"

    values = case block["type"]

            when "text"

              [block["content"]]

            when "table"

              extract_table_cells(block)

            else

              []

            end

    values.each do |content|

      next unless content.is_a?(String)

      content.scan(BLANK_DECORATION_PATTERN).each do |decoration|

        next unless decoration.match?(BLANK_TOKEN_PATTERN)

        error_path =
          block["type"] == "table" ?
            "#{path}.blanks" :
            "#{path}.content"

        add_error(
          error_path,
          "文章装飾の内側に空欄を記述することはできません。"
        )

        return

      end

    end

  end


    # エラー情報の追加
    def add_error(path, message)

      @errors << {
        path: path,
        message: message
      }

    end

  end
end
