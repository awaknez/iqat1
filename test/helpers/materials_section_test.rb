require "test_helper"
require "nokogiri"

class MaterialsSectionTest < ActiveSupport::TestCase

  def text_block
    {
      "type" => "text",
      "content" => "SECTION内部の文章です。"
    }
  end

  def section_block(*children)
    {
      "type" => "section",
      "title" => "テストSECTION",
      "collapsible" => true,
      "blocks" => children
    }
  end

  def render_document(*blocks)
    material = {
      "version" => 1,
      "blocks" => blocks
    }

    html = ApplicationController.new.view_context
                                .render_material(material)

    Nokogiri::HTML.fragment(html)
  end

  # 常時表示SECTION
  def test_static_section

    block = section_block(text_block)
    block["collapsible"] = false

    document = render_document(block)

    assert_equal(
      1,
      document.css("section.material-section--static").length
    )

    assert_empty document.css("details")

    assert_includes(
      document.text,
      "SECTION内部の文章です。"
    )

  end

  # 初期状態で閉じているSECTION
  def test_closed_section

    document = render_document(
      section_block(text_block)
    )

    assert_equal(
      1,
      document.css("details.material-section").length
    )

    assert_empty document.css("details[open]")

  end

  # 初期状態で開いているSECTION
  def test_open_section

    block = section_block(text_block)
    block["initially_open"] = true

    document = render_document(block)

    assert_equal(
      1,
      document.css("details[open]").length
    )

  end

  # SECTIONタイトル
  def test_section_title

    document = render_document(
      section_block(text_block)
    )

    assert_equal(
      "テストSECTION",
      document.at_css("summary .material-section-title")
              .text.strip
    )

  end

  # SECTIONの入れ子
  def test_nested_section

    document = render_document(
      section_block(
        section_block(text_block)
      )
    )

    assert_equal(
      2,
      document.css("details.material-section").length
    )

    assert_equal(
      1,
      document.css("details details").length
    )

  end

  # SECTION内部のコード表示
  def test_code_inside_section

    code = {
      "type" => "code",
      "language" => "pseudocode",
      "lines" => [
        "Sum = 0",
        "Sum = Sum + 10"
      ]
    }

    document = render_document(
      section_block(code)
    )

    assert_equal(
      2,
      document.css(".material-code-line").length
    )

  end

  # SECTION内部の表表示
  def test_table_inside_section

    table = {
      "type" => "table",
      "style" => "trace",
      "headers" => ["i", "Sum"],
      "rows" => [
        [0, 10],
        [1, 30]
      ]
    }

    document = render_document(
      section_block(table)
    )

    assert_equal(
      1,
      document.css(".material-table-grid").length
    )

    assert_equal(
      2,
      document.css(".material-table-grid tbody tr").length
    )

  end

  # SECTION内部の空欄表示
  def test_blank_inside_section

    text = {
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

    document = render_document(
      section_block(text)
    )

    assert_equal(
      1,
      document.css(".material-blank").length
    )

  end

  # タイトルのHTMLエスケープ
  def test_section_title_is_escaped

    block = section_block(text_block)
    block["title"] = "<script>alert(1)</script>"

    document = render_document(block)

    assert_empty document.css("script")

    assert_includes(
      document.text,
      "<script>alert(1)</script>"
    )

  end

  # 不正な子ブロックの拒否
  def test_invalid_child_block

    document = render_document(
      section_block(
        {
          "type" => "unknown"
        }
      )
    )

    assert_equal(
      1,
      document.css(".material-render-error").length
    )

    assert_empty document.css(".material-section")

  end

end