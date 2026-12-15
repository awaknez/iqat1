module Materials
  class TableValidator

    # 対応する表の種類
    SUPPORTED_STYLES = %w[
      standard
      array
      trace
      combination
      relational
    ].freeze

    # 対応する文字装飾形式
    SUPPORTED_FORMATS = %w[
      plain
      markdown
    ].freeze

    # 対応する文字揃え
    SUPPORTED_ALIGNMENTS = %w[
      auto
      left
      center
      right
    ].freeze

    SUPPORTED_HIGHLIGHT_VARIANTS = %w[
      focus
      correct
      incorrect
      reference
    ].freeze

    SUPPORTED_HIGHLIGHT_KEYS = %w[
      row
      column
      variant
    ].freeze

    MAX_HIGHLIGHTS = 300

    # 表のデータ量に関する上限
    MAX_ROWS = 200
    MAX_COLUMNS = 30
    MAX_CELLS = 3000
    MAX_CELL_LENGTH = 2000

    attr_reader :errors

    def initialize(block, path)
      @block = block
      @path = path
      @errors = []
    end

    # 表データ全体の検証
    def valid?

      @errors.clear

      validate_style
      validate_format
      validate_caption
      validate_structure

      @errors.empty?

    end

    private

    # 表の種類を検証
    def validate_style

      style = @block.fetch("style", "standard")

      unless SUPPORTED_STYLES.include?(style)
        add_error(
          "#{@path}.style",
          "未対応の表形式です。"
        )
      end

    end

    # 文字装飾形式を検証
    def validate_format

      format = @block.fetch("format", "plain")

      unless SUPPORTED_FORMATS.include?(format)
        add_error(
          "#{@path}.format",
          "未対応の文章形式です。"
        )
      end

    end

    # 表のタイトルを検証
    def validate_caption

      return unless @block.key?("caption")

      caption = @block["caption"]

      unless caption.is_a?(String) &&
             !caption.strip.empty? &&
             !caption.match?(/[\r\n]/) &&
             caption.length <= MAX_CELL_LENGTH

        add_error(
          "#{@path}.caption",
          "表のタイトルは改行を含まない2000文字以内の空でない文字列で指定してください。"
        )

      end

    end

    # 表の基本構造を検証
    def validate_structure

      rows = @block["rows"]

      unless rows.is_a?(Array)
        add_error(
          "#{@path}.rows",
          "配列で指定してください。"
        )
        return
      end

      if rows.empty?
        add_error(
          "#{@path}.rows",
          "表のデータを1行以上指定してください。"
        )
        return
      end

      if rows.length > MAX_ROWS
        add_error(
          "#{@path}.rows",
          "表の行数が上限を超えています。"
        )
        return
      end

      # 最初の行から表の列数を取得
      first_row = rows.first

      unless first_row.is_a?(Array)
        add_error(
          "#{@path}.rows[0]",
          "配列で指定してください。"
        )
        return
      end

      column_count = first_row.length

      unless (1..MAX_COLUMNS).include?(column_count)
        add_error(
          "#{@path}.rows[0]",
          "列数は1から30までの範囲で指定してください。"
        )
        return
      end

      # 各行の構造を検証
      validate_rows(rows, column_count)

      # 見出しの構造を検証
      validate_headers(column_count)

      # セル総数を検証
      validate_cell_count(rows)

      # 基本構造に問題がある場合は
      # セル単位の検証を行わない
      return unless @errors.empty?

      # セルの内容を検証
      validate_cells(rows)

      # 見出しセルの内容を検証
      validate_header_cells

      # 文字揃えを検証
      validate_alignments(column_count)

      validate_highlights(rows.length, column_count)
    end

    # 各行の列数を検証
    def validate_rows(rows, column_count)

      rows.each_with_index do |row, index|

        row_path = "#{@path}.rows[#{index}]"

        unless row.is_a?(Array)
          add_error(
            row_path,
            "配列で指定してください。"
          )
          next
        end

        unless row.length == column_count
          add_error(
            row_path,
            "表の列数が一致していません。"
          )
        end

      end

    end

    # 見出しの構造を検証
    def validate_headers(column_count)

      return unless @block.key?("headers")

      headers = @block["headers"]

      unless headers.is_a?(Array)
        add_error(
          "#{@path}.headers",
          "配列で指定してください。"
        )
        return
      end

      unless headers.length == column_count
        add_error(
          "#{@path}.headers",
          "見出しと表の列数が一致していません。"
        )
      end

    end

    # セル総数を検証
    def validate_cell_count(rows)

      cell_count = rows.sum do |row|
        row.is_a?(Array) ? row.length : 0
      end

      headers = @block["headers"]

      if headers.is_a?(Array)
        cell_count += headers.length
      end

      if cell_count > MAX_CELLS
        add_error(
          "#{@path}.rows",
          "表のセル総数が上限を超えています。"
        )
      end

    end

    # ========================================
    # セルデータの検証
    # ========================================

    # データ行の各セルを検証
    def validate_cells(rows)

      rows.each_with_index do |row, row_index|

        row.each_with_index do |cell, column_index|

          cell_path =
            "#{@path}.rows[#{row_index}][#{column_index}]"

          validate_cell(cell, cell_path)

        end

      end

    end

    # 見出しセルの検証
    def validate_header_cells

      return unless @block.key?("headers")

      @block["headers"].each_with_index do |cell, index|

        cell_path = "#{@path}.headers[#{index}]"

        validate_cell(cell, cell_path)

      end

    end

    # 個別のセルを検証
    def validate_cell(cell, path)

      case cell

      when String

        if cell.length > MAX_CELL_LENGTH
          add_error(
            path,
            "セルの文字数が上限を超えています。"
          )
        end

      when Integer

        # 整数は許可

      when Float

        unless cell.finite?
          add_error(
            path,
            "有限の数値を指定してください。"
          )
        end

      when NilClass

        # 値のないセルは許可

      when Hash

        validate_blank_cell(cell, path)

      else

        add_error(
          path,
          "未対応のセルデータ形式です。"
        )

      end

    end

    # 空欄オブジェクトの基本構造を検証
    def validate_blank_cell(cell, path)

      unless cell.keys == ["blank"]

        add_error(
          path,
          "セルのオブジェクトにはblankのみ指定できます。"
        )

        return

      end

      id = cell["blank"]

      unless id.is_a?(String) &&
            id.length <= 32 &&
            id.match?(/\A[A-Za-z][A-Za-z0-9]*\z/)

        add_error(
          "#{path}.blank",
          "空欄IDは英字で始まる32文字以内の英数字で指定してください。"
        )

      end

    end

    # ========================================
    # 文字揃えの検証
    # ========================================

    def validate_alignments(column_count)

      return unless @block.key?("alignments")

      alignments = @block["alignments"]

      unless alignments.is_a?(Array)

        add_error(
          "#{@path}.alignments",
          "配列で指定してください。"
        )

        return

      end

      unless alignments.length == column_count

        add_error(
          "#{@path}.alignments",
          "文字揃えの設定数と表の列数が一致していません。"
        )

        return

      end

      alignments.each_with_index do |alignment, index|

        unless SUPPORTED_ALIGNMENTS.include?(alignment)

          add_error(
            "#{@path}.alignments[#{index}]",
            "未対応の文字揃えです。"
          )

        end

      end

    end

    # 強調表示の設定を検証する
    def validate_highlights(row_count, column_count)

      return unless @block.key?("highlights")

      highlights = @block["highlights"]

      unless highlights.is_a?(Array)

        add_error(
          "#{@path}.highlights",
          "配列で指定してください。"
        )

        return

      end

      if highlights.length > MAX_HIGHLIGHTS

        add_error(
          "#{@path}.highlights",
          "強調表示の設定数が上限を超えています。"
        )

        return

      end

      used_targets = []

      highlights.each_with_index do |highlight, index|

        highlight_path = "#{@path}.highlights[#{index}]"

        target = validate_highlight(
          highlight,
          highlight_path,
          row_count,
          column_count
        )

        next if target.nil?

        if used_targets.include?(target)

          add_error(
            highlight_path,
            "同じ対象への強調表示が重複しています。"
          )

        else

          used_targets << target

        end

      end

    end

    # 個々の強調表示設定を検証する
    def validate_highlight(
      highlight,
      path,
      row_count,
      column_count
    )

      unless highlight.is_a?(Hash)

        add_error(
          path,
          "Hash形式で指定してください。"
        )

        return nil

      end

      error_count = @errors.length

      # 未対応の設定項目を検証する
      (highlight.keys - SUPPORTED_HIGHLIGHT_KEYS).each do |key|

        add_error(
          "#{path}.#{key}",
          "強調表示では使用できない項目です。"
        )

      end

      has_row = highlight.key?("row")
      has_column = highlight.key?("column")

      # 強調対象が指定されているか確認する
      unless has_row || has_column

        add_error(
          path,
          "行または列を指定してください。"
        )

      end

      # 行番号の検証
      if has_row

        row = highlight["row"]

        unless row.is_a?(Integer) &&
              row >= 0 &&
              row < row_count

          add_error(
            "#{path}.row",
            "存在する行番号を整数で指定してください。"
          )

        end

      end

      # 列番号の検証
      if has_column

        column = highlight["column"]

        unless column.is_a?(Integer) &&
              column >= 0 &&
              column < column_count

          add_error(
            "#{path}.column",
            "存在する列番号を整数で指定してください。"
          )

        end

      end

      # 強調表示の種類を検証する
      variant = highlight["variant"]

      unless SUPPORTED_HIGHLIGHT_VARIANTS.include?(variant)

        add_error(
          "#{path}.variant",
          "未対応の強調表示です。"
        )

      end

      # エラーがある場合は重複検証の対象外とする
      return nil if @errors.length > error_count

      # 強調対象を識別するための配列を返す
      [
        highlight["row"],
        highlight["column"]
      ]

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