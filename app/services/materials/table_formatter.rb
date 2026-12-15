require_relative "blank_formatter"

module Materials
  class TableFormatter

    # 表データの初期設定
    def initialize(block)

      @block = block

      @style = block.fetch("style", "standard")
      @format = block.fetch("format", "plain")

      @caption = block["caption"]

      @headers = block["headers"]
      @rows = block.fetch("rows")

      @column_count = @rows.first.length
      @row_count = @rows.length

      @alignments = block.fetch(
        "alignments",
        Array.new(@column_count, "auto")
      )

      @blanks = block.fetch("blanks", [])
      @highlights = block.fetch("highlights", [])

      @blank_formatter = Materials::BlankFormatter.new(@blanks)
      @highlight_map = build_highlight_map

    end

    # 描画用の表データを生成する
    def format

      {
        style: @style,
        caption: @caption,
        format: @format,
        column_count: @column_count,
        row_count: @row_count,
        has_headers: !@headers.nil?,
        headers: build_formatted_headers,
        rows: build_formatted_rows,
        array_metadata: build_array_metadata
      }

    end

    private

    # 見出しの描画用データを生成する
    def build_formatted_headers

      return [] if @headers.nil?

      @headers.each_with_index.map do |cell, column_index|

        format_cell(
          cell,
          column_index: column_index,
          header: true
        ).merge(
          column_index: column_index,
          highlight: nil
        )

      end

    end

    # データ行の描画用データを生成する
    def build_formatted_rows

      @rows.each_with_index.map do |row, row_index|

        row.each_with_index.map do |cell, column_index|

          format_cell(
            cell,
            column_index: column_index
          ).merge(
            row_index: row_index,
            column_index: column_index,
            highlight: resolve_highlight(
              row_index,
              column_index
            )
          )

        end

      end

    end

    # セルの描画用データを生成する
    def format_cell(
        cell,
        column_index:,
        header: false
      )

      value_type = detect_value_type(cell)
      text = format_cell_text(cell)

      tokens = build_cell_tokens(
        cell,
        value_type,
        text
      )

      {
        value: cell,
        value_type: value_type,
        text: text,
        alignment: resolve_alignment(
          value_type,
          column_index,
          header: header
        ),
        tokens: tokens,
        has_blank: tokens.any? do |token|
          token[:type] == "blank"
        end
      }

    end


    # セルのデータ型を判定する
    def detect_value_type(cell)

      case cell

      when String
        "string"

      when Integer
        "integer"

      when Float
        "float"

      when NilClass
        "null"

      when Hash
        "blank"

      else
        raise ArgumentError, "未対応のセルデータ形式です。"

      end

    end


    # セルの表示用文字列を生成する
    def format_cell_text(cell)

      case cell

      when String

        cell.gsub(/\r\n?/, "\n")

      when Integer, Float

        cell.to_s

      when NilClass, Hash

        ""

      else

        raise ArgumentError, "未対応のセルデータ形式です。"

      end

    end

    # セルの文字揃えを決定する
    def resolve_alignment(
      value_type,
      column_index,
      header: false
    )

      specified_alignment = @alignments[column_index]

      # 明示的な指定を最優先する
      unless specified_alignment == "auto"
        return specified_alignment
      end

      # 見出しは中央揃え
      return "center" if header

      # 表形式に応じて自動決定する
      resolve_auto_alignment(value_type)

    end


    # 表形式とデータ型に応じた文字揃え
    def resolve_auto_alignment(value_type)

      case @style

      when "array", "trace", "combination"

        "center"

      when "standard", "relational"

        case value_type

        when "integer", "float"
          "right"

        when "string"
          "left"

        when "null", "blank"
          "center"

        else
          raise ArgumentError, "未対応のセルデータ形式です。"

        end

      else

        raise ArgumentError, "未対応の表形式です。"

      end

    end

    # セルの内容を描画用トークンに変換する
    def build_cell_tokens(
        cell,
        value_type,
        text
      )

      case value_type

      when "blank"

        build_blank_cell_tokens(cell)

      when "string"

        @blank_formatter.tokenize(text)

      when "integer", "float"

        [
          {
            type: "text",
            content: text
          }
        ]

      when "null"

        []

      else

        raise ArgumentError, "未対応のセルデータ形式です。"

      end

    end


    # 空欄オブジェクトをトークンに変換する
    def build_blank_cell_tokens(cell)

      blank_id = cell.fetch("blank")

      definition = @blank_formatter.find(blank_id)

      unless definition

        raise ArgumentError,
          "空欄ID「#{blank_id}」が定義されていません。"

      end

      [
        {
          type: "blank",
          blank: definition
        }
      ]

    end

    # 強調表示の設定を検索用Hashに変換する
    def build_highlight_map

      highlight_map = {}

      @highlights.each do |highlight|

        target = [
          highlight["row"],
          highlight["column"]
        ]

        highlight_map[target] = highlight.fetch("variant")

      end

      highlight_map

    end

    # セルに適用する強調表示を決定する
    def resolve_highlight(
        row_index,
        column_index
      )

      # セル単体の強調を最優先する
      cell_highlight = @highlight_map[
        [row_index, column_index]
      ]

      return cell_highlight if cell_highlight

      # 次に行全体の強調を確認する
      row_highlight = @highlight_map[
        [row_index, nil]
      ]

      return row_highlight if row_highlight

      # 最後に列全体の強調を確認する
      column_highlight = @highlight_map[
        [nil, column_index]
      ]

      return column_highlight if column_highlight

      # 強調表示の指定がない場合
      nil

    end

    # 配列表示に必要な追加情報を生成する
    def build_array_metadata

      return nil unless @style == "array"

      dimensions = @row_count == 1 ? 1 : 2

      show_row_indices = dimensions == 2

      show_column_indices = @headers.nil?

      {
        dimensions: dimensions,

        show_row_indices: show_row_indices,

        show_column_indices: show_column_indices,

        row_indices: show_row_indices ?
          (0...@row_count).to_a : [],

        column_indices: (0...@column_count).to_a
      }

    end

  end
end