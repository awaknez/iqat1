require "minitest/autorun"
require_relative "../../../app/services/materials/validator"

class MaterialsHeadingValidatorTest < Minitest::Test

  def build_validator(block)

    Materials::Validator.new(
      {
        "version" => 1,
        "blocks" => [block]
      }
    )

  end

  # 正常な大見出し
  def test_valid_level_one

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 1,
        "content" => "情報のデジタル化"
      }
    )

    assert validator.valid?
    assert_empty validator.errors

  end

  # 正常な中見出し
  def test_valid_level_two

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 2,
        "content" => "情報量の基本"
      }
    )

    assert validator.valid?

  end

  # 正常な小見出し
  def test_valid_level_three

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 3,
        "content" => "ビットとバイト"
      }
    )

    assert validator.valid?

  end

  # 不正な見出しレベル
  def test_invalid_level

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 4,
        "content" => "見出し"
      }
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].level",
      validator.errors.first[:path]
    )

  end

  # 見出しレベルが指定されていない
  def test_missing_level

    validator = build_validator(
      {
        "type" => "heading",
        "content" => "見出し"
      }
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].level",
      validator.errors.first[:path]
    )

  end

  # 見出しレベルが文字列
  def test_string_level

    validator = build_validator(
      {
        "type" => "heading",
        "level" => "1",
        "content" => "見出し"
      }
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].level",
      validator.errors.first[:path]
    )

  end

  # 見出しの内容が指定されていない
  def test_missing_content

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 1
      }
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].content",
      validator.errors.first[:path]
    )

  end

  # Markdown形式の見出し
  def test_markdown_heading

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 1,
        "format" => "markdown",
        "content" => "**情報量**の基本"
      }
    )

    assert validator.valid?

  end

  # 未対応の文章形式
  def test_invalid_format

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 1,
        "format" => "html",
        "content" => "見出し"
      }
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].format",
      validator.errors.first[:path]
    )

  end

  # 見出しに改行が含まれる
  def test_multiline_heading

    validator = build_validator(
      {
        "type" => "heading",
        "level" => 1,
        "content" => "情報量\nの基本"
      }
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].content",
      validator.errors.first[:path]
    )

  end

end