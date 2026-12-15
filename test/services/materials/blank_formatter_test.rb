require "minitest/autorun"

require_relative "../../../app/services/materials/blank_formatter"

class MaterialsBlankFormatterTest < Minitest::Test

  def build_formatter

    Materials::BlankFormatter.new(
      [
        {
          "id" => "A",
          "label" => "ア",
          "size" => "large"
        },
        {
          "id" => "B",
          "label" => "イ"
        }
      ]
    )

  end

  # 01 空欄の定義を取得
  def test_find_blank

    blank = build_formatter.find("A")

    assert_equal "A", blank[:id]
    assert_equal "ア", blank[:label]
    assert_equal "large", blank[:size]

  end

  # 02 サイズの初期値
  def test_default_size

    blank = build_formatter.find("B")

    assert_equal "medium", blank[:size]

  end

  # 03 未定義の空欄
  def test_unknown_blank

    assert_nil build_formatter.find("C")

  end

  # 04 空欄を含まない文字列
  def test_plain_text

    tokens = build_formatter.tokenize("Count = 0")

    assert_equal(
      [
        {
          type: "text",
          content: "Count = 0"
        }
      ],
      tokens
    )

  end

  # 05 文字列の途中に空欄
  def test_blank_in_middle

    tokens = build_formatter.tokenize(
      "もし {{blank:A}} ならば:"
    )

    assert_equal 3, tokens.length

    assert_equal "text", tokens[0][:type]
    assert_equal "もし ", tokens[0][:content]

    assert_equal "blank", tokens[1][:type]
    assert_equal "A", tokens[1][:blank][:id]

    assert_equal "text", tokens[2][:type]
    assert_equal " ならば:", tokens[2][:content]

  end

  # 06 先頭に空欄
  def test_blank_at_start

    tokens = build_formatter.tokenize(
      "{{blank:A}} = 0"
    )

    assert_equal 2, tokens.length
    assert_equal "blank", tokens[0][:type]
    assert_equal " = 0", tokens[1][:content]

  end

  # 07 末尾に空欄
  def test_blank_at_end

    tokens = build_formatter.tokenize(
      "Count = {{blank:A}}"
    )

    assert_equal 2, tokens.length
    assert_equal "Count = ", tokens[0][:content]
    assert_equal "blank", tokens[1][:type]

  end

  # 08 空欄のみ
  def test_blank_only

    tokens = build_formatter.tokenize(
      "{{blank:A}}"
    )

    assert_equal 1, tokens.length
    assert_equal "blank", tokens[0][:type]

  end

  # 09 複数の空欄
  def test_multiple_blanks

    tokens = build_formatter.tokenize(
      "{{blank:A}} + {{blank:B}}"
    )

    assert_equal 3, tokens.length
    assert_equal "A", tokens[0][:blank][:id]
    assert_equal " + ", tokens[1][:content]
    assert_equal "B", tokens[2][:blank][:id]

  end

  # 10 同じ空欄の繰り返し
  def test_repeated_blank

    tokens = build_formatter.tokenize(
      "{{blank:A}} + {{blank:A}}"
    )

    assert_equal "A", tokens[0][:blank][:id]
    assert_equal "A", tokens[2][:blank][:id]

  end

  # 11 空欄が連続する場合
  def test_adjacent_blanks

    tokens = build_formatter.tokenize(
      "{{blank:A}}{{blank:B}}"
    )

    assert_equal 2, tokens.length
    assert_equal "A", tokens[0][:blank][:id]
    assert_equal "B", tokens[1][:blank][:id]

  end

  # 12 空文字列
  def test_empty_text

    assert_empty build_formatter.tokenize("")

  end

  # 13 未定義の空欄記号を保持する
  def test_unknown_token

    tokens = build_formatter.tokenize(
      "Count = {{blank:C}}"
    )

    assert_equal 1, tokens.length

    assert_equal(
      "Count = {{blank:C}}",
      tokens[0][:content]
    )

  end

  # 14 空欄定義のない教材との互換性
  def test_without_definitions

    formatter = Materials::BlankFormatter.new

    tokens = formatter.tokenize(
      "{{blank:A}}"
    )

    assert_equal 1, tokens.length
    assert_equal "text", tokens[0][:type]

    assert_equal(
      "{{blank:A}}",
      tokens[0][:content]
    )

  end

  # 15 比較演算子を保持する
  def test_comparison_operators

    tokens = build_formatter.tokenize(
      "Data[i] >= {{blank:A}}"
    )

    assert_equal(
      "Data[i] >= ",
      tokens[0][:content]
    )

  end

  # 16 HTMLを解析・実行しない
  def test_html_remains_text

    tokens = build_formatter.tokenize(
      "<script>alert(1)</script>{{blank:A}}"
    )

    assert_equal "text", tokens[0][:type]

    assert_equal(
      "<script>alert(1)</script>",
      tokens[0][:content]
    )

    assert_equal "blank", tokens[1][:type]

  end

  # 17 半角スペースを保持する
  def test_preserve_spaces

    tokens = build_formatter.tokenize(
      "    Count = {{blank:A}}  "
    )

    assert_equal "    Count = ", tokens[0][:content]
    assert_equal "  ", tokens[2][:content]

  end

  # 18 未定義と定義済みの空欄が混在する場合
  def test_mixed_tokens

    tokens = build_formatter.tokenize(
      "{{blank:C}} + {{blank:A}}"
    )

    assert_equal 2, tokens.length

    assert_equal(
      "{{blank:C}} + ",
      tokens[0][:content]
    )

    assert_equal "A", tokens[1][:blank][:id]

  end

end