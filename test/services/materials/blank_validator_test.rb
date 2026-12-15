require "minitest/autorun"

require_relative "../../../app/services/materials/validator"

class MaterialsBlankValidatorTest < Minitest::Test

  def build_block
    {
      "type" => "code",
      "language" => "pseudocode",
      "lines" => [
        "Count = {{blank:A}}"
      ],
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア",
          "size" => "medium"
        }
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

  def assert_invalid(block)
    validator = build_validator(block)

    refute validator.valid?
    refute_empty validator.errors
  end

  # 01 正常な空欄
  def test_valid_blank
    assert build_validator(build_block).valid?
  end

  # 02 サイズの省略
  def test_default_size
    block = build_block
    block["blanks"][0].delete("size")

    assert build_validator(block).valid?
  end

  # 03 smallサイズ
  def test_small_size
    block = build_block
    block["blanks"][0]["size"] = "small"

    assert build_validator(block).valid?
  end

  # 04 largeサイズ
  def test_large_size
    block = build_block
    block["blanks"][0]["size"] = "large"

    assert build_validator(block).valid?
  end

  # 05 複数の空欄
  def test_multiple_blanks
    block = build_block

    block["lines"] << "Sum = {{blank:B}}"

    block["blanks"] << {
      "id" => "B",
      "label" => "イ"
    }

    assert build_validator(block).valid?
  end

  # 06 同じ空欄の複数回使用
  def test_repeated_blank
    block = build_block

    block["lines"] << "Sum = {{blank:A}}"

    assert build_validator(block).valid?
  end

  # 07 IDの重複定義
  def test_duplicate_blank_id
    block = build_block

    block["blanks"] << {
      "id" => "A",
      "label" => "イ"
    }

    assert_invalid(block)
  end

  # 08 未定義の空欄
  def test_undefined_blank
    block = build_block
    block["lines"] << "Sum = {{blank:B}}"

    assert_invalid(block)
  end

  # 09 未使用の空欄
  def test_unused_blank
    block = build_block

    block["blanks"] << {
      "id" => "B",
      "label" => "イ"
    }

    assert_invalid(block)
  end

  # 10 不正なID
  def test_invalid_blank_id
    block = build_block
    block["blanks"][0]["id"] = "1A"

    assert_invalid(block)
  end

  # 11 英数字のID
  def test_alphanumeric_blank_id
    block = build_block

    block["blanks"][0]["id"] = "A1"
    block["lines"] = ["Count = {{blank:A1}}"]

    assert build_validator(block).valid?
  end

  # 12 IDの省略
  def test_missing_blank_id
    block = build_block
    block["blanks"][0].delete("id")

    assert_invalid(block)
  end

  # 13 空のラベル
  def test_empty_label
    block = build_block
    block["blanks"][0]["label"] = ""

    assert_invalid(block)
  end

  # 14 ラベルの省略
  def test_missing_label
    block = build_block
    block["blanks"][0].delete("label")

    assert_invalid(block)
  end

  # 15 不正なサイズ
  def test_invalid_size
    block = build_block
    block["blanks"][0]["size"] = "huge"

    assert_invalid(block)
  end

  # 16 配列ではない空欄定義
  def test_invalid_blanks_type
    block = build_block
    block["blanks"] = "A"

    assert_invalid(block)
  end

  # 17 Hashではない空欄
  def test_invalid_blank_type
    block = build_block
    block["blanks"] = ["A"]

    assert_invalid(block)
  end

  # 18 不正な空欄記号
  def test_invalid_blank_token
    block = build_block
    block["lines"] = ["Count = {{blank:1A}}"]

    assert_invalid(block)
  end

  # 19 閉じ括弧の不足
  def test_incomplete_blank_token
    block = build_block
    block["lines"] = ["Count = {{blank:A}"]

    assert_invalid(block)
  end

  # 20 正解データの格納を禁止
  def test_answer_in_blank_definition
    block = build_block
    block["blanks"][0]["answer"] = "0"

    assert_invalid(block)
  end

  # 21 既存コードとの互換性
  def test_code_without_blanks
    block = build_block

    block.delete("blanks")
    block["lines"] = ["Count = 0"]

    assert build_validator(block).valid?
  end

  # 22 文章ブロック内の空欄
  def test_text_blank
    block = {
      "type" => "text",
      "format" => "plain",
      "content" => "答えは {{blank:A}} である。",
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア"
        }
      ]
    }

    assert build_validator(block).valid?
  end

  # 23 見出しでの空欄使用を禁止
  def test_blank_in_heading
    block = {
      "type" => "heading",
      "level" => 1,
      "content" => "{{blank:A}}",
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア"
        }
      ]
    }

    assert_invalid(block)
  end

  # 24 空欄定義のない空欄記号を拒否する
  def test_blank_token_without_definitions
    block = build_block
    block.delete("blanks")

    validator = build_validator(block)

    refute validator.valid?

    assert validator.errors.any? { |error|
      error[:path] == "blocks[0].blanks"
    }
  end

  # 25 ラベルの文字数上限
  def test_label_length_limit
    block = build_block
    block["blanks"][0]["label"] = "A" * 21

    assert_invalid(block)
  end

  # 26 IDの文字数上限
  def test_id_length_limit
    block = build_block
    block["blanks"][0]["id"] = "A" * 33

    assert_invalid(block)
  end

  # 27 空欄定義数の上限
  def test_blank_count_limit
    block = build_block

    block["blanks"] = Array.new(101) do |index|
      {
        "id" => "A#{index}",
        "label" => "ア"
      }
    end

    assert_invalid(block)
  end

  # 28 空欄ラベルに改行を含めない
  def test_label_with_newline
    block = build_block
    block["blanks"][0]["label"] = "ア\nイ"

    assert_invalid(block)
  end

    # Markdown文章用のテストデータ
  def build_markdown_blank_block(content)

    {
      "type" => "text",
      "format" => "markdown",
      "content" => content,
      "blanks" => [
        {
          "id" => "A",
          "label" => "ア"
        }
      ]
    }

  end

  # 29 太字と空欄の併用
  def test_blank_after_bold

    block = build_markdown_blank_block(
      "**公開鍵**と{{blank:A}}を使用する。"
    )

    assert build_validator(block).valid?

  end

  # 30 太字の内側に空欄
  def test_blank_inside_bold

    block = build_markdown_blank_block(
      "**公開鍵と{{blank:A}}を使用する。**"
    )

    assert_invalid(block)

  end

  # 31 斜体の内側に空欄
  def test_blank_inside_italic

    block = build_markdown_blank_block(
      "*公開鍵と{{blank:A}}を使用する。*"
    )

    assert_invalid(block)

  end

  # 32 インラインコードの内側に空欄
  def test_blank_inside_inline_code

    block = build_markdown_blank_block(
      "`Count = {{blank:A}}`"
    )

    assert_invalid(block)

  end

  # 33 下線の内側に空欄
  def test_blank_inside_underline

    block = build_markdown_blank_block(
      "{{underline:公開鍵と{{blank:A}}}}"
    )

    assert_invalid(block)

  end

  # 34 上付き文字の内側に空欄
  def test_blank_inside_superscript

    block = build_markdown_blank_block(
      "2{{sup:{{blank:A}}}}"
    )

    assert_invalid(block)

  end

  # 35 下付き文字の内側に空欄
  def test_blank_inside_subscript

    block = build_markdown_blank_block(
      "1010{{sub:{{blank:A}}}}"
    )

    assert_invalid(block)

  end

  # 36 上付き文字と空欄の併用
  def test_blank_after_superscript

    block = build_markdown_blank_block(
      "2{{sup:8}} = {{blank:A}}"
    )

    assert build_validator(block).valid?

  end

  # 37 plain形式では装飾として扱わない
  def test_plain_text_with_asterisks

    block = build_markdown_blank_block(
      "**{{blank:A}}**"
    )

    block["format"] = "plain"

    assert build_validator(block).valid?

  end

  # 38 プログラムの乗算演算子を許可
  def test_code_blank_with_multiplication

    block = build_block

    block["lines"] = [
      "Result = 2 * {{blank:A}} * 3"
    ]

    assert build_validator(block).valid?

  end
end