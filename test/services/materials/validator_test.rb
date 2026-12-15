
require "minitest/autorun"
require_relative "../../../app/services/materials/validator"

class MaterialsValidatorTest < Minitest::Test

  # 正常な教材データ
  def test_valid_document

    data = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "text",
          "format" => "markdown",
          "content" => "情報セキュリティの**3要素**"
        }
      ]
    }

    validator = Materials::Validator.new(data)

    assert validator.valid?
    assert_empty validator.errors

  end

  # 未対応のバージョン
  def test_invalid_version

    data = {
      "version" => 2,
      "blocks" => [
        {
          "type" => "text",
          "content" => "問題文"
        }
      ]
    }

    validator = Materials::Validator.new(data)

    refute validator.valid?
    assert_equal "version", validator.errors.first[:path]

  end

  # contentが存在しない
  def test_missing_content

    data = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "text"
        }
      ]
    }

    validator = Materials::Validator.new(data)

    refute validator.valid?

    assert_equal(
      "blocks[0].content",
      validator.errors.first[:path]
    )

  end

  # 未対応の教材ブロック
  def test_unknown_block_type

    data = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "unknown",
          "content" => "問題文"
        }
      ]
    }

    validator = Materials::Validator.new(data)

    refute validator.valid?

    assert_equal(
      "blocks[0].type",
      validator.errors.first[:path]
    )

  end

  # 未対応の文章形式
  def test_invalid_format

    data = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "text",
          "format" => "html",
          "content" => "問題文"
        }
      ]
    }

    validator = Materials::Validator.new(data)

    refute validator.valid?

    assert_equal(
      "blocks[0].format",
      validator.errors.first[:path]
    )

  end

  # 教材ブロックが空
  def test_empty_blocks

    data = {
      "version" => 1,
      "blocks" => []
    }

    validator = Materials::Validator.new(data)

    refute validator.valid?
    assert_equal "blocks", validator.errors.first[:path]

  end

end
