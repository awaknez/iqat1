require "minitest/autorun"
require_relative "../../../app/services/materials/validator"

class MaterialsCodeValidatorTest < Minitest::Test
  def valid_code_block
    {
      "type" => "code",
      "language" => "pseudocode",
      "caption" => "プログラム1",
      "line_numbers" => true,
      "start_line" => 1,
      "indent_style" => "scope",
      "indent_size" => 4,
      "lines" => [
        "Count = 0",
        "i を 0 から 4 まで 1 ずつ増やしながら繰り返す:",
        "    もし i >= 2 ならば:",
        "        Count = Count + 1",
        "表示する(Count)"
      ]
    }
  end

  def build_validator(block)
    Materials::Validator.new(
      {
        "version" => 1,
        "blocks" => [block]
      }
    )
  end

  def assert_invalid(block, path)
    validator = build_validator(block)

    refute validator.valid?

    assert_includes(
      validator.errors.map { |error| error[:path] },
      path
    )
  end

  def test_valid_code
    validator = build_validator(valid_code_block)
    assert validator.valid?
  end

  def test_minimum_code_block
    block = {
      "type" => "code",
      "lines" => ["Count = 0"]
    }

    assert build_validator(block).valid?
  end

  def test_blank_lines_are_allowed
    block = valid_code_block
    block["lines"].insert(1, "")

    assert build_validator(block).valid?
  end

  def test_line_numbers_can_be_disabled
    block = valid_code_block
    block["line_numbers"] = false

    assert build_validator(block).valid?
  end

  def test_custom_start_line
    block = valid_code_block
    block["start_line"] = 10

    assert build_validator(block).valid?
  end

  def test_missing_lines
    block = valid_code_block
    block.delete("lines")

    assert_invalid(block, "blocks[0].lines")
  end

  def test_empty_lines
    block = valid_code_block
    block["lines"] = []

    assert_invalid(block, "blocks[0].lines")
  end

  def test_only_blank_lines
    block = valid_code_block
    block["lines"] = ["", "    ", ""]

    assert_invalid(block, "blocks[0].lines")
  end

  def test_non_string_line
    block = valid_code_block
    block["lines"] = [123]

    assert_invalid(block, "blocks[0].lines[0]")
  end

  def test_multiline_string
    block = valid_code_block
    block["lines"] = ["Count = 0\nSum = 0"]

    assert_invalid(block, "blocks[0].lines[0]")
  end

  def test_unsupported_language
    block = valid_code_block
    block["language"] = "unknown"

    assert_invalid(block, "blocks[0].language")
  end

  def test_invalid_indent_style
    block = valid_code_block
    block["indent_style"] = "unknown"

    assert_invalid(block, "blocks[0].indent_style")
  end

  def test_invalid_indent_size
    block = valid_code_block
    block["indent_size"] = 0

    assert_invalid(block, "blocks[0].indent_size")
  end

  def test_invalid_line_numbers
    block = valid_code_block
    block["line_numbers"] = "true"

    assert_invalid(block, "blocks[0].line_numbers")
  end

  def test_invalid_start_line
    block = valid_code_block
    block["start_line"] = -1

    assert_invalid(block, "blocks[0].start_line")
  end

  def test_invalid_caption
    block = valid_code_block
    block["caption"] = 123

    assert_invalid(block, "blocks[0].caption")
  end

  def test_invalid_indentation
    block = valid_code_block
    block["lines"] = [
      "もし i > 0 ならば:",
      "   Count = Count + 1"
    ]

    assert_invalid(block, "blocks[0].lines[1]")
  end

  def test_tab_is_not_allowed
    block = valid_code_block
    block["lines"] = [
      "もし i > 0 ならば:",
      "\tCount = Count + 1"
    ]

    assert_invalid(block, "blocks[0].lines[1]")
  end

  def test_too_many_lines
    block = valid_code_block
    block["lines"] = Array.new(501, "Count = 0")

    assert_invalid(block, "blocks[0].lines")
  end

  def test_line_is_too_long
    block = valid_code_block
    block["lines"] = ["a" * 2001]

    assert_invalid(block, "blocks[0].lines[0]")
  end

  def test_indent_depth_is_too_large
    block = valid_code_block
    block["lines"] = [
      "Count = 0",
      (" " * 84) + "Count = Count + 1"
    ]

    assert_invalid(block, "blocks[0].lines[1]")
  end

  def test_none_style_allows_other_indentation
    block = valid_code_block
    block["indent_style"] = "none"
    block["lines"] = [
      "Count = 0",
      "   Count = Count + 1"
    ]

    assert build_validator(block).valid?
  end

  def test_html_can_be_stored_as_code
    block = {
      "type" => "code",
      "language" => "html",
      "lines" => [
        "<script>alert('test')</script>"
      ]
    }

    assert build_validator(block).valid?
  end
end