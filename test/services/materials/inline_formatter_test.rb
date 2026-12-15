require "minitest/autorun"
require_relative "../../../app/services/materials/inline_formatter"

class MaterialsInlineFormatterTest < Minitest::Test

  def format(text, mode = "markdown")

    Materials::InlineFormatter.format(
      text,
      format: mode
    )

  end

  # 通常の文章
  def test_plain_text

    assert_equal(
      "情報セキュリティ",
      format("情報セキュリティ", "plain")
    )

  end

  # 太字
  def test_bold

    assert_equal(
      "<strong>機密性</strong>",
      format("**機密性**")
    )

  end

  # 斜体
  def test_italic

    assert_equal(
      "<em>Security</em>",
      format("*Security*")
    )

  end

  # 下線
  def test_underline

    assert_equal(
      "<u>下線部①</u>",
      format("{{underline:下線部①}}")
    )

  end

  # 上付き文字
  def test_superscript

    assert_equal(
      "2<sup>8</sup>",
      format("2{{sup:8}}")
    )

  end

  # 下付き文字
  def test_subscript

    assert_equal(
      "(1010)<sub>2</sub>",
      format("(1010){{sub:2}}")
    )

  end

  # インラインコード
  def test_inline_code

    assert_equal(
      "<code>Data[i]</code>",
      format("`Data[i]`")
    )

  end

  # 比較演算子のエスケープ
  def test_comparison_operator

    assert_equal(
      "<code>Data[i] &lt; 10</code>",
      format("`Data[i] < 10`")
    )

  end

  # HTMLタグの無効化
  def test_escape_html

    assert_equal(
      "&lt;script&gt;alert(1)&lt;/script&gt;",
      format("<script>alert(1)</script>")
    )

  end

  # 装飾の中にHTMLが含まれる場合
  def test_escape_html_inside_bold

    assert_equal(
      "<strong>&lt;b&gt;test&lt;/b&gt;</strong>",
      format("**<b>test</b>**")
    )

  end

  # 複数の装飾を組み合わせる
  def test_multiple_formats

    assert_equal(
      "<strong>機密性</strong>と<u>完全性</u>",
      format("**機密性**と{{underline:完全性}}")
    )

  end

  # plain形式では装飾しない
  def test_plain_does_not_format

    assert_equal(
      "**機密性**",
      format("**機密性**", "plain")
    )

  end

  # plain形式でもHTMLを無効化する
  def test_plain_escapes_html

    assert_equal(
      "&lt;b&gt;test&lt;/b&gt;",
      format("<b>test</b>", "plain")
    )

  end

  # コード内の装飾記号は変換しない
  def test_code_preserves_markers

    assert_equal(
      "<code>**Data**</code>",
      format("`**Data**`")
    )

  end

  # 改行を保持する
  def test_preserve_newlines

    assert_equal(
      "機密性\n完全性\n可用性",
      format("機密性\n完全性\n可用性")
    )

  end

  # 未対応の文章形式
  def test_unsupported_format

    assert_raises(ArgumentError) do
      format("文章", "html")
    end

  end

end