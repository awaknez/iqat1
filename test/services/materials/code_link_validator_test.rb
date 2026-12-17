require "minitest/autorun"
require_relative "../../../app/services/materials/validator"

class CodeLinkValidatorTest < Minitest::Test

  def setup
    @block = {
      "type" => "code_link",
      "title" => "処理とコードの対応",
      "code" => {
        "type" => "code",
        "language" => "pseudocode",
        "lines" => [
          "Data = [10, 20, 30, 40]",
          "Sum = 0",
          "i を 0 から 3 まで 1 ずつ増やしながら繰り返す:",
          "    Sum = Sum + Data[i]",
          "表示する(Sum)"
        ]
      },
      "items" => [
        {
          "id" => "initialize",
          "label" => "合計を記録する変数を用意する",
          "targets" => [
            { "line" => 2 }
          ],
          "explanation" => "Sumを0で初期化する。"
        },
        {
          "id" => "calculate",
          "label" => "取り出した値を合計に加える",
          "targets" => [
            {
              "line" => 4,
              "text" => "Sum + Data[i]"
            }
          ],
          "explanation" => "配列の要素を加える。"
        }
      ],
      "initial_item" => "initialize"
    }
  end

  def test_valid_document
    assert_valid
  end

  def test_without_title
    @block.delete("title")
    assert_valid
  end

  def test_without_initial_item
    @block.delete("initial_item")
    assert_valid
  end

  def test_multiple_continuous_lines
    set_targets([
      { "line" => 2 },
      { "line" => 3 },
      { "line" => 4 }
    ])

    assert_valid
  end

  def test_multiple_discontinuous_lines
    set_targets([
      { "line" => 2 },
      { "line" => 5 }
    ])

    assert_valid
  end

  def test_partial_highlight
    set_targets([
      {
        "line" => 4,
        "text" => "Data[i]"
      }
    ])

    assert_valid
  end

  def test_first_occurrence
    set_targets([
      {
        "line" => 4,
        "text" => "Sum",
        "occurrence" => 1
      }
    ])

    assert_valid
  end

  def test_second_occurrence
    set_targets([
      {
        "line" => 4,
        "text" => "Sum",
        "occurrence" => 2
      }
    ])

    assert_valid
  end

  def test_multiple_occurrences_without_occurrence
    set_targets([
      {
        "line" => 4,
        "text" => "Sum"
      }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[0].occurrence"
    )
  end

  def test_invalid_occurrence
    set_targets([
      {
        "line" => 4,
        "text" => "Sum",
        "occurrence" => 3
      }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[0].occurrence"
    )
  end

  def test_occurrence_without_text
    set_targets([
      {
        "line" => 4,
        "occurrence" => 1
      }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[0].occurrence"
    )
  end

  def test_nonexistent_line
    set_targets([
      { "line" => 99 }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[0].line"
    )
  end

  def test_nonexistent_text
    set_targets([
      {
        "line" => 4,
        "text" => "Total"
      }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[0].text"
    )
  end

  def test_start_line
    @block["code"]["start_line"] = 11

    @block["items"][0]["targets"][0]["line"] = 12
    @block["items"][1]["targets"][0]["line"] = 14

    assert_valid
  end

  def test_invalid_start_line_target
    @block["code"]["start_line"] = 11

    assert_invalid(
      "blocks[0].items[0].targets[0].line"
    )
  end

  def test_duplicate_item_id
    @block["items"][1]["id"] = "initialize"

    assert_invalid(
      "blocks[0].items[1].id"
    )
  end

  def test_invalid_item_id
    @block["items"][0]["id"] = "1initialize"

    assert_invalid(
      "blocks[0].items[0].id"
    )
  end

  def test_unknown_initial_item
    @block["initial_item"] = "unknown"

    assert_invalid(
      "blocks[0].initial_item"
    )
  end

  def test_empty_items
    @block["items"] = []

    assert_invalid(
      "blocks[0].items"
    )
  end

  def test_empty_targets
    set_targets([])

    assert_invalid(
      "blocks[0].items[0].targets"
    )
  end

  def test_empty_label
    @block["items"][0]["label"] = ""

    assert_invalid(
      "blocks[0].items[0].label"
    )
  end

  def test_empty_explanation
    @block["items"][0]["explanation"] = ""

    assert_invalid(
      "blocks[0].items[0].explanation"
    )
  end

  def test_duplicate_line_targets
    set_targets([
      { "line" => 2 },
      { "line" => 2 }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[1]"
    )
  end

  def test_overlapping_partial_targets
    set_targets([
      {
        "line" => 4,
        "text" => "Sum + Data[i]"
      },
      {
        "line" => 4,
        "text" => "Data[i]"
      }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[1]"
    )
  end

  def test_separate_partial_targets
    set_targets([
      {
        "line" => 4,
        "text" => "Sum",
        "occurrence" => 1
      },
      {
        "line" => 4,
        "text" => "Data[i]"
      }
    ])

    assert_valid
  end

  def test_overlap_between_different_items
    @block["items"][0]["targets"] = [
      { "line" => 4 }
    ]

    assert_valid
  end

  def test_unknown_target_key
    set_targets([
      {
        "line" => 4,
        "javascript" => "alert(1)"
      }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[0].javascript"
    )
  end

  def test_invalid_nested_code
    @block["code"]["language"] = "unknown"

    assert_invalid(
      "blocks[0].code.language"
    )
  end

  def test_undefined_blank
    @block["code"]["lines"][3] = "    {{blank:A}}"

    assert_invalid(
      "blocks[0].code.blanks"
    )
  end

  def test_whole_line_with_blank
    prepare_blank_code

    assert_valid
  end

  def test_partial_highlight_of_blank
    prepare_blank_code

    set_targets([
      {
        "line" => 4,
        "text" => "{{blank:A}}"
      }
    ])

    assert_invalid(
      "blocks[0].items[0].targets[0].text"
    )
  end

  def test_blank_line_target
    @block["code"]["lines"][1] = ""

    assert_invalid(
      "blocks[0].items[0].targets[0].line"
    )
  end

  def test_inside_section
    document = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "section",
          "title" => "原則②",
          "blocks" => [@block]
        }
      ]
    }

    validator = Materials::Validator.new(document)

    assert validator.valid?, validator.errors.inspect
  end

  def test_repeated_validation
    validator = build_validator

    assert validator.valid?

    @block["initial_item"] = "unknown"

    refute validator.valid?

    @block["initial_item"] = "initialize"

    assert validator.valid?
    assert_empty validator.errors
  end

  private

  def prepare_blank_code
    @block["code"]["lines"][3] = "    {{blank:A}}"

    @block["code"]["blanks"] = [
      {
        "id" => "A",
        "label" => "ア",
        "size" => "large"
      }
    ]

    @block["items"][1]["targets"] = [
      { "line" => 4 }
    ]
  end

  def set_targets(targets)
    @block["items"][0]["targets"] = targets
  end

  def build_validator
    Materials::Validator.new(
      {
        "version" => 1,
        "blocks" => [@block]
      }
    )
  end

  def assert_valid
    validator = build_validator

    assert validator.valid?, validator.errors.inspect
  end

  def assert_invalid(expected_path)
    validator = build_validator

    refute validator.valid?

    assert(
      validator.errors.any? do |error|
        error[:path] == expected_path
      end,
      validator.errors.inspect
    )
  end

end