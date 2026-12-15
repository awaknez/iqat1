require "minitest/autorun"
require_relative "../../../app/services/materials/validator"

class TableValidatorTest < Minitest::Test

  # 基本となる正常な表データ
  def base_table

    {
      "type" => "table",
      "headers" => ["商品", "価格"],
      "rows" => [
        ["商品A", 100],
        ["商品B", 200]
      ]
    }

  end

  # 教材データを生成する
  def build_document(block)

    {
      "version" => 1,
      "blocks" => [block]
    }

  end

  # Validatorを生成する
  def build_validator(block)

    Materials::Validator.new(
      build_document(block)
    )

  end

  # 正常な表であることを確認する
  def assert_valid_table(block)

    validator = build_validator(block)

    assert validator.valid?, validator.errors.inspect
    assert_empty validator.errors

  end

  # 不正な表であることを確認する
  def assert_invalid_table(block, expected_path)

    validator = build_validator(block)

    refute validator.valid?

    assert(
      validator.errors.any? do |error|
        error[:path] == expected_path
      end,
      validator.errors.inspect
    )

  end

  # テストコードはここから追加する

    # ========================================
  # A. 基本構造・表形式
  # ========================================

  def test_valid_standard_table

    assert_valid_table(base_table)

  end

  def test_table_without_headers

    block = base_table
    block.delete("headers")

    assert_valid_table(block)

  end

  def test_all_supported_styles

    %w[standard array trace combination relational].each do |style|

      block = base_table
      block["style"] = style

      assert_valid_table(block)

    end

  end

  def test_invalid_style

    block = base_table
    block["style"] = "unknown"

    assert_invalid_table(block, "blocks[0].style")

  end

  def test_plain_format

    block = base_table
    block["format"] = "plain"

    assert_valid_table(block)

  end

  def test_markdown_format

    block = base_table
    block["format"] = "markdown"

    assert_valid_table(block)

  end

  def test_invalid_format

    block = base_table
    block["format"] = "html"

    assert_invalid_table(block, "blocks[0].format")

  end

  def test_valid_caption

    block = base_table
    block["caption"] = "表1 商品一覧"

    assert_valid_table(block)

  end

  def test_empty_caption

    block = base_table
    block["caption"] = ""

    assert_invalid_table(block, "blocks[0].caption")

  end

  def test_caption_with_newline

    block = base_table
    block["caption"] = "表1\n商品一覧"

    assert_invalid_table(block, "blocks[0].caption")

  end

    # ========================================
  # B. 行数・列数・セル数
  # ========================================

  def test_rows_are_required

    block = base_table
    block.delete("rows")

    assert_invalid_table(block, "blocks[0].rows")

  end

  def test_empty_rows

    block = base_table
    block["rows"] = []

    assert_invalid_table(block, "blocks[0].rows")

  end

  def test_row_is_not_array

    block = base_table
    block["rows"] = [
      ["商品A", 100],
      "商品B"
    ]

    assert_invalid_table(block, "blocks[0].rows[1]")

  end

  def test_inconsistent_column_count

    block = base_table
    block["rows"] = [
      ["商品A", 100],
      ["商品B"]
    ]

    assert_invalid_table(block, "blocks[0].rows[1]")

  end

  def test_inconsistent_header_count

    block = base_table
    block["headers"] = ["商品"]

    assert_invalid_table(block, "blocks[0].headers")

  end

  def test_row_count_limit

    block = base_table
    block.delete("headers")

    block["rows"] = Array.new(200) { [1] }
    assert_valid_table(block)

    block["rows"] = Array.new(201) { [1] }
    assert_invalid_table(block, "blocks[0].rows")

  end

  def test_column_count_limit

    block = base_table
    block.delete("headers")

    block["rows"] = [Array.new(30, 0)]
    assert_valid_table(block)

    block["rows"] = [Array.new(31, 0)]
    assert_invalid_table(block, "blocks[0].rows[0]")

  end

  def test_total_cell_count_limit

    block = base_table
    block.delete("headers")

    block["rows"] = Array.new(100) do
      Array.new(30, 0)
    end

    assert_valid_table(block)

    block["headers"] = Array.new(30, "項目")

    assert_invalid_table(block, "blocks[0].rows")

  end

    # ========================================
  # C. セルのデータ型
  # ========================================

  def test_supported_cell_types

    block = {
      "type" => "table",
      "rows" => [
        ["文字列", 100, 3.14, nil, ""]
      ]
    }

    assert_valid_table(block)

  end

  def test_numeric_string_with_leading_zeros

    block = base_table
    block["rows"][0][1] = "001"

    assert_valid_table(block)

  end

  def test_multiline_cell

    block = base_table
    block["rows"][0][0] = "商品A\n期間限定"

    assert_valid_table(block)

  end

  def test_cell_length_limit

    block = base_table

    block["rows"][0][0] = "a" * 2000
    assert_valid_table(block)

    block["rows"][0][0] = "a" * 2001
    assert_invalid_table(block, "blocks[0].rows[0][0]")

  end

  def test_boolean_cell

    block = base_table
    block["rows"][0][1] = true

    assert_invalid_table(block, "blocks[0].rows[0][1]")

  end

  def test_array_cell

    block = base_table
    block["rows"][0][1] = [100, 200]

    assert_invalid_table(block, "blocks[0].rows[0][1]")

  end

  def test_infinite_float_cell

    block = base_table
    block["rows"][0][1] = Float::INFINITY

    assert_invalid_table(block, "blocks[0].rows[0][1]")

  end

  def test_unsupported_hash_cell

    block = base_table
    block["rows"][0][1] = {
      "value" => 100
    }

    assert_invalid_table(block, "blocks[0].rows[0][1]")

  end

  def test_invalid_header_cell

    block = base_table
    block["headers"][0] = false

    assert_invalid_table(block, "blocks[0].headers[0]")

  end

    # ========================================
  # D. 文字揃え
  # ========================================

  def test_default_alignments

    assert_valid_table(base_table)

  end

  def test_supported_alignments

    block = {
      "type" => "table",
      "rows" => [
        ["A", "B", "C", "D"]
      ],
      "alignments" => [
        "auto", "left", "center", "right"
      ]
    }

    assert_valid_table(block)

  end

  def test_alignments_are_not_array

    block = base_table
    block["alignments"] = "center"

    assert_invalid_table(block, "blocks[0].alignments")

  end

  def test_inconsistent_alignment_count

    block = base_table
    block["alignments"] = ["left"]

    assert_invalid_table(block, "blocks[0].alignments")

  end

  def test_invalid_alignment

    block = base_table
    block["alignments"] = ["left", "middle"]

    assert_invalid_table(block, "blocks[0].alignments[1]")

  end

    # ========================================
  # E. 空欄表示
  # ========================================

  def test_blank_object

    block = base_table

    block["rows"][0][1] = {
      "blank" => "A"
    }

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_valid_table(block)

  end

  def test_inline_blank

    block = base_table
    block["rows"][0][1] = "{{blank:A}}円"

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_valid_table(block)

  end

  def test_blank_in_header

    block = base_table

    block["headers"][1] = {
      "blank" => "A"
    }

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_valid_table(block)

  end

  def test_repeated_blank_id

    block = base_table

    block["rows"][0][1] = {"blank" => "A"}
    block["rows"][1][1] = "{{blank:A}}円"

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_valid_table(block)

  end

  def test_blank_object_without_definitions

    block = base_table
    block["rows"][0][1] = {"blank" => "A"}

    assert_invalid_table(block, "blocks[0].blanks")

  end

  # 空欄定義のない空欄記号を拒否する
  def test_blank_token_without_definitions

    block = base_table
    block["rows"][0][1] = "{{blank:A}}"

    assert_invalid_table(block, "blocks[0].blanks")

  end

  def test_undefined_blank_id

    block = base_table
    block["rows"][0][1] = {"blank" => "B"}

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_invalid_table(block, "blocks[0].blanks")

  end

  def test_unused_blank_definition

    block = base_table

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_invalid_table(block, "blocks[0].blanks")

  end

  def test_duplicate_blank_definition

    block = base_table
    block["rows"][0][1] = {"blank" => "A"}

    block["blanks"] = [
      {"id" => "A", "label" => "ア"},
      {"id" => "A", "label" => "イ"}
    ]

    assert_invalid_table(
      block,
      "blocks[0].blanks[1].id"
    )

  end

  def test_invalid_blank_object_id

    block = base_table
    block["rows"][0][1] = {"blank" => "1A"}

    assert_invalid_table(
      block,
      "blocks[0].rows[0][1].blank"
    )

  end

  def test_blank_inside_markdown_decoration

    block = base_table
    block["format"] = "markdown"
    block["rows"][0][1] = "**{{blank:A}}円**"

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_invalid_table(block, "blocks[0].blanks")

  end

  def test_blank_between_markdown_decorations

    block = base_table
    block["format"] = "markdown"

    block["rows"][0][1] =
      "**合計** {{blank:A}} **円**"

    block["blanks"] = [
      {"id" => "A", "label" => "ア"}
    ]

    assert_valid_table(block)

  end

    # ========================================
  # F. 強調表示
  # ========================================

  def test_cell_highlight

    block = base_table

    block["highlights"] = [
      {
        "row" => 1,
        "column" => 1,
        "variant" => "correct"
      }
    ]

    assert_valid_table(block)

  end

  def test_row_highlight

    block = base_table

    block["highlights"] = [
      {"row" => 0, "variant" => "focus"}
    ]

    assert_valid_table(block)

  end

  def test_column_highlight

    block = base_table

    block["highlights"] = [
      {"column" => 1, "variant" => "reference"}
    ]

    assert_valid_table(block)

  end

  def test_overlapping_highlights

    block = base_table

    block["highlights"] = [
      {"row" => 1, "variant" => "focus"},
      {"column" => 1, "variant" => "reference"},
      {
        "row" => 1,
        "column" => 1,
        "variant" => "correct"
      }
    ]

    assert_valid_table(block)

  end

  def test_highlights_are_not_array

    block = base_table

    block["highlights"] = {
      "row" => 0,
      "variant" => "focus"
    }

    assert_invalid_table(block, "blocks[0].highlights")

  end

  def test_highlight_is_not_hash

    block = base_table
    block["highlights"] = ["focus"]

    assert_invalid_table(block, "blocks[0].highlights[0]")

  end

  def test_highlight_without_target

    block = base_table

    block["highlights"] = [
      {"variant" => "focus"}
    ]

    assert_invalid_table(block, "blocks[0].highlights[0]")

  end

  def test_invalid_highlight_row

    block = base_table

    [-1, 2, 1.5, "1", nil].each do |row|

      block["highlights"] = [
        {"row" => row, "variant" => "focus"}
      ]

      assert_invalid_table(
        block,
        "blocks[0].highlights[0].row"
      )

    end

  end

  def test_invalid_highlight_column

    block = base_table

    [-1, 2, 1.5, "1", nil].each do |column|

      block["highlights"] = [
        {"column" => column, "variant" => "focus"}
      ]

      assert_invalid_table(
        block,
        "blocks[0].highlights[0].column"
      )

    end

  end

  def test_invalid_highlight_variant

    block = base_table

    block["highlights"] = [
      {"row" => 0, "variant" => "yellow"}
    ]

    assert_invalid_table(
      block,
      "blocks[0].highlights[0].variant"
    )

  end

  def test_duplicate_highlight_target

    block = base_table

    block["highlights"] = [
      {"row" => 0, "variant" => "focus"},
      {"row" => 0, "variant" => "incorrect"}
    ]

    assert_invalid_table(
      block,
      "blocks[0].highlights[1]"
    )

  end

  def test_highlight_count_limit

    block = {
      "type" => "table",
      "rows" => Array.new(100) do
        Array.new(3, 0)
      end
    }

    block["highlights"] = []

    100.times do |row|

      3.times do |column|

        block["highlights"] << {
          "row" => row,
          "column" => column,
          "variant" => "focus"
        }

      end

    end

    assert_valid_table(block)

    block["highlights"] << {
      "row" => 0,
      "variant" => "reference"
    }

    assert_invalid_table(
      block,
      "blocks[0].highlights"
    )

  end

    # ========================================
  # G. 複合教材・再検証
  # ========================================

  def test_table_with_multiple_features

    block = {
      "type" => "table",
      "style" => "trace",
      "caption" => "表1 トレース表",
      "format" => "markdown",
      "headers" => ["i", "Data[i]", "**Sum**"],
      "rows" => [
        [0, 10, 10],
        [1, 20, {"blank" => "A"}],
        [2, 30, 60]
      ],
      "alignments" => [
        "center", "center", "center"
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
          "row" => 1,
          "variant" => "focus"
        }
      ]
    }

    assert_valid_table(block)

  end

  def test_document_with_text_code_and_table

    document = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "text",
          "content" => "次のプログラムを実行する。"
        },
        {
          "type" => "code",
          "language" => "pseudocode",
          "lines" => [
            "Data = [10, 20, 30]",
            "Sum = 0",
            "i を 0 から 2 まで 1 ずつ増やしながら繰り返す:",
            "    Sum = Sum + Data[i]"
          ]
        },
        {
          "type" => "table",
          "style" => "trace",
          "headers" => ["i", "Data[i]", "Sum"],
          "rows" => [
            [0, 10, 10],
            [1, 20, {"blank" => "A"}],
            [2, 30, 60]
          ],
          "blanks" => [
            {"id" => "A", "label" => "ア"}
          ]
        }
      ]
    }

    validator = Materials::Validator.new(document)

    assert validator.valid?, validator.errors.inspect
    assert_empty validator.errors

  end

  def test_invalid_structure_skips_blank_validation

    block = base_table

    block["rows"] = "invalid"
    block["blanks"] = "invalid"

    validator = build_validator(block)

    refute validator.valid?

    assert_equal(
      ["blocks[0].rows"],
      validator.errors.map do |error|
        error[:path]
      end
    )

  end

  def test_revalidation_clears_previous_errors

    block = base_table
    block["style"] = "unknown"

    validator = build_validator(block)

    refute validator.valid?
    refute_empty validator.errors

    block["style"] = "standard"

    assert validator.valid?, validator.errors.inspect
    assert_empty validator.errors

  end
end