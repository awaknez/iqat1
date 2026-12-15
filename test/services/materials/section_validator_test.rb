require "minitest/autorun"

require_relative "../../../app/services/materials/section_validator"

class SectionValidatorTest < Minitest::Test

  def valid_block
    {
      "type" => "section",
      "title" => "正解・重要ポイント",
      "collapsible" => false,
      "blocks" => [
        {
          "type" => "text",
          "content" => "解説文です。"
        }
      ]
    }
  end

  def validator_for(block)
    Materials::SectionValidator.new(
      block,
      "blocks[0]"
    )
  end

  def test_valid_section
    assert validator_for(valid_block).valid?
  end

  def test_valid_collapsible_section
    block = valid_block.merge(
      "collapsible" => true
    )

    assert validator_for(block).valid?
  end

  def test_valid_initially_open_section
    block = valid_block.merge(
      "collapsible" => true,
      "initially_open" => true
    )

    assert validator_for(block).valid?
  end

  def test_default_display_options
    block = valid_block
    block.delete("collapsible")

    assert validator_for(block).valid?
  end

  def test_missing_title
    block = valid_block
    block.delete("title")

    refute validator_for(block).valid?
  end

  def test_empty_title
    block = valid_block.merge(
      "title" => " "
    )

    refute validator_for(block).valid?
  end

  def test_non_string_title
    block = valid_block.merge(
      "title" => 123
    )

    refute validator_for(block).valid?
  end

  def test_title_with_newline
    block = valid_block.merge(
      "title" => "SECTION\n1"
    )

    refute validator_for(block).valid?
  end

  def test_title_with_tab
    block = valid_block.merge(
      "title" => "SECTION\t1"
    )

    refute validator_for(block).valid?
  end

  def test_title_too_long
    block = valid_block.merge(
      "title" => "あ" * 201
    )

    refute validator_for(block).valid?
  end

  def test_invalid_collapsible
    block = valid_block.merge(
      "collapsible" => "true"
    )

    refute validator_for(block).valid?
  end

  def test_invalid_initially_open
    block = valid_block.merge(
      "collapsible" => true,
      "initially_open" => 1
    )

    refute validator_for(block).valid?
  end

  def test_initially_open_without_collapsible
    block = valid_block.merge(
      "initially_open" => true
    )

    refute validator_for(block).valid?
  end

  def test_missing_blocks
    block = valid_block
    block.delete("blocks")

    refute validator_for(block).valid?
  end

  def test_empty_blocks
    block = valid_block.merge(
      "blocks" => []
    )

    refute validator_for(block).valid?
  end

  def test_invalid_blocks_type
    block = valid_block.merge(
      "blocks" => "解説"
    )

    refute validator_for(block).valid?
  end

  def test_too_many_blocks
    block = valid_block.merge(
      "blocks" => Array.new(101) {
        {
          "type" => "text",
          "content" => "解説"
        }
      }
    )

    refute validator_for(block).valid?
  end

  def test_unknown_key
    block = valid_block.merge(
      "unknown" => true
    )

    refute validator_for(block).valid?
  end

  def test_error_path
    block = valid_block.merge(
      "title" => ""
    )

    validator = validator_for(block)

    refute validator.valid?

    assert_equal(
      "blocks[0].title",
      validator.errors.first[:path]
    )
  end

  def test_errors_are_reset
    block = valid_block.merge(
      "title" => ""
    )

    validator = validator_for(block)

    refute validator.valid?

    block["title"] = "修正後のタイトル"

    assert validator.valid?
    assert_empty validator.errors
  end

end