require "minitest/autorun"

require_relative "../../../app/services/materials/validator"

class SectionIntegrationTest < Minitest::Test

  def text_block
    {
      "type" => "text",
      "content" => "解説文です。"
    }
  end

  def code_block
    {
      "type" => "code",
      "language" => "pseudocode",
      "lines" => [
        "Sum = 0",
        "Sum = Sum + 10"
      ]
    }
  end

  def table_block
    {
      "type" => "table",
      "style" => "trace",
      "headers" => ["i", "Sum"],
      "rows" => [
        [0, 10],
        [1, 30]
      ]
    }
  end

  def section_block(*children)
    {
      "type" => "section",
      "title" => "解説SECTION",
      "collapsible" => true,
      "blocks" => children
    }
  end

  def validator_for(*blocks)
    Materials::Validator.new(
      {
        "version" => 1,
        "blocks" => blocks
      }
    )
  end

  # 通常のSECTION
  def test_valid_section
    validator = validator_for(
      section_block(text_block)
    )

    assert validator.valid?
  end

  # 異なる種類の教材を内包できる
  def test_section_with_multiple_block_types
    validator = validator_for(
      section_block(
        text_block,
        code_block,
        table_block
      )
    )

    assert validator.valid?
  end

  # 複数のSECTIONを配置できる
  def test_multiple_sections
    validator = validator_for(
      section_block(text_block),
      section_block(code_block),
      section_block(table_block)
    )

    assert validator.valid?
  end

  # 通常ブロックとSECTIONの混在
  def test_mixed_top_level_blocks
    validator = validator_for(
      text_block,
      section_block(code_block),
      table_block
    )

    assert validator.valid?
  end

  # SECTIONの入れ子
  def test_nested_section
    validator = validator_for(
      section_block(
        section_block(text_block)
      )
    )

    assert validator.valid?
  end

  # 最大3階層
  def test_maximum_section_depth
    validator = validator_for(
      section_block(
        section_block(
          section_block(text_block)
        )
      )
    )

    assert validator.valid?
  end

  # 4階層は許可しない
  def test_excessive_section_depth
    validator = validator_for(
      section_block(
        section_block(
          section_block(
            section_block(text_block)
          )
        )
      )
    )

    refute validator.valid?
  end

  # SECTIONのタイトル不備
  def test_invalid_section_title
    block = section_block(text_block)
    block["title"] = ""

    validator = validator_for(block)

    refute validator.valid?

    assert_equal(
      "blocks[0].title",
      validator.errors.first[:path]
    )
  end

  # 内部の文章も検証する
  def test_invalid_child_text
    child = text_block
    child["content"] = ""

    validator = validator_for(
      section_block(child)
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].blocks[0].content",
      validator.errors.first[:path]
    )
  end

  # 内部のコードも検証する
  def test_invalid_child_code
    child = code_block
    child["lines"] = []

    validator = validator_for(
      section_block(child)
    )

    refute validator.valid?
  end

  # 内部の表も検証する
  def test_invalid_child_table
    child = table_block
    child["rows"] = []

    validator = validator_for(
      section_block(child)
    )

    refute validator.valid?
  end

  # 未対応ブロックを拒否する
  def test_unsupported_child_type
    validator = validator_for(
      section_block(
        {
          "type" => "unknown"
        }
      )
    )

    refute validator.valid?
  end

  # Hash以外の子ブロックを拒否する
  def test_invalid_child_structure
    validator = validator_for(
      section_block("解説文")
    )

    refute validator.valid?
  end

  # 入れ子になったエラー位置
  def test_nested_error_path
    child = text_block
    child["content"] = ""

    validator = validator_for(
      section_block(
        section_block(child)
      )
    )

    refute validator.valid?

    assert_equal(
      "blocks[0].blocks[0].blocks[0].content",
      validator.errors.first[:path]
    )
  end

  # SECTION内部でも空欄を利用できる
  def test_child_with_blank
    child = {
      "type" => "text",
      "content" => "答えは{{blank:A}}です。",
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア",
          "size" => "medium"
        }
      ]
    }

    validator = validator_for(
      section_block(child)
    )

    assert validator.valid?
  end

  # 未定義の空欄を拒否する
  def test_child_with_undefined_blank
    child = {
      "type" => "text",
      "content" => "答えは{{blank:A}}です。"
    }

    validator = validator_for(
      section_block(child)
    )

    refute validator.valid?
  end

  # 教材全体のブロック数の上限
  def test_maximum_total_blocks
    blocks = Array.new(1000) {
      text_block
    }

    validator = validator_for(*blocks)

    assert validator.valid?
  end

  # 上限を超える教材を拒否する
  def test_excessive_total_blocks
    blocks = Array.new(1001) {
      text_block
    }

    validator = validator_for(*blocks)

    refute validator.valid?
  end

  # 子ブロックも合計数に含める
  def test_nested_blocks_count_toward_limit
    blocks = Array.new(10) {
      section_block(
        *Array.new(100) { text_block }
      )
    }

    validator = validator_for(*blocks)

    refute validator.valid?
  end

  # 再検証時にブロック数を初期化する
  def test_block_count_is_reset
    blocks = Array.new(1000) {
      text_block
    }

    validator = validator_for(*blocks)

    assert validator.valid?
    assert validator.valid?
  end

end