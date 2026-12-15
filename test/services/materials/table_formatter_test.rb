require "minitest/autorun"

require_relative "../../../app/services/materials/table_formatter"

class TableFormatterTest < Minitest::Test

  def base_table
    {
      "type" => "table",
      "headers" => ["Name", "Price"],
      "rows" => [
        ["Notebook", 120],
        ["Pencil", 80]
      ]
    }
  end

  def format_table(block = base_table)
    Materials::TableFormatter.new(block).format
  end

  def cell_at(result, row, column)
    result[:rows][row][column]
  end

  def row_alignments(result)
    result[:rows].map do |row|
      row.map { |cell| cell[:alignment] }
    end
  end

  def row_highlights(result)
    result[:rows].map do |row|
      row.map { |cell| cell[:highlight] }
    end
  end

    # ========================================
  # A. 基本構造・初期値
  # ========================================

  # A01. 初期設定
  def test_default_settings
    result = format_table

    assert_equal "standard", result[:style]
    assert_equal "plain", result[:format]
    assert_nil result[:caption]
    assert_nil result[:array_metadata]
  end

  # A02. 明示的な設定
  def test_explicit_settings
    block = base_table.merge(
      "style" => "relational",
      "format" => "markdown",
      "caption" => "商品一覧"
    )

    result = format_table(block)

    assert_equal "relational", result[:style]
    assert_equal "markdown", result[:format]
    assert_equal "商品一覧", result[:caption]
  end

  # A03. 行数と列数
  def test_row_and_column_counts
    result = format_table

    assert_equal 2, result[:row_count]
    assert_equal 2, result[:column_count]
    assert_equal 2, result[:rows].length
    assert_equal 2, result[:rows][0].length
  end

  # A04. 見出しがある場合
  def test_table_with_headers
    result = format_table

    assert_equal true, result[:has_headers]
    assert_equal 2, result[:headers].length

    assert_equal(
      ["Name", "Price"],
      result[:headers].map { |cell| cell[:text] }
    )
  end

  # A05. 見出しがない場合
  def test_table_without_headers
    block = base_table
    block.delete("headers")

    result = format_table(block)

    assert_equal false, result[:has_headers]
    assert_equal [], result[:headers]
    assert_equal 2, result[:row_count]
  end

  # A06. 行番号と列番号
  def test_cell_indices
    result = format_table

    result[:rows].each_with_index do |row, i|
      row.each_with_index do |cell, j|
        assert_equal i, cell[:row_index]
        assert_equal j, cell[:column_index]
      end
    end

    result[:headers].each_with_index do |cell, j|
      assert_equal j, cell[:column_index]
      refute cell.key?(:row_index)
    end
  end

    # ========================================
  # B. セルのデータ整形
  # ========================================

  # B01. 整数型
  def test_integer_cell
    result = format_table(
      "type" => "table",
      "rows" => [[100]]
    )

    cell = cell_at(result, 0, 0)

    assert_equal 100, cell[:value]
    assert_equal "integer", cell[:value_type]
    assert_equal "100", cell[:text]
  end

  # B02. 浮動小数点数型
  def test_float_cell
    result = format_table(
      "type" => "table",
      "rows" => [[3.14]]
    )

    cell = cell_at(result, 0, 0)

    assert_equal 3.14, cell[:value]
    assert_equal "float", cell[:value_type]
    assert_equal "3.14", cell[:text]
  end

  # B03. 文字列型と日本語
  def test_string_cell
    result = format_table(
      "type" => "table",
      "rows" => [["ノート"]]
    )

    cell = cell_at(result, 0, 0)

    assert_equal "ノート", cell[:value]
    assert_equal "string", cell[:value_type]
    assert_equal "ノート", cell[:text]
  end

  # B04. 先頭の0を保持する
  def test_leading_zeros
    result = format_table(
      "type" => "table",
      "rows" => [["001", "00101010", "3.140"]]
    )

    assert_equal(
      ["001", "00101010", "3.140"],
      result[:rows][0].map { |cell| cell[:text] }
    )

    assert_equal(
      ["string", "string", "string"],
      result[:rows][0].map { |cell| cell[:value_type] }
    )
  end

  # B05. nilと空文字列の区別
  def test_null_and_empty_string
    result = format_table(
      "type" => "table",
      "rows" => [[nil, ""]]
    )

    null_cell = cell_at(result, 0, 0)
    empty_cell = cell_at(result, 0, 1)

    assert_nil null_cell[:value]
    assert_equal "null", null_cell[:value_type]
    assert_equal "", null_cell[:text]

    assert_equal "", empty_cell[:value]
    assert_equal "string", empty_cell[:value_type]
    assert_equal "", empty_cell[:text]
  end

  # B06. 改行コードの統一
  def test_line_break_normalization
    original = "A\r\nB\rC\nD"

    result = format_table(
      "type" => "table",
      "rows" => [[original]]
    )

    cell = cell_at(result, 0, 0)

    assert_equal original, cell[:value]
    assert_equal "A\nB\nC\nD", cell[:text]
  end

  # B07. HTMLやMarkdownを勝手に変換しない
  def test_raw_text_preservation
    result = format_table(
      "type" => "table",
      "format" => "markdown",
      "rows" => [
        ["<script>alert(1)</script>", "**重要**"]
      ]
    )

    assert_equal(
      "<script>alert(1)</script>",
      cell_at(result, 0, 0)[:text]
    )

    assert_equal(
      "**重要**",
      cell_at(result, 0, 1)[:text]
    )
  end

    # ========================================
  # C. 文字揃え
  # ========================================

  # C01. 標準表の自動設定
  def test_standard_alignment
    result = format_table

    assert_equal(
      ["center", "center"],
      result[:headers].map { |cell| cell[:alignment] }
    )

    assert_equal(
      [["left", "right"], ["left", "right"]],
      row_alignments(result)
    )
  end

  # C02. 関係データベースの自動設定
  def test_relational_alignment
    block = base_table.merge(
      "style" => "relational",
      "rows" => [["001", 100]]
    )

    result = format_table(block)

    assert_equal(
      [["left", "right"]],
      row_alignments(result)
    )
  end

  # C03. 中央揃えを基本とする表形式
  def test_centered_table_styles
    %w[array trace combination].each do |style|
      block = base_table.merge("style" => style)

      result = format_table(block)

      assert_equal(
        [["center", "center"], ["center", "center"]],
        row_alignments(result),
        "style: #{style}"
      )
    end
  end

  # C04. 明示的な文字揃えを優先する
  def test_explicit_alignment
    block = base_table.merge(
      "alignments" => ["right", "left"]
    )

    result = format_table(block)

    assert_equal(
      ["right", "left"],
      result[:headers].map { |cell| cell[:alignment] }
    )

    assert_equal(
      [["right", "left"], ["right", "left"]],
      row_alignments(result)
    )
  end

  # C05. 自動設定と明示的な設定の混在
  def test_mixed_alignment
    block = base_table.merge(
      "alignments" => ["center", "auto"]
    )

    result = format_table(block)

    assert_equal(
      [["center", "right"], ["center", "right"]],
      row_alignments(result)
    )
  end

  # C06. 空欄・nil・空文字列の文字揃え
  def test_blank_and_null_alignment
    result = format_table(
      "type" => "table",
      "rows" => [[{"blank" => "A"}, nil, ""]],
      "blanks" => [
        {"id" => "A", "label" => "ア"}
      ]
    )

    assert_equal(
      [["center", "center", "left"]],
      row_alignments(result)
    )
  end

    # ========================================
  # D. 空欄表示
  # ========================================

  # D01. セル全体を空欄にする
  def test_blank_object
    result = format_table(
      "type" => "table",
      "rows" => [[{"blank" => "A"}]],
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア",
          "size" => "large"
        }
      ]
    )

    cell = cell_at(result, 0, 0)

    assert_equal "blank", cell[:value_type]
    assert_equal "", cell[:text]
    assert_equal true, cell[:has_blank]

    assert_equal(
      [
        {
          type: "blank",
          blank: {
            id: "A",
            label: "ア",
            size: "large"
          }
        }
      ],
      cell[:tokens]
    )
  end

  # D02. 文字列内の空欄
  def test_inline_blank
    result = format_table(
      "type" => "table",
      "rows" => [["合計{{blank:A}}円"]],
      "blanks" => [
        {"id" => "A", "label" => "ア"}
      ]
    )

    cell = cell_at(result, 0, 0)

    assert_equal true, cell[:has_blank]

    assert_equal(
      [
        {type: "text", content: "合計"},
        {
          type: "blank",
          blank: {
            id: "A",
            label: "ア",
            size: "medium"
          }
        },
        {type: "text", content: "円"}
      ],
      cell[:tokens]
    )
  end

  # D03. 見出しの空欄
  def test_header_blank
    result = format_table(
      "type" => "table",
      "headers" => ["i", {"blank" => "A"}],
      "rows" => [[0, 10]],
      "blanks" => [
        {"id" => "A", "label" => "ア"}
      ]
    )

    cell = result[:headers][1]

    assert_equal true, cell[:has_blank]
    assert_equal "blank", cell[:tokens][0][:type]
    assert_equal "ア", cell[:tokens][0][:blank][:label]
    assert_equal "center", cell[:alignment]
  end

  # D04. 同じ空欄IDを複数のセルで使用する
  def test_repeated_blank_id
    result = format_table(
      "type" => "table",
      "rows" => [
        [{"blank" => "A"}, "{{blank:A}}"]
      ],
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア",
          "size" => "small"
        }
      ]
    )

    first = cell_at(result, 0, 0)
    second = cell_at(result, 0, 1)

    assert_equal first[:tokens], second[:tokens]
    assert_equal true, first[:has_blank]
    assert_equal true, second[:has_blank]
  end

  # D05. 1つのセルに複数の空欄を含める
  def test_multiple_blanks
    result = format_table(
      "type" => "table",
      "rows" => [["{{blank:A}} + {{blank:B}}"]],
      "blanks" => [
        {"id" => "A", "label" => "ア"},
        {"id" => "B", "label" => "イ"}
      ]
    )

    tokens = cell_at(result, 0, 0)[:tokens]

    assert_equal(
      ["blank", "text", "blank"],
      tokens.map { |token| token[:type] }
    )

    assert_equal "A", tokens[0][:blank][:id]
    assert_equal " + ", tokens[1][:content]
    assert_equal "B", tokens[2][:blank][:id]
  end

  # D06. 空欄を含まない通常のセル
  def test_cells_without_blanks
    result = format_table(
      "type" => "table",
      "rows" => [[100, 3.14, "001", nil, ""]]
    )

    cells = result[:rows][0]

    cells.each do |cell|
      assert_equal false, cell[:has_blank]
    end

    assert_equal(
      [{type: "text", content: "100"}],
      cells[0][:tokens]
    )

    assert_equal(
      [{type: "text", content: "3.14"}],
      cells[1][:tokens]
    )

    assert_equal(
      [{type: "text", content: "001"}],
      cells[2][:tokens]
    )

    assert_equal [], cells[3][:tokens]
    assert_equal [], cells[4][:tokens]
  end

  # D07. 空欄定義がない文字列を保持する
  def test_literal_blank_marker
    result = format_table(
      "type" => "table",
      "rows" => [["{{blank:A}}"]]
    )

    cell = cell_at(result, 0, 0)

    assert_equal false, cell[:has_blank]

    assert_equal(
      [{type: "text", content: "{{blank:A}}"}],
      cell[:tokens]
    )
  end

  # D08. 未定義の空欄オブジェクト
  def test_undefined_blank_object
    block = {
      "type" => "table",
      "rows" => [[{"blank" => "A"}]]
    }

    assert_raises(ArgumentError) do
      format_table(block)
    end
  end

    # ========================================
  # E. 強調表示
  # ========================================

  # E01. セル単体の強調表示
  def test_cell_highlight
    block = base_table.merge(
      "highlights" => [
        {
          "row" => 1,
          "column" => 1,
          "variant" => "focus"
        }
      ]
    )

    result = format_table(block)

    assert_equal(
      [[nil, nil], [nil, "focus"]],
      row_highlights(result)
    )
  end

  # E02. 行全体の強調表示
  def test_row_highlight
    block = base_table.merge(
      "highlights" => [
        {"row" => 0, "variant" => "incorrect"}
      ]
    )

    result = format_table(block)

    assert_equal(
      [["incorrect", "incorrect"], [nil, nil]],
      row_highlights(result)
    )
  end

  # E03. 列全体の強調表示
  def test_column_highlight
    block = base_table.merge(
      "highlights" => [
        {"column" => 1, "variant" => "reference"}
      ]
    )

    result = format_table(block)

    assert_equal(
      [[nil, "reference"], [nil, "reference"]],
      row_highlights(result)
    )
  end

  # E04. セル・行・列の優先順位
  def test_highlight_priority
    highlights = [
      {"column" => 1, "variant" => "reference"},
      {"row" => 1, "variant" => "focus"},
      {
        "row" => 1,
        "column" => 1,
        "variant" => "correct"
      }
    ]

    expected = [
      [nil, "reference"],
      ["focus", "correct"]
    ]

    highlights.permutation.each do |settings|
      block = base_table.merge(
        "highlights" => settings
      )

      result = format_table(block)

      assert_equal expected, row_highlights(result)
    end

    # セル単体の指定がない場合
    block = base_table.merge(
      "highlights" => highlights.first(2)
    )

    assert_equal(
      [[nil, "reference"], ["focus", "focus"]],
      row_highlights(format_table(block))
    )
  end

  # E05. 見出しには強調表示を適用しない
  def test_headers_are_not_highlighted
    block = base_table.merge(
      "highlights" => [
        {"column" => 0, "variant" => "reference"}
      ]
    )

    result = format_table(block)

    result[:headers].each do |cell|
      assert_nil cell[:highlight]
    end

    assert_equal(
      [["reference", nil], ["reference", nil]],
      row_highlights(result)
    )
  end

  # E06. 強調表示がない場合
  def test_no_highlights
    result = format_table

    assert_equal(
      [[nil, nil], [nil, nil]],
      row_highlights(result)
    )

    result[:headers].each do |cell|
      assert_nil cell[:highlight]
    end
  end

    # ========================================
  # F. 配列表示
  # ========================================

  # F01. 一次元配列
  def test_one_dimensional_array
    result = format_table(
      "type" => "table",
      "style" => "array",
      "rows" => [[10, 20, 30, 40, 50]]
    )

    assert_equal(
      {
        dimensions: 1,
        show_row_indices: false,
        show_column_indices: true,
        row_indices: [],
        column_indices: [0, 1, 2, 3, 4]
      },
      result[:array_metadata]
    )
  end

  # F02. 二次元配列
  def test_two_dimensional_array
    result = format_table(
      "type" => "table",
      "style" => "array",
      "rows" => [
        [10, 20, 30],
        [40, 50, 60]
      ]
    )

    assert_equal(
      {
        dimensions: 2,
        show_row_indices: true,
        show_column_indices: true,
        row_indices: [0, 1],
        column_indices: [0, 1, 2]
      },
      result[:array_metadata]
    )
  end

  # F03. 要素が1つの場合と1列の二次元配列
  def test_array_boundary_cases
    single = format_table(
      "type" => "table",
      "style" => "array",
      "rows" => [[100]]
    )

    assert_equal 1, single[:array_metadata][:dimensions]
    assert_equal [], single[:array_metadata][:row_indices]
    assert_equal [0], single[:array_metadata][:column_indices]

    vertical = format_table(
      "type" => "table",
      "style" => "array",
      "rows" => [[10], [20], [30]]
    )

    assert_equal 2, vertical[:array_metadata][:dimensions]

    assert_equal(
      [0, 1, 2],
      vertical[:array_metadata][:row_indices]
    )

    assert_equal(
      [0],
      vertical[:array_metadata][:column_indices]
    )
  end

  # F04. 明示的な見出しを優先する
  def test_array_with_headers
    [
      [[10, 20]],
      [[10, 20], [30, 40]]
    ].each do |rows|

      result = format_table(
        "type" => "table",
        "style" => "array",
        "headers" => ["A", "B"],
        "rows" => rows
      )

      metadata = result[:array_metadata]

      assert_equal false, metadata[:show_column_indices]
      assert_equal rows.length > 1, metadata[:show_row_indices]
      assert_equal [0, 1], metadata[:column_indices]

      assert_equal(
        ["A", "B"],
        result[:headers].map { |cell| cell[:text] }
      )
    end
  end

  # F05. 配列以外には追加情報を生成しない
  def test_non_array_styles
    %w[standard trace combination relational].each do |style|
      block = base_table.merge("style" => style)

      result = format_table(block)

      assert_nil result[:array_metadata]
    end
  end

    # ========================================
  # G. 複合機能・再実行
  # ========================================

  # G01. 配列・空欄・強調表示・文字揃えの共存
  def test_combined_features
    block = {
      "type" => "table",
      "style" => "array",
      "caption" => "Data",
      "rows" => [
        [10, 20, {"blank" => "A"}, 40, 50]
      ],
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア",
          "size" => "small"
        }
      ],
      "highlights" => [
        {
          "row" => 0,
          "column" => 2,
          "variant" => "focus"
        }
      ]
    }

    result = format_table(block)

    cell = cell_at(result, 0, 2)

    assert_equal "array", result[:style]
    assert_equal "Data", result[:caption]
    assert_equal 1, result[:row_count]
    assert_equal 5, result[:column_count]

    assert_equal(
      [0, 1, 2, 3, 4],
      result[:array_metadata][:column_indices]
    )

    assert_equal "blank", cell[:value_type]
    assert_equal true, cell[:has_blank]
    assert_equal "center", cell[:alignment]
    assert_equal "focus", cell[:highlight]

    assert_equal "ア", cell[:tokens][0][:blank][:label]
    assert_equal "small", cell[:tokens][0][:blank][:size]

    assert_equal 0, cell[:row_index]
    assert_equal 2, cell[:column_index]

    assert_equal 5, result[:rows][0].length
  end

  # G02. 再実行と元データの保持
  def test_repeatability_and_original_data
    block = base_table.merge(
      "style" => "array",
      "rows" => [
        ["A\r\nB", {"blank" => "A"}]
      ],
      "blanks" => [
        {"id" => "A", "label" => "ア"}
      ],
      "highlights" => [
        {"column" => 1, "variant" => "focus"}
      ]
    )

    original = Marshal.load(Marshal.dump(block))

    formatter = Materials::TableFormatter.new(block)

    first_result = formatter.format
    second_result = formatter.format

    assert_equal first_result, second_result
    assert_equal original, block

    assert_equal(
      "A\r\nB",
      block["rows"][0][0]
    )

    assert_equal(
      "A\nB",
      first_result[:rows][0][0][:text]
    )
  end
end